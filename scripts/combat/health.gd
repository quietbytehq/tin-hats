class_name Health
extends Node
## Separate health and armour meters. While armour remains it absorbs a share
## of each hit equal to `protection`; the rest reaches health.

signal changed
signal damaged(amount: float)
signal died

@export var max_health := 100.0
@export var max_armour := 60.0
@export_range(0.0, 1.0) var protection := 0.35

var health := 100.0
var armour := 60.0


func _ready() -> void:
	reset()


func reset() -> void:
	health = max_health
	armour = max_armour
	changed.emit()


func is_dead() -> bool:
	return health <= 0.0


func apply_damage(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	var absorbed: float = minf(armour, amount * protection)
	armour -= absorbed
	health = maxf(0.0, health - (amount - absorbed))
	damaged.emit(amount)
	changed.emit()
	if is_dead():
		died.emit()


func heal(amount: float) -> void:
	if is_dead():
		return
	health = minf(max_health, health + amount)
	changed.emit()


func add_armour(amount: float) -> void:
	if is_dead():
		return
	armour = minf(max_armour, armour + amount)
	changed.emit()
