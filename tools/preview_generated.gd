extends SceneTree
## Shows how a generated character model would look in a match: stands a
## still copy of it in place of every soldier in a Commander Duel and takes
## pictures. The copies do not move; this is a look test only.
##   godot --path . -s tools/preview_generated.gd -- <output folder> <model.glb> [yaw degrees] [ink outline width]

var _out := "user://shots"
var _model := "res://assets/models/preview/barlow_triposr.glb"
var _yaw := 0.0
var _ink_width := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_model = args[1]
	if args.size() > 2:
		_yaw = float(args[2])
	if args.size() > 3:
		_ink_width = float(args[3])
	DirAccess.make_dir_recursive_absolute(_out)
	var duel: Duel = (load("res://scenes/duel.tscn") as PackedScene).instantiate()
	duel.persist = false
	root.add_child(duel)
	await _wait(0.5)
	duel.begin(1, 0.0)
	duel.energy[0] = 300.0
	duel.energy[1] = 300.0
	for lane in 3:
		duel.deploy(0, "infantry", lane)
		duel.deploy(1, "infantry", lane)
	await _wait(5.0)
	_swap(duel.player.model, 1.0)
	_swap(duel.enemy.model, 1.0)
	for team in 2:
		for troop in duel.alive_troops(team):
			troop.set_process(false)
			_swap(troop.model, 0.9)
	duel.enemy.set_process(false)
	await _wait(0.3)
	await _shot("g1_over_the_shoulder")
	var blue: Troop = duel.alive_troops(1)[0]
	duel.rig.look_at_point(blue.aim_point())
	duel.player.input_override = {&"zoom": true}
	await _wait(0.8)
	await _shot("g2_aiming_at_a_troop")
	duel.rig.look_at_point(duel.enemy.global_position + Vector3(0.0, 1.2, 0.0))
	await _wait(0.8)
	await _shot("g3_aiming_at_the_commander")
	duel.player.input_override = {}
	# A close look at the player's own commander from the front.
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 35.0
	camera.global_position = duel.player.global_position + Vector3(1.6, 1.5, -3.6)
	camera.look_at(duel.player.global_position + Vector3(0.0, 0.95, 0.0))
	camera.current = true
	await _wait(0.3)
	await _shot("g4_close_up")
	quit(0)


## Hides a soldier's own body and stands the generated figure in its place.
func _swap(model: SoldierModel, size: float) -> void:
	model.set_process(false)
	model._rig.visible = false
	model._pivot.position.y = 0.0
	model._pivot.rotation.y = 0.0
	var figure: Node3D = (load(_model) as PackedScene).instantiate()
	model._pivot.add_child(figure)
	figure.scale = Vector3.ONE * size
	figure.rotation.y = PI + deg_to_rad(_yaw)
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.85
		if _ink_width > 0.0:
			var ink := ShaderMaterial.new()
			ink.shader = load("res://assets/shaders/ink_outline.gdshader")
			ink.set_shader_parameter("width", _ink_width)
			material.next_pass = ink
		mesh_node.material_override = material


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])
	printerr("saved ", shot_name)
