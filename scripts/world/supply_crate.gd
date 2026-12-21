class_name SupplyCrate
extends Node3D
## A medical crate dropped onto the field. Shoot it open to collect it.

signal collected(crate: SupplyCrate)
signal expired(crate: SupplyCrate)

var hp := 30.0
var lifetime := 12.0
var _drop := 0.0
var _hitbox: Hitbox
var _done := false


func setup() -> void:
	var crate := Build.prop("Health")
	crate.scale = Vector3.ONE * 1.25
	add_child(crate)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.85, 0.65, 0.85)
	_hitbox = Hitbox.make(self, shape, Layers.TARGET, "body")
	_hitbox.position.y = 0.3
	add_child(_hitbox)
	_apply()


func take_hit(damage: float, _zone: String, _point: Vector3) -> Dictionary:
	if _done:
		return {}
	hp -= damage
	if hp > 0.0:
		return {"hit": true, "killed": false, "head": false, "points": 0}
	_done = true
	collected.emit(self)
	queue_free()
	return {"hit": true, "killed": true, "head": false, "points": 0, "supply": true}


func _process(delta: float) -> void:
	_drop = minf(1.0, _drop + delta / 0.9)
	lifetime -= delta
	if lifetime <= 0.0 and not _done:
		_done = true
		expired.emit(self)
		queue_free()
	_apply()


func _apply() -> void:
	var t := 1.0 - _drop
	position.y = t * t * 7.0
