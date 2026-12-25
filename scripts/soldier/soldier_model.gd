class_name SoldierModel
extends Node3D
## The animated soldier. Wraps the Tin Hats soldier rig (built by
## tools/blender/make_cast.py), dresses it from a CharacterLook, and drives
## its animations, face and speech from a few simple properties. Faces -Z.

const SCENE_PATH := "res://assets/models/cast/soldier.glb"
const GUN_PATH := "res://assets/models/toon_shooter/guns/%s.gltf"
## How far a ducked soldier sinks so the hat clears the sandbags. Cover
## positions are drawn as shallow dugouts, which hides the sunk legs.
const DUCK_SINK := 0.3
const LOOPS: Array[String] = ["Duck", "Cower", "Aim", "Run", "Cheer", "Laugh", "Sad"]
const DEATHS: Array[String] = ["Death_Back", "Death_Spin"]
const FLASH_PARTS: Array[String] = ["Team", "Hat", "Skin", "TeamDark"]
const GUN_SCALE := {"Sniper": 0.62, "Pistol": 0.8}

## 0 = ducked behind cover, 1 = standing.
var stance := 0.0
var aim_yaw := 0.0
var aim_pitch := 0.0
## True while running between positions.
var moving := false
## Direction of travel relative to straight ahead, used while moving.
var run_yaw := 0.0
## 0 = alive, 1 = lying down.
var down := 0.0
var look: CharacterLook

var _pivot: Node3D
var _rig: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _hand: BoneAttachment3D
var _gun_holder: Node3D
var _gun: MeshInstance3D
var _torso_bone := -1
var _head_bone := -1
var _size := 1.0
var _colour := Color.WHITE
var _clip := ""
var _flash := 0.0
var _materials := {}
## Outline width by material; small details get a thin line or none.
const INK_WIDTH := {
	"Pupil": 0.0, "Teeth": 0.0, "Tongue": 0.0, "Ember": 0.0, "Cheek": 0.0, "Scar": 0.0,
	"Gold": 0.008, "EyeWhite": 0.011, "Mouth": 0.008, "Hair": 0.013, "Metal": 0.012,
	"Cigar": 0.008, "Black": 0.01,
}
static var _inks := {}
var _hitboxes: Array[Hitbox] = []
var _yaw := 0.0
var _death := ""
var _emote := ""
var _emote_left := 0.0
var _emote_turn := false
var _cower_left := 0.0
var _fidget_in := 4.0
var _blink_in := 2.0
var _face_mesh: MeshInstance3D
var _face_material: StandardMaterial3D
var _expression := "normal"
var _face := ""
var _face_left := 0.0
var _bubble: Label3D
var _bubble_left := 0.0
var _rig_path := ""
var _weapon := "AK"


func setup(colour: Color, size: float = 1.0, character: CharacterLook = null, initial_weapon := "AK") -> void:
	_weapon = initial_weapon
	_colour = colour
	_pivot = Node3D.new()
	add_child(_pivot)
	_death = DEATHS[randi() % DEATHS.size()]
	_fidget_in = randf_range(3.0, 9.0)
	_blink_in = randf_range(0.5, 4.0)
	if character == null:
		character = Cast.infantry()
		character.size = 1.0
	_size = size
	apply_look(character)
	_play("Duck")


## Loads the body: the hand-built soldier, or a generated character.
func _build_rig(path: String) -> void:
	if _rig != null:
		_rig.free()
	_rig_path = path
	_rig = (load(path) as PackedScene).instantiate()
	# The rig faces +Z; this game's soldiers face -Z.
	_rig.rotation.y = PI
	_pivot.add_child(_rig)
	_skeleton = _rig.find_child("Skeleton3D", true, false)
	_player = _rig.find_child("AnimationPlayer", true, false)
	_torso_bone = _skeleton.find_bone("Torso")
	_head_bone = _skeleton.find_bone("Head")
	for clip in LOOPS:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_hand = BoneAttachment3D.new()
	_skeleton.add_child(_hand)
	_hand.bone_name = "HandR"
	_gun_holder = null
	_gun = null
	_clip = ""
	_face_mesh = _rig.find_child("Face", true, false) as MeshInstance3D
	_face_material = null
	if _face_mesh != null:
		_face_material = StandardMaterial3D.new()
		_face_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_face_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_face_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_face_material.render_priority = 1
		_face_mesh.set_surface_override_material(0, _face_material)
		_face_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Dresses the soldier. Safe to call again to change character.
