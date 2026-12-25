class_name Battlefield
extends Node3D
## The shared battlefield: sky, ground, scenery, the commander cover on both
## sides and, optionally, forward cover in the troop lanes. Green Force holds
## the +Z end and Blue Force the -Z end. Scenery models are from the Toon
## Shooter Game Kit (Quaternius, CC0).

const SLOT_X: Array[float] = [-9.0, -3.0, 3.0, 9.0]
const LANE_X: Array[float] = [-6.0, 0.0, 6.0]
const BASE_Z := 8.0
const COVER_GAP := 0.95
const FIELD_COVER_Z := 3.2
const FIELD_COVER_ROW := 0.31
const SPAWN_Z := 11.5
const DUGOUT := Color("7a6a48")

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
	var illustrated: bool = options.get("illustrated", false)
	if not illustrated:
		_build_environment()
	_build_ground()
	if not illustrated:
		_build_scenery()
	var cover_hp: float = options.get("commander_cover_hp", 320.0)
	for x in SLOT_X:
		green_slots.append(Vector3(x, 0.0, BASE_Z))
		blue_slots.append(Vector3(x, 0.0, -BASE_Z))
		green_covers.append(_cover(Vector3(x, 0.0, BASE_Z - COVER_GAP), Layers.PLAYER_COVER, cover_hp, Build.GREEN))
		blue_covers.append(_cover(Vector3(x, 0.0, -BASE_Z + COVER_GAP), Layers.ENEMY_COVER, cover_hp * 1.3, Build.BLUE))
		_dugout(Vector3(x, 0.0, BASE_Z + 0.05), 1.15)
		_dugout(Vector3(x, 0.0, -BASE_Z - 0.05), 1.15)
	if options.get("field_cover", false):
		for x in LANE_X:
			green_field_covers.append(_cover(Vector3(x, 0.0, FIELD_COVER_Z), Layers.PLAYER_COVER, 260.0, Build.GREEN, FIELD_COVER_ROW))
			blue_field_covers.append(_cover(Vector3(x, 0.0, -FIELD_COVER_Z), Layers.ENEMY_COVER, 260.0, Build.BLUE, FIELD_COVER_ROW))
			for z: float in [FIELD_COVER_Z + 0.85, FIELD_COVER_Z - 0.85, -FIELD_COVER_Z + 0.85, -FIELD_COVER_Z - 0.85]:
				_dugout(Vector3(x, 0.0, z), 1.25)
	if options.get("crates", true):
		_build_crates(options.get("field_cover", false))


func _cover(at: Vector3, layer: int, hit_points: float, accent: Color, row: float = CoverBlock.ROW_HEIGHT) -> CoverBlock:
	var cover := CoverBlock.new()
	place(cover, at)
	cover.setup(layer, hit_points, accent, row)
	return cover


## A patch of dug earth where a soldier takes cover.
func _dugout(at: Vector3, half_width: float) -> void:
	var patch := Build.cylinder(1.0, 0.012, DUGOUT)
	patch.scale = Vector3(half_width, 1.0, 0.62)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place(patch, at + Vector3(0.0, 0.008, 0.0))


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("3f7fd0")
	sky_material.sky_horizon_color = Color("d9e8f2")
	sky_material.sky_curve = 0.12
	sky_material.ground_bottom_color = Color("9a8a66")
	sky_material.ground_horizon_color = Color("d9e8f2")
	sky_material.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("c9d6dc")
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _build_ground() -> void:
	var ground := Build.solid_box(Vector3(160.0, 1.0, 180.0), Build.GROUND)
	(ground.get_child(0) as MeshInstance3D).material_override = Build.ground_material(Build.GROUND, 0.06)
	place(ground, Vector3(0.0, -0.5, -20.0))
	# Faction ends and field markings, kept subtle.
	place(_flat(Vector3(30.0, 0.02, 7.0), Build.GREEN.lerp(Build.GROUND, 0.72)), Vector3(0.0, 0.004, BASE_Z + 0.5))
	place(_flat(Vector3(30.0, 0.02, 7.0), Build.BLUE.lerp(Build.GROUND, 0.74)), Vector3(0.0, 0.004, -BASE_Z - 0.5))
	place(_flat(Vector3(30.0, 0.02, 0.18), Color("e9dfc0")), Vector3(0.0, 0.006, 0.0))
	for x: float in [-15.0, 15.0]:
		place(_flat(Vector3(0.18, 0.02, 34.0), Color("e9dfc0")), Vector3(x, 0.006, 0.0))
	# Invisible walls stop stray rounds.
	place(Build.blocker(Vector3(90.0, 14.0, 1.0)), Vector3(0.0, 7.0, -44.0))
	for x: float in [-24.0, 24.0]:
		place(Build.blocker(Vector3(1.0, 6.0, 90.0)), Vector3(x, 3.0, -8.0))


