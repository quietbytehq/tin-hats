extends SceneTree
## Renders line-ups of the cast for checking by eye. Development tool.
##   godot --path . -s tools/screenshot_cast.gd -- /tmp/out


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/cast"
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b9cfd8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.4
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.75
	world.add_child(sun)
	var ground := Build.box(Vector3(40, 0.1, 40), Color("cfc79a"))
	ground.position.y = -0.05
	world.add_child(ground)
	var camera := Camera3D.new()
	camera.fov = 30.0
	world.add_child(camera)
	camera.current = true

	await process_frame
	var looks: Array = Cast.commanders()
	var poses := ["Salute", "Aim", "Laugh", "Cheer"]
	var models: Array[SoldierModel] = []
	for i in looks.size():
		models.append(_stand(world, Build.GREEN, looks[i], Vector3((i - 1.5) * 1.5, 0, 0), poses[i]))
	camera.position = Vector3(0.6, 1.5, -8.2)
	camera.look_at(Vector3(0, 0.95, 0))
	await _shot(out + "/cast_1_green_commanders.png")
	for m in models:
		m.queue_free()
	models.clear()

	var blue := ["recruit", "normal", "veteran"]
	poses = ["Sad", "Aim", "Laugh"]
	for i in blue.size():
		models.append(_stand(world, Build.BLUE, Cast.enemy_commander(blue[i]), Vector3((i - 1.0) * 1.6, 0, 0), poses[i]))
	camera.position = Vector3(0.5, 1.5, -6.6)
	camera.look_at(Vector3(0, 0.95, 0))
	await _shot(out + "/cast_2_blue_commanders.png")
	for m in models:
		m.queue_free()
	models.clear()

	poses = ["Aim", "Cheer", "Duck", "Aim", "Salute", "Aim", "Laugh"]
	for i in 7:
		var troop_look := Cast.defender() if i == 3 or i == 5 else Cast.infantry()
		var model := _stand(world, Build.GREEN if i < 4 else Build.BLUE, troop_look, Vector3((i - 3.0) * 1.35, 0, 0), poses[i])
		if i == 0:
			model.say("Tin hat's on!", 99.0)
		models.append(model)
	camera.position = Vector3(0.8, 1.5, -10.5)
	camera.look_at(Vector3(0, 0.9, 0))
	await _shot(out + "/cast_3_troops.png")
	quit()


func _stand(world: Node3D, colour: Color, look: CharacterLook, at: Vector3, pose: String) -> SoldierModel:
	var holder := Node3D.new()
	holder.position = at
	world.add_child(holder)
	var model := SoldierModel.new()
	holder.add_child(model)
	model.setup(colour, 1.0, look)
	if pose == "Aim":
		model.stance = 1.0
	elif pose != "Duck":
		model.emote(pose, 999.0)
	return model


func _shot(path: String) -> void:
	for i in 14:
		await process_frame
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
