extends SceneTree
## Renders stills of a Commander Duel for visual checks.
## Run with a display: godot --path . -s tools/screenshot_duel.gd -- <output folder>

var _out := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var scene: PackedScene = load("res://scenes/duel.tscn")
	var duel: Duel = scene.instantiate()
	duel.persist = false
	root.add_child(duel)
	await _wait(0.5)
	await _shot("d1_choose_opponent")
	duel.begin(1, 0.0)
	duel.energy[0] = 300.0
	duel.energy[1] = 300.0
	duel.deploy(0, "infantry", 0)
	duel.deploy(0, "defender", 1)
	duel.deploy(0, "infantry", 2)
	duel.deploy(1, "infantry", 0)
	duel.deploy(1, "defender", 1)
	duel.deploy(1, "infantry", 2)
	await _wait(4.5)
	duel.deploy(1, "infantry", 1)
	await _wait(2.5)
	await _shot("d2_troops_in_cover")
	var blue: Troop = duel.alive_troops(1)[0]
	duel.rig.look_at_point(blue.aim_point())
	duel.player.input_override = {&"fire": true}
	await _wait(0.6)
	await _shot("d3_firing_at_troops")
	duel.player.input_override = {}
	duel.rig.look_at_point(duel.enemy.global_position + Vector3(0.0, 1.3, 0.0))
	await _wait(3.0)
	await _shot("d4_enemy_commander")
	duel.enemy.take_hit(100000.0, "body", Vector3.ZERO)
	await _wait(0.8)
	await _shot("d5_victory")
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("%s/%s.png" % [_out, shot_name])
	printerr("saved ", shot_name)