func _flat(size: Vector3, colour: Color) -> MeshInstance3D:
	var strip := Build.box(size, colour)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return strip


func _prop(model: String, at: Vector3, turn_degrees: float = 0.0, size: float = 1.0, tints: Dictionary = {}) -> Node3D:
	var node := Build.prop(model, tints)
	place(node, at)
	node.rotation_degrees.y = turn_degrees
	node.scale = Vector3.ONE * size
	return node


func _build_scenery() -> void:
	# Blue end: a depot behind the Blue commander.
	_prop("Structure_2", Vector3(-10.0, 0.0, -31.0), 8.0, 1.25)
	_prop("Structure_4", Vector3(11.0, 0.0, -32.0), -6.0, 1.2)
	_prop("Container_Long", Vector3(-17.5, 0.0, -20.0), 78.0, 1.5)
	_prop("Container_Small", Vector3(17.0, 0.0, -21.0), -12.0, 1.5)
	_prop("Container_Small", Vector3(17.6, 3.15, -21.3), 4.0, 1.5)
	_prop("WaterTank_Platform", Vector3(19.5, 0.0, -13.0), 200.0, 1.5)
	_prop("Tank", Vector3(13.5, 0.0, -14.0), 150.0, 1.9, {"Tank_Main": Build.BLUE, "Tank_Main2": Build.BLUE.lightened(0.15)})
	_prop("StreetLight", Vector3(-14.5, 0.0, -13.5), 90.0, 1.2)
	_prop("Barrier_Large", Vector3(-9.0, 0.0, -24.0), 0.0, 1.0)
	_prop("Barrier_Large", Vector3(-4.6, 0.0, -24.3), 4.0, 1.0)
	_prop("Barrier_Fixed", Vector3(6.0, 0.0, -25.0), -3.0, 1.0)
	_prop("ExplodingBarrel", Vector3(-13.0, 0.0, -11.6), 0.0, 1.0)
	_prop("ExplodingBarrel", Vector3(-13.9, 0.0, -11.9), 40.0, 1.0)
	_prop("ExplodingBarrel_Spilled", Vector3(-12.6, 0.0, -12.9), 110.0, 1.0)
	_prop("Debris_Tires", Vector3(15.6, 0.0, -9.6), 30.0, 1.0)
	# The sides of the field.
	_prop("Container_Long", Vector3(-20.5, 0.0, -4.0), 92.0, 1.5)
	_prop("Container_Small", Vector3(-20.8, 0.0, 4.6), 80.0, 1.5)
	_prop("Structure_3", Vector3(22.5, 0.0, 1.0), -96.0, 1.1)
	_prop("Structure_1", Vector3(-22.5, 0.0, 12.0), 84.0, 1.1)
	_prop("TrashContainer", Vector3(18.6, 0.0, -4.5), -80.0, 1.2)
	_prop("Debris_BrokenCar", Vector3(18.3, 0.0, 6.5), 24.0, 1.25)
	_prop("Barrier_Single", Vector3(16.6, 0.0, -1.0), 88.0, 1.1)
	_prop("Barrier_Single", Vector3(16.5, 0.0, 1.4), 94.0, 1.1)
	_prop("Barrier_Single", Vector3(-16.6, 0.0, 0.2), 90.0, 1.1)
	_prop("Barrier_Trash", Vector3(-16.4, 0.0, 2.8), 84.0, 1.1)
	_prop("Pipes", Vector3(-18.0, 1.2, -9.5), 0.0, 1.0)
	_prop("StreetLight", Vector3(15.8, 0.0, 10.5), -90.0, 1.2)
	# Green end: the player's base, mostly behind the camera.
	_prop("Tank", Vector3(-13.0, 0.0, 12.5), -30.0, 1.9, {"Tank_Main": Build.GREEN, "Tank_Main2": Build.GREEN.lightened(0.15)})
	_prop("Container_Small", Vector3(14.0, 0.0, 14.5), 10.0, 1.5)
	_prop("CardboardBoxes_2", Vector3(11.8, 0.0, 12.0), 30.0, 1.3)
	# Trees and far hills close off the horizon.
	var trees: Array[Vector3] = [
		Vector3(-26.0, 0.0, -22.0), Vector3(-29.0, 0.0, -9.0), Vector3(-27.5, 0.0, 3.0), Vector3(27.0, 0.0, -16.0),
		Vector3(29.5, 0.0, -3.0), Vector3(27.0, 0.0, 9.0), Vector3(-3.0, 0.0, -40.0), Vector3(22.0, 0.0, -36.0),
		Vector3(-23.0, 0.0, -36.0), Vector3(3.0, 0.0, -43.0),
	]
	for i in trees.size():
		_prop("Tree_%d" % (i % 4 + 1), trees[i], float(i) * 67.0, 1.2 + 0.25 * float(i % 3))
	var hills: Array[Array] = [
		[Vector3(-45.0, -6.0, -75.0), Vector3(48.0, 22.0, 30.0)], [Vector3(20.0, -8.0, -85.0), Vector3(60.0, 26.0, 30.0)],
		[Vector3(70.0, -6.0, -40.0), Vector3(30.0, 18.0, 50.0)], [Vector3(-72.0, -6.0, -30.0), Vector3(30.0, 20.0, 55.0)],
		[Vector3(-70.0, -6.0, 30.0), Vector3(30.0, 15.0, 40.0)], [Vector3(70.0, -6.0, 35.0), Vector3(30.0, 16.0, 40.0)],
	]
	for hill in hills:
		var mound := Build.sphere(1.0, Color("93a46a").lerp(Build.GROUND, 0.35))
		mound.scale = hill[1]
		mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		place(mound, hill[0])
	_build_flag(Vector3(-13.5, 0.0, BASE_Z + 2.5), Build.GREEN)
	_build_flag(Vector3(13.5, 0.0, -BASE_Z - 4.0), Build.BLUE)


