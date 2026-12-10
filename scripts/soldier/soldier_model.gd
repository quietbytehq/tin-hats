class_name SoldierModel
extends Node3D
## Placeholder soldier built from primitives, posed in code. Faces -Z.
## Replaced by a modelled, rigged soldier in phase 5.

const CROUCH_DROP := 0.8

## 0 = ducked behind cover, 1 = standing.
var stance := 0.0
var aim_yaw := 0.0
var aim_pitch := 0.0
## -1..1 sideways lean while changing cover.
var lean := 0.0
## 0 = alive, 1 = lying down.
var down := 0.0

var _body: Node3D
var _torso: Node3D
var _gun: Node3D
var _barrel: MeshInstance3D
var _muzzle: Marker3D
var _kick := 0.0
var _flash := 0.0
var _tunic: Array[MeshInstance3D] = []
var _colour := Build.GREEN


func setup(colour: Color) -> void:
	_colour = colour
	_body = Node3D.new()
	add_child(_body)

	for side in [-1.0, 1.0]:
		var leg := Build.capsule(0.09, 0.88, colour.darkened(0.25))
		leg.position = Vector3(0.11 * side, 0.44, 0.0)
		_body.add_child(leg)
		var boot := Build.box(Vector3(0.14, 0.1, 0.26), Color("2c2c2c"))
		boot.position = Vector3(0.11 * side, 0.05, -0.04)
		_body.add_child(boot)

	_torso = Node3D.new()
	_torso.position.y = 0.86
	_body.add_child(_torso)
	var chest := Build.capsule(0.2, 0.66, colour)
	chest.position.y = 0.33
	_torso.add_child(chest)
	_tunic.append(chest)
	var pack := Build.box(Vector3(0.3, 0.34, 0.14), colour.darkened(0.3))
	pack.position = Vector3(0.0, 0.36, 0.2)
	_torso.add_child(pack)
	var head := Build.sphere(0.15, Build.SKIN)
	head.position.y = 0.8
	_torso.add_child(head)
	var hat := Build.tin_hat(colour)
	hat.position.y = 0.87
	_torso.add_child(hat)

	_gun = Node3D.new()
	_gun.position = Vector3(0.17, 0.46, -0.28)
	_torso.add_child(_gun)
	var receiver := Build.box(Vector3(0.07, 0.12, 0.46), Build.METAL)
	_gun.add_child(receiver)
	var stock := Build.box(Vector3(0.06, 0.1, 0.22), Build.WOOD)
	stock.position = Vector3(0.0, -0.02, 0.32)
	_gun.add_child(stock)
	_barrel = Build.cylinder(0.022, 1.0, Build.METAL.darkened(0.3))
	_barrel.rotation.x = PI / 2.0
	_gun.add_child(_barrel)
	_muzzle = Marker3D.new()
	_gun.add_child(_muzzle)
	set_barrel(0.45)

	for side in [-1.0, 1.0]:
		var arm := Build.capsule(0.06, 0.5, colour)
		arm.position = Vector3(0.2 * side, 0.44, -0.16)
		arm.rotation = Vector3(deg_to_rad(-62.0), 0.0, deg_to_rad(-14.0 * side))
		_torso.add_child(arm)
		_tunic.append(arm)
	_apply(1.0)


## Attaches a node (a hitbox, a shield) to the torso so it follows the pose.
func add_to_torso(node: Node3D, at: Vector3) -> void:
	_torso.add_child(node)
	node.position = at


## Attaches a node to the lower body so it follows crouching.
func add_to_body(node: Node3D, at: Vector3) -> void:
	_body.add_child(node)
	node.position = at


func set_barrel(length: float) -> void:
	_barrel.scale = Vector3(1.0, length, 1.0)
	_barrel.position = Vector3(0.0, 0.01, -0.23 - length * 0.5)
	_muzzle.position = Vector3(0.0, 0.01, -0.23 - length)


func kick() -> void:
	_kick = 1.0


func flash_hit() -> void:
	_flash = 0.15


func muzzle_position() -> Vector3:
	return _muzzle.global_position


func chest_position() -> Vector3:
	return _torso.global_position + Vector3(0.0, 0.35, 0.0)


func _process(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 12.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		var tint := Color("ff5a4a") if _flash > 0.0 else _colour
		for part in _tunic:
			part.material_override = Build.material(tint)
	_apply(delta)


func _apply(_delta: float) -> void:
	var crouch := 1.0 - stance
	_body.position.y = -CROUCH_DROP * crouch - down * 0.75
	_body.rotation.z = -lean * deg_to_rad(16.0)
	_body.rotation.x = down * deg_to_rad(78.0)
	_torso.rotation.y = aim_yaw
	_torso.rotation.x = deg_to_rad(-26.0) * crouch + aim_pitch * 0.35 * stance
	_gun.rotation.x = aim_pitch * 0.65 * stance + deg_to_rad(24.0) * crouch
	_gun.position.z = -0.28 + _kick * 0.05
