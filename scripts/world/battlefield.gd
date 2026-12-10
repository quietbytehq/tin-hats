class_name Battlefield
extends Node3D
## The shared grey-box battlefield: sky, ground, walls, the commander cover
## on both sides and, optionally, forward cover in the troop lanes.
## Green Force holds the +Z end and Blue Force the -Z end.

const SLOT_X: Array[float] = [-9.0, -3.0, 3.0, 9.0]
const LANE_X: Array[float] = [-6.0, 0.0, 6.0]
const BASE_Z := 8.0
const COVER_GAP := 0.95
const FIELD_COVER_Z := 3.2
const FIELD_COVER_ROW := 0.31
const SPAWN_Z := 11.5

var green_slots: Array[Vector3] = []
var blue_slots: Array[Vector3] = []
var green_covers: Array[CoverBlock] = []
var blue_covers: Array[CoverBlock] = []
## Forward cover per lane; empty unless built with "field_cover".
var green_field_covers: Array[CoverBlock] = []
var blue_field_covers: Array[CoverBlock] = []


func place(node: Node3D, at: Vector3) -> Node3D:
	add_child(node)
	node.position = at
	return node


## Options: "field_cover" (bool), "crates" (bool), "commander_cover_hp" (float).
func build(options: Dictionary) -> void:
	_build_environment()
	_build_ground()
	var cover_hp: float = options.get("commander_cover_hp", 320.0)
	for x in SLOT_X:
		green_slots.append(Vector3(x, 0.0, BASE_Z))
		blue_slots.append(Vector3(x, 0.0, -BASE_Z))
		green_covers.append(_cover(Vector3(x, 0.0, BASE_Z - COVER_GAP), Layers.PLAYER_COVER, cover_hp, Build.GREEN))
		blue_covers.append(_cover(Vector3(x, 0.0, -BASE_Z + COVER_GAP), Layers.ENEMY_COVER, cover_hp * 1.3, Build.BLUE))
	if options.get("field_cover", false):
		for x in LANE_X:
			green_field_covers.append(_cover(Vector3(x, 0.0, FIELD_COVER_Z), Layers.PLAYER_COVER, 260.0, Build.GREEN, FIELD_COVER_ROW))
			blue_field_covers.append(_cover(Vector3(x, 0.0, -FIELD_COVER_Z), Layers.ENEMY_COVER, 260.0, Build.BLUE, FIELD_COVER_ROW))
	if options.get("crates", true):
		_build_crates(options.get("field_cover", false))


func _cover(at: Vector3, layer: int, hit_points: float, accent: Color, row: float = CoverBlock.ROW_HEIGHT) -> CoverBlock:
	var cover := CoverBlock.new()
	place(cover, at)
	cover.setup(layer, hit_points, accent, row)
	return cover


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("4f86c6")
	sky_material.sky_horizon_color = Color("cfe0ee")
	sky_material.ground_bottom_color = Color("8c7f63")
	sky_material.ground_horizon_color = Color("cfe0ee")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


func _build_ground() -> void:
	place(Build.solid_box(Vector3(70.0, 1.0, 120.0), Build.GROUND), Vector3(0.0, -0.5, -10.0))
	# Faction zones and field markings, as flat coloured strips.
	place(Build.box(Vector3(30.0, 0.02, 7.0), Build.GREEN.lerp(Build.GROUND, 0.55)), Vector3(0.0, 0.01, BASE_Z + 0.5))
	place(Build.box(Vector3(30.0, 0.02, 7.0), Build.BLUE.lerp(Build.GROUND, 0.6)), Vector3(0.0, 0.01, -BASE_Z - 0.5))
	place(Build.box(Vector3(30.0, 0.02, 0.25), Color("efe6c8")), Vector3(0.0, 0.012, 0.0))
	for x: float in [-15.0, 15.0]:
		place(Build.box(Vector3(0.25, 0.02, 34.0), Color("efe6c8")), Vector3(x, 0.012, 0.0))
	# Backdrop and side walls stop stray rounds.
	place(Build.solid_box(Vector3(70.0, 10.0, 1.0), Color("9a9483")), Vector3(0.0, 5.0, -42.0))
	for x: float in [-24.0, 24.0]:
		place(Build.solid_box(Vector3(1.0, 3.0, 76.0), Color("a39c88")), Vector3(x, 1.5, -8.0))
	_build_flag(Vector3(-13.5, 0.0, BASE_Z + 2.5), Build.GREEN)
	_build_flag(Vector3(13.5, 0.0, -BASE_Z - 4.0), Build.BLUE)


func _build_flag(at: Vector3, colour: Color) -> void:
	place(Build.cylinder(0.05, 4.0, Build.METAL), at + Vector3(0.0, 2.0, 0.0))
	place(Build.box(Vector3(1.3, 0.8, 0.04), colour), at + Vector3(0.68, 3.5, 0.0))


func _build_crates(lanes_in_use: bool) -> void:
	var crates: Array[Vector3]
	if lanes_in_use:
		# Keep the troop lanes clear; crates sit at the edges only.
		crates = [
			Vector3(-13.2, 0.55, 1.0), Vector3(-12.4, 0.55, -0.2), Vector3(-12.9, 1.65, 0.4),
			Vector3(12.8, 0.55, -1.5), Vector3(13.4, 0.55, 2.6), Vector3(-13.0, 0.55, -5.0),
		]
	else:
		crates = [
			Vector3(-6.6, 0.55, 0.8), Vector3(-5.5, 0.55, 0.4), Vector3(-6.1, 1.65, 0.6),
			Vector3(7.2, 0.55, 1.6), Vector3(12.5, 0.55, -5.5), Vector3(-13.0, 0.55, -5.0),
		]
	for at in crates:
		var crate := Build.solid_box(Vector3(1.1, 1.1, 1.1), Build.WOOD.lerp(Build.SAND, randf_range(0.0, 0.25)))
		place(crate, at)
		crate.rotation.y = randf_range(-0.3, 0.3)
