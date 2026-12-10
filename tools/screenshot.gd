extends SceneTree
## Renders stills of the training ground for visual checks.
## Run with a display: godot --path . -s tools/screenshot.gd -- <output folder>

var _out := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var scene: PackedScene = load("res://scenes/training_ground.tscn")
	var ground: TrainingGround = scene.instantiate()
	root.add_child(ground)
	ground.auto_spawn = false
	ground.persist = false
	await _wait(0.6)
	var player := ground.player
	await _shot("1_in_cover")

	for target in ground.popups:
		target.activate(120.0)
	await _wait(0.5)
	ground.rig.look_at_point(ground.popups[2].chest_position())
	player.input_override = {&"fire": true}
	await _wait(0.45)
	await _shot("2_firing_rifle")
	player.input_override = {}
	await _wait(0.4)

	player.select_weapon(1)
	ground.rig.look_at_point(ground.movers[0].chest_position())
	player.input_override = {&"fire": true}
	await _wait(0.5)
	await _shot("3_machine_gun_mover")
	player.input_override = {}
	player.request_move(1)
	await _wait(0.2)
	await _shot("4_changing_cover")
	await _wait(0.6)

	player.select_weapon(2)
	ground.rig.look_at_point(ground.gong.global_position)
	player.input_override = {&"zoom": true}
	await _wait(0.6)
	await _shot("5_sniper_scope")
	player.input_override = {}
	await _wait(0.4)

	ground.rig.look_at_point(ground.turrets[0].global_position + Vector3(0.0, 1.6, 0.0))
	for i in 3:
		player.resolve_incoming(20.0, 0.0)
	player.current_cover().take_hit(250.0, "cover", Vector3.ZERO)
	player.input_override = {&"zoom": true}
	await _wait(0.4)
	player.resolve_incoming(30.0, 1.0)
	await _wait(0.1)
	await _shot("6_hurt_exposed")
	player.health.apply_damage(100000.0)
	await _wait(0.7)
	await _shot("7_down")
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("%s/%s.png" % [_out, shot_name])
	printerr("saved ", shot_name)