func apply_look(character: CharacterLook) -> void:
	look = character
	var path := look.model if look.model != "" else SCENE_PATH
	if path != _rig_path:
		_build_rig(path)
		set_weapon(_weapon)
	_rig.scale = Vector3.ONE * _size * look.size
	_materials.clear()
	if look.model != "":
		# A generated character: its colours are painted on the mesh.
		var material := ShaderMaterial.new()
		material.shader = load("res://assets/shaders/generated.gdshader")
		material.set_shader_parameter("team_hue", _colour.h)
		_materials["Team"] = material
		for node in _skeleton.find_children("*", "MeshInstance3D", false, false):
			(node as MeshInstance3D).material_override = material
		_face = ""
		return
	var palette := {
		"Team": _colour,
		"TeamDark": _colour.darkened(0.42).lerp(Color("5a5446"), 0.3),
		"Hat": _colour.darkened(0.14),
	}
	for key: String in look.colours:
		palette[key] = look.colours[key]
	for node in _skeleton.find_children("*", "MeshInstance3D", false, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node == _face_mesh:
			continue
		mesh_node.visible = mesh_node.name == &"Body" or look.parts.has(String(mesh_node.name))
		for surface in mesh_node.mesh.get_surface_count():
			var original := mesh_node.mesh.surface_get_material(surface) as StandardMaterial3D
			if original == null:
				continue
			var key := original.resource_name
			if not _materials.has(key):
				var colour: Color = palette.get(key, original.albedo_color)
				var material := comic_material(colour, INK_WIDTH.get(key, 0.02))
				if key in ["Skin", "EyeWhite", "Hair", "Cheek", "Teeth"]:
					material.set_shader_parameter("dots_on", 0.0)
				if key == "Ember":
					material.set_shader_parameter("flash", Color("ff6a1a"))
				_materials[key] = material
			mesh_node.set_surface_override_material(surface, _materials[key])
	_face = ""
	_show("normal")


## Flat comic colour with an ink outline of the given width.
static func comic_material(colour: Color, ink_width: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/comic.gdshader")
	material.set_shader_parameter("albedo", colour)
	if ink_width > 0.0:
		if not _inks.has(ink_width):
			var ink := ShaderMaterial.new()
			ink.shader = load("res://assets/shaders/ink_outline.gdshader")
			ink.set_shader_parameter("width", ink_width)
			_inks[ink_width] = ink
		material.next_pass = _inks[ink_width]
	return material


func total_size() -> float:
	return _size * (look.size if look != null else 1.0)


func set_weapon(gun_name: String) -> void:
	if _gun_holder != null and gun_name == _weapon:
		return
	_weapon = gun_name
	if _gun_holder != null:
		_gun_holder.queue_free()
		_gun_holder = null
		_gun = null
	var path := GUN_PATH % gun_name
	if not ResourceLoader.exists(path):
		return
	_gun_holder = (load(path) as PackedScene).instantiate()
	_hand.add_child(_gun_holder)
	# In the rest pose the arm hangs down: the barrel (the gun's -X) points
	# down the arm and the gun's top faces the way the soldier faces.
	var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone("HandR")).basis.orthonormalized()
	var wanted := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
	# On a generated character the arm does not hang straight down at rest;
	# allow for the difference so the gun still sits right in the hand.
	var along := rest.y.normalized()
	if along.dot(Vector3.DOWN) < 0.999:
		wanted = Basis(Quaternion(along, Vector3.DOWN)).inverse() * wanted
	var gun_scale: float = GUN_SCALE.get(gun_name, 0.85)
	_gun_holder.transform = Transform3D((rest.inverse() * wanted).scaled(Vector3.ONE * gun_scale), Vector3(0.0, 0.05, 0.0))
	for node in _gun_holder.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if _gun == null:
			_gun = mesh_node
		for surface in mesh_node.mesh.get_surface_count():
			var original := mesh_node.mesh.surface_get_material(surface) as StandardMaterial3D
			var colour := original.albedo_color if original != null else Color("6a6f78")
			mesh_node.set_surface_override_material(surface, comic_material(colour, 0.0))


## Adds shootable body, head and leg colliders that follow the animation.
func add_hitboxes(target: Node, layer: int) -> Array[Hitbox]:
	var s := total_size()
	var chest := BoxShape3D.new()
	chest.size = Vector3(0.58, 0.56, 0.44) * s
	var head := SphereShape3D.new()
	head.radius = 0.34 * s
	var legs := BoxShape3D.new()
	legs.size = Vector3(0.46, 0.5, 0.36) * s
	for entry: Array in [[chest, "body"], [head, "head"], [legs, "body"]]:
		var box := Hitbox.make(target, entry[0], layer, entry[1])
		add_child(box)
		_hitboxes.append(box)
	_place_hitboxes()
	return _hitboxes


## Attaches a node in front of the soldier, in soldier space (-Z is forward).
func add_front(node: Node3D, at: Vector3) -> void:
	_pivot.add_child(node)
	node.position = at


func kick() -> void:
	if _clip == "Aim" or _clip == "Shoot":
		_clip = "Shoot"
		_player.stop()
		_player.play("Shoot")
		_set_face("shout", 0.25)


func flash_hit() -> void:
	_flash = 0.15
	for key: String in FLASH_PARTS:
		if _materials.has(key):
			(_materials[key] as ShaderMaterial).set_shader_parameter("flash", Color(0.9, 0.2, 0.15))
	_set_face("ouch", 0.5)
	if stance < 0.5 and not moving and down <= 0.0:
		_cower_left = 1.2


## Plays a gesture ("Cheer", "Laugh", "Sad", "Salute") for a while. With
## turn, the soldier faces back toward the player's camera.
func emote(clip: String, seconds: float, turn: bool = false) -> void:
	if seconds > 1.0 and _clip == clip:
		_player.stop()
		_player.play(clip)
	_emote = clip
	_emote_left = seconds
	_emote_turn = turn
	if clip == "Cheer" or clip == "Laugh":
		_set_face("happy", seconds)
	elif clip == "Sad":
		_set_face("sad", seconds)


## Shows a line of speech over the soldier's head.
func say(text: String, seconds: float = 2.2) -> void:
	if text == "" or down > 0.0:
		return
	if _bubble == null:
		_bubble = Label3D.new()
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.no_depth_test = true
		_bubble.fixed_size = true
		_bubble.pixel_size = 0.0007
		_bubble.font_size = 40
		_bubble.outline_size = 12
		_bubble.outline_modulate = Color(0.08, 0.09, 0.1, 0.95)
		_bubble.width = 620.0
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble.render_priority = 5
		add_child(_bubble)
	_bubble.text = text
	_bubble.modulate = Color.WHITE
	_bubble.visible = true
	_bubble_left = seconds
	if _face == "":
		_set_face("shout", minf(seconds, 0.9))


## Says one of the character's own lines for an occasion.
func say_line(occasion: String, seconds: float = 2.2) -> void:
	if look != null:
		say(look.line(occasion), seconds)


func is_speaking() -> bool:
	return _bubble_left > 0.0


func chest_position() -> Vector3:
	return _bone_position(_torso_bone) + Vector3(0.0, 0.16 * total_size(), 0.0)


func head_position() -> Vector3:
	return _bone_position(_head_bone) + Vector3(0.0, 0.3 * total_size(), 0.0)


func muzzle_position() -> Vector3:
	if _gun == null:
		return chest_position()
	var box := _gun.get_aabb()
	return _gun.global_transform * Vector3(box.position.x, box.get_center().y, 0.0)


func _bone_position(bone: int) -> Vector3:
	if bone < 0:
		return global_position + Vector3(0.0, 1.0, 0.0)
	return (_skeleton.global_transform * _skeleton.get_bone_global_pose(bone)).origin


func _play(clip: String, blend: float = 0.15) -> void:
	if _clip == clip:
		return
	_clip = clip
	_player.play(clip, blend)


func _show(expression: String) -> void:
	if _face_material == null:
		return
	if _expression == expression and _face_material.albedo_texture != null:
		return
	_expression = expression
	_face_material.albedo_texture = look.face_texture(expression)


## Wears an expression ("shout", "ouch", "happy", "sad") for a while.
func _set_face(expression: String, seconds: float) -> void:
	_face = expression
	_face_left = seconds
	_show(expression)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			for key: String in FLASH_PARTS:
				if _materials.has(key):
					(_materials[key] as ShaderMaterial).set_shader_parameter("flash", Color.BLACK)
	if _face != "":
		_face_left -= delta
		if _face_left <= 0.0:
			_face = ""
			_show("normal")
	if _bubble_left > 0.0:
		_bubble_left -= delta
		_bubble.global_position = head_position() + Vector3(0.0, 0.75 * total_size(), 0.0)
		_bubble.modulate.a = clampf(_bubble_left / 0.3, 0.0, 1.0)
		_bubble.outline_modulate.a = 0.95 * _bubble.modulate.a
		if _bubble_left <= 0.0:
			_bubble.visible = false
	if _face == "" and down <= 0.0:
		_blink_in -= delta
		_show("blink" if _blink_in < 0.0 else "normal")
		if _blink_in < -0.11:
			_blink_in = randf_range(1.8, 5.0)
	_emote_left -= delta
	_cower_left -= delta

	var crouch := clampf(1.0 - stance, 0.0, 1.0)
	var turn := false
	if down > 0.0:
		_play(_death, 0.08)
		crouch = 0.0
		_show("ouch")
	elif moving:
		_play("Run", 0.12)
		crouch = 0.0
	elif _emote_left > 0.0:
		_play(_emote, 0.15)
		crouch = 0.0
		turn = _emote_turn
	elif stance < 0.5:
		if _cower_left > 0.0:
			_play("Cower", 0.1)
		elif _clip == "Fidget" and _player.is_playing():
			pass
		else:
			_play("Duck", 0.15)
			_fidget_in -= delta
			if _fidget_in <= 0.0:
				_fidget_in = randf_range(5.0, 12.0)
				_play("Fidget", 0.2)
	elif _clip == "Shoot" and _player.is_playing():
		pass
	else:
		_play("Aim", 0.1)

	var want_yaw := aim_yaw
	if moving and down <= 0.0:
		want_yaw = run_yaw
	elif turn:
		want_yaw = PI
	_yaw = lerp_angle(_yaw, want_yaw, clampf(delta * 14.0, 0.0, 1.0))
	_pivot.rotation.y = _yaw
	var sink := DUCK_SINK * total_size() * crouch if not moving else 0.0
	_pivot.position.y = lerpf(_pivot.position.y, -sink, clampf(delta * 18.0, 0.0, 1.0))
	_place_hitboxes()


func _place_hitboxes() -> void:
	if _hitboxes.size() < 3:
		return
	_hitboxes[0].global_position = chest_position()
	_hitboxes[1].global_position = head_position()
	_hitboxes[2].global_position = _pivot.global_position + Vector3(0.0, 0.3 * total_size(), 0.0)
