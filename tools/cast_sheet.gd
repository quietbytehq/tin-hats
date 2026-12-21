extends SceneTree
## Renders a contact sheet of the soldier's animations for checking by eye:
## one row per time sample, one column per clip. Development tool.
##   godot --path . -s tools/cast_sheet.gd -- /tmp/out [yaw_degrees]

const PATH := "res://assets/models/cast/soldier.glb"
const SHOWN := ["Body", "Hat_Tin", "Brows_Flat", "Mouth_Grin", "Pack"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/cast"
	var yaw := float(args[1]) if args.size() > 1 else 30.0
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9fb6c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	world.add_child(sun)
	var custom := OS.get_environment("CAST_MODEL")
	var scene: PackedScene = load(custom if custom != "" else PATH)
	var probe := scene.instantiate()
	var clips: PackedStringArray = (probe.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation_list()
	probe.free()
	if args.size() > 2:
		clips = PackedStringArray(args[2].split(","))
	var rows := 4
	var spacing := Vector2(1.9, 2.3)
	for c in clips.size():
		for r in rows:
			var holder := Node3D.new()
			holder.position = Vector3((c - (clips.size() - 1) * 0.5) * spacing.x, -(r - (rows - 1) * 0.5) * spacing.y - 0.8, 0.0)
			holder.rotation_degrees.y = yaw
			world.add_child(holder)
			var figure := scene.instantiate()
			holder.add_child(figure)
			for node in figure.find_children("*", "MeshInstance3D", true, false):
				node.visible = custom != "" or SHOWN.has(String(node.name))
				if custom != "":
					var material := StandardMaterial3D.new()
					material.vertex_color_use_as_albedo = true
					material.vertex_color_is_srgb = true
					(node as MeshInstance3D).material_override = material
			var player := figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
			player.play(clips[c])
			player.seek(player.current_animation_length * (r + 0.5) / rows, true)
			player.pause()
			if r == 0:
				var label := Label3D.new()
				label.text = clips[c]
				label.position = Vector3(holder.position.x, holder.position.y + 2.05, 0.0)
				label.pixel_size = 0.008
				label.modulate = Color.BLACK
				label.outline_size = 0
				world.add_child(label)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(rows * spacing.y + 0.6, (clips.size() * spacing.x + 0.4) / 2.4)
	camera.position = Vector3(0, 0.3, 20)
	world.add_child(camera)
	camera.current = true
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out + "/sheet_%d%s.png" % [int(yaw), ("_" + args[3]) if args.size() > 3 else ""])
	print("saved sheet")
	quit()
