extends SceneTree
## Art proof. Private illustrated assets require a display and include the HUD. Run at --fixed-fps 24 and pass an output directory after --.
## On a clean checkout the SVG proof can be captured with --headless.
const Bay = preload("res://addons/scrapyard_duel/bay.gd")
const FPS := 24
const WIDTH := 800
const HEIGHT := 450
const COUNT := 144

func _u24(n: int) -> PackedByteArray:
	return PackedByteArray([n&255,(n>>8)&255,(n>>16)&255])

func _chunk(tag: String, data: PackedByteArray) -> PackedByteArray:
	var result := tag.to_ascii_buffer()
	result.resize(8)
	result.encode_u32(4,data.size())
	result.append_array(data)
	if data.size()%2:
		result.append(0)
	return result

func _movie(path: String, frames: Array[PackedByteArray], slow: int) -> Error:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		return FileAccess.get_open_error()
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(0)
	file.store_buffer("WEBP".to_ascii_buffer())
	file.store_buffer(_chunk("VP8X", PackedByteArray([2,0,0,0])+_u24(WIDTH-1)+_u24(HEIGHT-1)))
	file.store_buffer(_chunk("ANIM",PackedByteArray([0,0,0,255,0,0])))
	for index in frames.size():
		var duration := roundi(1000.0*slow*(index+1)/FPS)-roundi(1000.0*slow*index/FPS)
		var header := _u24(0)+_u24(0)+_u24(WIDTH-1)+_u24(HEIGHT-1)+_u24(duration)+PackedByteArray([2])
		file.store_buffer(_chunk("ANMF",header+frames[index]))
	var length := file.get_position()
	file.seek(4)
	file.store_32(length-8)
	var status := file.get_error()
	file.close()
	return status

func _frame(view: Bay) -> Image:
	if view.album.ready:
		var live := root.get_texture().get_image()
		live.resize(WIDTH,HEIGHT,Image.INTERPOLATE_LANCZOS)
		live.convert(Image.FORMAT_RGB8)
		return live
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="800" height="450" viewBox="0 0 1600 900">'
	var paths := PackedStringArray()
	for entry in view.layers:
		var t: Transform2D = entry[1]
		paths.append('<g transform="matrix(%f %f %f %f %f %f)">%s</g>' % [t.x.x,t.x.y,t.y.x,t.y.y,t.origin.x,t.origin.y,view.art.plates[entry[0]][3]])
	var image := Image.new()
	if image.load_svg_from_string(svg+"".join(paths)+"</svg>")!=OK:
		return null
	image.convert(Image.FORMAT_RGB8)
	return image

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass an output directory")
		quit(1)
		return
	seed(20261225)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1600,900)
	root.size = Vector2i(1600,900)
	await process_frame
	var scene: PackedScene = load("res://scenes/scrapyard.tscn")
	var game: Duel = scene.instantiate()
	game.auto_start=1
	game.persist=false
	root.add_child(game)
	var view := game.get_node("World/Illustration") as Bay
	if view.album.ready and DisplayServer.get_name()=="headless":
		printerr("The illustrated motion capture needs a display for textures. Use GL with a real or virtual display.")
		quit(1)
		return
	var frames: Array[PackedByteArray] = []
	var sheet := Image.create(1200,900,false,Image.FORMAT_RGB8)
	var stamps := [6,15,19,25,38,44,62,78,91,96,112,138]
	game.deploy(1,"defender",0)
	game.deploy(0,"infantry",2)
	for i in COUNT:
		match i:
			12: game.player.input_override={&"zoom":true}
			18: game.player.input_override={&"fire":true}
			41:
				game.player.input_override={}
				game.player.start_reload()
			88: game.player.request_move(1)
			108:
				game.rig.look_at_point(game.enemy.global_position+Vector3.UP*1.4)
				game.player.input_override={&"fire":true}
			136: game.player.input_override={}
		await process_frame
		var frame := _frame(view)
		if frame==null:
			quit(1)
			return
		var index := stamps.find(i)
		if index>=0:
			var thumb := frame.duplicate() as Image
			thumb.resize(400,225,Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(thumb,Rect2i(0,0,400,225),Vector2i(index%3*400,index/3*225))
		var encoded := frame.save_webp_to_buffer(true,0.86)
		if encoded.size()<20 or encoded.slice(12,16).get_string_from_ascii()!="VP8 ":
			printerr("Unexpected WebP encoding at frame ",i)
			quit(1)
			return
		frames.append(encoded.slice(12))
	var ok := sheet.save_png(args[0].path_join("motion.png"))==OK
	for slow in [1,4]:
		var status := _movie(args[0].path_join("scrapyard-%dx.webp" % slow),frames,slow)
		ok = ok and status==OK
	print("Scrapyard motion: ",frames.size()," frames, ",game.player.shots_fired," shots, slot ",game.player.slot_index,", saved ",ok)
	game.queue_free()
	await process_frame
	await process_frame
	Build.clear_cache()
	HealthBar3D.clear_cache()
	quit(0 if ok else 1)
