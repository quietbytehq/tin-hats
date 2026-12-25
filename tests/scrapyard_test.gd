extends SceneTree
## Source-only. Pass a writable directory after -- for art-only CPU proofs.
const CastList = preload("res://addons/scrapyard_duel/roster.gd")
const Bay = preload("res://addons/scrapyard_duel/bay.gd")
var checks := 0
var failures := 0

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ",label)

func proof(view: Bay, label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return
	if view.album.ready:
		if DisplayServer.get_name()=="headless":
			print("Private illustrated proofs need an active display. Skipping still ",label)
			return
		var live := root.get_texture().get_image()
		check(live.save_png(args[0].path_join(label+".png"))==OK,"save gameplay "+label)
		return
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [view.canvas.x,view.canvas.y]
	for entry in view.layers:
		var t: Transform2D = entry[1]
		svg += '<g transform="matrix(%f %f %f %f %f %f)">%s</g>' % [t.x.x,t.x.y,t.y.x,t.y.y,t.origin.x,t.origin.y,view.art.plates[entry[0]][3]]
	var img := Image.new()
	check(img.load_svg_from_string(svg+"</svg>")==OK,"render "+label)
	if not img.is_empty():
		check(img.save_png(args[0].path_join(label+".png"))==OK,"write "+label)

func has_portrait(d: Duel,id: String) -> bool:
	var view := d.get_node("World/Illustration") as Bay
	return view.art.plates.has(id)

func _press(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action=action
	event.pressed=true
	return event

func _field_test(scene: PackedScene) -> void:
	var duel:Duel=scene.instantiate()
	duel.persist=false
	root.add_child(duel)
	duel.begin(1,0.0)
	var v:=duel.get_node("World/Illustration") as Bay
	var foe:=duel.enemy
	duel._think_left=100.0
	duel.energy[0]=300.0
	duel.energy[1]=300.0
	var a:=duel.deploy(0,"infantry",0)
	var b:=duel.deploy(0,"infantry",1)
	var guard:=duel.deploy(1,"defender",2)
	check(guard.model._weapon=="Pistol","defender spawns with pistol")
	check(duel.player.model._weapon==duel.player.current_weapon().data.model_name,"initial player weapon")
	a.waypoint_index=1
	check(duel._lane_pressure(0)>duel._lane_pressure(1),"flanker has priority")
	duel.difficulty.counters_lanes=false
	check(duel._lane_pressure(0)==duel._lane_pressure(1),"recruit keeps unbiased choice")
	duel.difficulty.counters_lanes=true
	duel.difficulty.defender_share=1.0
	duel.energy[1]=50
	duel._enemy_think()
	check(duel.lane_count(1,0)==1 and duel.energy[1]==0,"urgent affordable counter")
	foe.phase=AiCommander.Phase.AIMING
	foe._target=a
	a.health.apply_damage(5000)
	foe._process(0.01)
	check(foe._target!=a and foe._aim_left>0,"acquire a live target and aim again")
	foe.phase=AiCommander.Phase.BURST
	foe._target=a
	foe._process(0.01)
	check(foe.phase==AiCommander.Phase.DUCKED,"lost target ends burst")
	guard.state=Troop.State.HOLD
	guard._target=a
	guard._fire=Troop.Fire.BURST
	guard._hold(0.01)
	check(guard._fire==Troop.Fire.DUCKED and guard._target==null,"troop stops attacking dead target")
	foe.active=false
	foe.current_cover().take_hit(5000,"cover",Vector3.ZERO)
	await create_timer(0.09).timeout
	v.compose()
	check(v.layers.any(func(item): return item[0]=="flare"),"cover collapse flash")
	check(v.layers.any(func(item): return item[0]=="smoulder"),"cover smoke")
	check(foe.health.health==foe.health.max_health and b.is_alive(),"no area damage")
	if v.album.ready:
		for i in 4:
			Duel.commander_index=i
			duel._dress_player()
			var model:=duel.player.model
			model._blink_in=-0.03
			model._flash=0.12
			v.compose()
			var sleeve:String=["@sleeve","@marsh_arm","@whitlock_arm","@mo_arm"][i]
			check(v.layers.any(func(item):return item[0]==sleeve),"uniform "+model.look.id)
			check(v.layers.any(func(item):return item[0]=="shock"),"reaction "+model.look.id)
		for level in ["recruit","normal","veteran"]:
			foe.model.apply_look(Cast.enemy_commander(level))
			v.compose()
			var coat:String="@tunic" if level=="normal" else "@"+foe.model.look.id+"_coat"
			check(v.layers.any(func(item):return item[0]==coat),"enemy coat "+level)
	Duel.commander_index=0
	duel.queue_free()
	await process_frame
	await process_frame

func _sight_test(scene: PackedScene) -> void:
	var duel: Duel=scene.instantiate()
	duel.persist=false
	root.add_child(duel)
	duel.begin(1,0.0)
	var view := duel.get_node("World/Illustration") as Bay
	var foe := duel.enemy
	var barrier := foe.current_cover()
	await create_timer(0.25).timeout
	duel.rig.look_at_point(barrier.global_position+Vector3.UP*0.6)
	await physics_frame
	await physics_frame
	check(view.sight_zone=="cover" and is_equal_approx(view.sight_cover,1.0),"reticle sees intact cover")
	foe.phase=AiCommander.Phase.AIMING
	foe._aim_left=5.0
	foe._target=duel.player
	await create_timer(0.35).timeout
	check(view.threat()=="AIMING","warning for targeted player")
	duel.rig.look_at_point(foe._hitboxes[1].global_position)
	await physics_frame
	await physics_frame
	check(view.sight_zone=="head","sight follows exposed head")
	check(duel.player.shots_fired==0 and foe.health.health==foe.health.max_health,"preview does no damage")
	foe.phase=AiCommander.Phase.BURST
	check(view.threat()=="FIRING","burst alert")
	foe._target=null
	check(view.threat()=="","no alert for untargeted player")
	duel.rig.look_at_point(Vector3(0,45,-40))
	await physics_frame
	await physics_frame
	check(view.sight_zone=="" and view.sight_cover==0.0,"clear sight on miss")
	duel.queue_free()
	await process_frame
	await process_frame

func _flow() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	current_scene.call("_unhandled_input",_press(&"weapon_3"))
	await scene_changed
	var duel := current_scene as Duel
	duel.persist=false
	check(duel.has_node("World/Illustration"),"option 3 enters Scrapyard")
	duel._setup_input(_press(&"cover_right"))
	check(duel.player.model.look.id=="marsh","select Dolly")
	duel.begin(2,0.0)
	duel.player.health.apply_damage(5000.0)
	check(duel.result=="defeat","player knockout")
	duel._over_input(_press(&"confirm"))
	await scene_changed
	duel=current_scene as Duel
	duel.persist=false
	check(duel.difficulty.id=="veteran" and duel.player.model.look.id=="marsh","rematch selection")
	check(duel.has_node("World/Illustration"),"rematch in 2D")
	duel.quit_to_title()
	await scene_changed
	check(current_scene.scene_file_path=="res://scenes/main.tscn","return to menu")
	current_scene.call("_unhandled_input",_press(&"weapon_2"))
	await scene_changed
	check(current_scene.scene_file_path=="res://scenes/duel.tscn","original duel still available")
	current_scene.queue_free()
	await process_frame
	await process_frame

func _initialize() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1600,900)
	root.size = Vector2i(1600,900)
	await process_frame
	var ids: Dictionary = {}
	for id in CastList.GREEN + CastList.BLUE:
		var ref := CastList.portrait(id)
		ids[id] = 6*(int(ref.sheet)-1)+int(ref.cell)
	check(ids.size()==24,"distinct identities")
	for pos in 24:
		check(ids.values().has(pos),"portrait position "+str(pos))
	for option in Cast.commanders():
		check(ids.has(option.id),"commander "+option.id)
	var scene: PackedScene = load("res://scenes/scrapyard.tscn")
	if scene == null or not scene.can_instantiate():
		quit(1)
		return
	var d: Duel = scene.instantiate()
	d.persist = false
	root.add_child(d)
	var v := d.get_node_or_null("World/Illustration") as Bay
	if v == null:
		quit(1)
		return
	check(d.mode==GameSession.Mode.SETUP,"setup")
	if v.album.collection:
		var chosen := Duel.commander_index
		var book = d.hud.get("gallery")
		var seen := {}
		d._unhandled_input(_press(&"reload"))
		for page in 4:
			check(book.page==page,"gallery page "+str(page))
			for slot in 6:
				var index: int = book.portrait_index(slot)
				seen[index]=true
				var info := CastList.portrait((CastList.GREEN+CastList.BLUE)[index])
				check(info.sheet==page+1 and info.cell==slot and Rect2(0,0,1536,1024).encloses(book.region(slot)),"card "+str(index))
			d._unhandled_input(_press(&"cover_right"))
		check(seen.size()==24 and book.page==0,"full roster and page wrap")
		d._unhandled_input(_press(&"cover_left"))
		d._unhandled_input(_press(&"weapon_2"))
		check(book.page==3 and d.difficulty==null,"gallery blocks duel shortcuts")
		d._unhandled_input(_press(&"back"))
		check(book.page==-1 and Duel.commander_index==chosen,"restore commander")
	if v.album.ready:
		for key in ["barlow","mo","marsh","whitlock","grumble","pip","vex"]:
			check(v.album.pieces.has(key) and v.album.faces.has(key),"identity "+key)
			check(v.album.pieces.has("pot" if key=="barlow" else key+"_head"),"head "+key)
		for key in ["rifle","sleeve","scarf","pack","crane","magnet","sunbag","steel"]:
			check(v.album.pieces.has(key),"mesh "+key)
	for i in 4:
		Duel.commander_index=i
		d._dress_player()
		check(v.art.plates.has(d.player.model.look.id),"commander art")
		await process_frame
	Duel.commander_index=0
	d._dress_player()
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1600,900)]:
		root.content_scale_size=size
		root.size=size
		await process_frame
		v.compose()
		check(v.canvas==Vector2(size),"canvas "+str(size))
		check(v.heads[d.enemy].is_finite(),"projected enemy")
	d.begin(1,0.0)
	await create_timer(0.45).timeout
	v.compose()
	print("plates ",v.art.plates.size()," canvas ",v.canvas," chest ",v.project(d.player.model.chest_position())," head/feet ",v.heads.get(d.player)," ",v.feet.get(d.player))
	check(d.mode==GameSession.Mode.RUNNING,"start")
	check(v.visible_rows.size()==14,"all barriers")
	check(v.heads.has(d.enemy) and v.heads.has(d.player),"commanders")
	check(v.heads[d.enemy].distance_to(v.project(d.enemy._hitboxes[1].global_position))<1.0,"head hitbox")
	proof(v,"cover")
	var a := d.deploy(0,"infantry",0)
	check(a!=null,"infantry")
	check(d.deploy(0,"defender",1)==null,"insufficient energy")
	d.energy[1]=300.0
	d.energy[0]=300.0
	var b := d.deploy(1,"defender",1)
	check(b!=null and b.data.has_shield,"shield")
	d.deploy(1,"infantry",2)
	d.deploy(0,"defender",1)
	d.player.input_override={&"fire":true}
	await create_timer(0.78).timeout
	v.compose()
	check(d.player.shots_fired>1,"automatic")
	check(v.heads.has(a) and v.heads.has(b),"live units")
	proof(v,"fire")
	d.player.input_override={}
	d.player.start_reload()
	check(d.player.current_weapon().is_reloading(),"reload")
	var block := d.player.current_cover()
	block.take_hit(block.max_hp*0.4,"cover",Vector3.ZERO)
	v.compose()
	check(not v.breaks.is_empty(),"cover fragments")
	check(v.visible_rows[block]==2,"lost top row")
	block.take_hit(block.max_hp,"cover",Vector3.ZERO)
	v.compose()
	check(v.visible_rows[block]==0 and d.player.is_exposed(),"broken cover during reload")
	check(d.player.request_move(1),"step right")
	await create_timer(0.55).timeout
	await create_timer(0.19).timeout
	check(v.casings.is_empty(),"ejected brass expires")
	check(v.breaks.is_empty(),"cover particles expire")
	check(d.player.slot_index==2 and d.player.state==PlayerSoldier.State.READY,"arrived")
	d.enemy.active=false
	d.player.select_weapon(1)
	check(is_zero_approx(v.switch_progress()) and is_zero_approx(v.recoil),"switch starts without old recoil")
	v.compose()
	if v.album.ready:
		check(v.layers.any(func(item): return item[0]=="drum"),"Rhino drum")
	d.player.input_override={&"fire":true}
	await create_timer(1.08).timeout
	check(is_equal_approx(v.switch_progress(),1.0),"weapon ready")
	check(d.player.current_weapon().ammo<=92,"Rhino unrestricted by recoil")
	d.player.input_override={}
	await create_timer(0.12).timeout
	d.player.select_weapon(2)
	await create_timer(0.4).timeout
	d.player.input_override={&"fire":true,&"zoom":true}
	await create_timer(0.62).timeout
	check(d.player.current_weapon().ammo==4,"single Eagle shot")
	check(d.player.is_zoomed(),"scope")
	v.compose()
	check(v.muzzle.is_equal_approx(v.canvas*0.5),"Eagle scope clears the foreground")
	for layer in v.layers:
		if layer[0]=="@rifle":
			check(false,"rifle over scope")
	d.player.input_override={}
	await create_timer(0.35).timeout
	d._set_paused(true)
	var remaining := d.time_left
	await process_frame
	check(d.time_left==remaining,"pause")
	d._set_paused(false)
	for i in 3:
		d.rig.look_at_point(Vector3(Battlefield.LANE_X[i],0,0))
		d._update_lane()
		check(d.selected_lane==i,"lane "+str(i))
	d.rig.look_at_point(d.enemy.global_position+Vector3.UP*1.4)
	d.enemy.stance=1.0
	d.enemy.model.stance=1.0
	await create_timer(0.4).timeout
	v.compose()
	proof(v,"grumble")
	d.player.health.reset()
	d.enemy.health.reset()
	d._finish_on_time()
	check(d.result=="draw","draw")
	d.queue_free()
	await process_frame
	await process_frame
	for level in [0,1,2]:
		var duel: Duel = scene.instantiate()
		duel.auto_start=level
		duel.persist=false
		root.add_child(duel)
		await physics_frame
		check(ids.has(duel.enemy.model.look.id),"opponent "+str(level))
		check(has_portrait(duel,duel.enemy.model.look.id),"opponent art")
		duel.energy[1]=0.0
		duel._tick(0.25)
		check(is_equal_approx(duel.energy[1],Duel.ENERGY_REGEN*duel.difficulty.energy_scale*0.25),"regen")
		duel.enemy.health.apply_damage(5000)
		check(duel.result=="victory","knockout")
		duel.queue_free()
		await process_frame
		await process_frame
	await _field_test(scene)
	await _sight_test(scene)
	await _flow()
	await create_timer(0.4).timeout
	Build.clear_cache()
	HealthBar3D.clear_cache()
	print("Scrapyard: ",checks," checks, ",failures," failed")
	quit(1 if failures else 0)