func _build_flag(at: Vector3, colour: Color) -> void:
	place(Build.cylinder(0.05, 4.4, Build.METAL), at + Vector3(0.0, 2.2, 0.0))
	place(Build.box(Vector3(1.4, 0.85, 0.04), colour), at + Vector3(0.74, 3.9, 0.0))
	place(Build.box(Vector3(1.4, 0.2, 0.045), Color.WHITE), at + Vector3(0.74, 3.9, 0.0))


func _build_crates(lanes_in_use: bool) -> void:
	var crates: Array[Vector3]
	if lanes_in_use:
		# Keep the troop lanes clear; crates sit at the edges only.
		crates = [
			Vector3(-13.2, 0.0, 1.0), Vector3(-12.3, 0.0, -0.2), Vector3(-12.8, 1.1, 0.4),
			Vector3(12.8, 0.0, -1.5), Vector3(13.4, 0.0, 2.6), Vector3(-13.0, 0.0, -5.0),
		]
	else:
		crates = [
			Vector3(-6.6, 0.0, 0.8), Vector3(-5.5, 0.0, 0.4), Vector3(-6.1, 1.1, 0.6),
			Vector3(7.2, 0.0, 1.6), Vector3(12.5, 0.0, -5.5), Vector3(-13.0, 0.0, -5.0),
		]
	for at in crates:
		var turn := randf_range(-18.0, 18.0)
		var crate := _prop("Crate", at, turn, 1.4)
		var wall := Build.blocker(Vector3(1.1, 1.1, 1.1))
		place(wall, at + Vector3(0.0, 0.55, 0.0))
		wall.rotation_degrees.y = turn
	_prop("Pallet", crates[3] + Vector3(1.3, 0.0, 0.4), 20.0, 1.0)
	_prop("Debris_Tires", crates[4] + Vector3(-1.4, 0.0, 0.6), 0.0, 0.9)
