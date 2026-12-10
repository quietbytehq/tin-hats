class_name Gong
extends Node3D
## A small steel plate on a far tower. Every hit scores; it never breaks.

signal rung(gong: Gong, points: int)

var points_value := 150
var _plate: Node3D
var _swing := 0.0
var _cooldown := 0.0


func setup() -> void:
	_plate = Node3D.new()
	add_child(_plate)
	var disc := Build.cylinder(0.42, 0.05, Color("d8c25a"))
	disc.rotation.x = PI / 2.0
	_plate.add_child(disc)
	var centre := Build.cylinder(0.14, 0.06, Color("b33a2e"))
	centre.rotation.x = PI / 2.0
	_plate.add_child(centre)
	var shape := CylinderShape3D.new()
	shape.radius = 0.44
	shape.height = 0.12
	var hitbox := Hitbox.make(self, shape, Layers.TARGET, "body")
	hitbox.rotation.x = PI / 2.0
	_plate.add_child(hitbox)


func take_hit(_damage: float, _zone: String, _point: Vector3) -> Dictionary:
	_swing = 1.0
	if _cooldown > 0.0:
		return {"hit": true, "killed": false, "head": false, "points": 0}
	_cooldown = 0.35
	rung.emit(self, points_value)
	return {"hit": true, "killed": false, "head": false, "points": points_value, "gong": true}


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_swing = maxf(0.0, _swing - delta * 1.4)
	_plate.rotation.x = sin(_swing * 14.0) * 0.5 * _swing
