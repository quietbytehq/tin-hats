class_name CoverBlock
extends Node3D
## A destructible sandbag wall. It shrinks as it takes damage and stops
## giving cover when its hit points run out. Uses the sandbag model from the
## Toon Shooter Game Kit (Quaternius, CC0).

signal damaged(cover: CoverBlock)
signal destroyed(cover: CoverBlock)

const WIDTH := 2.4
const DEPTH := 0.7
const ROWS := 3
const ROW_HEIGHT := 0.38
# Size of the kit's sandbag wall at scale 1.
const MODEL_WIDTH := 3.35
const MODEL_HEIGHT := 1.28
const MODEL_DEPTH := 0.92

var max_hp := 300.0
var hp := 300.0
## Height of one row of bags. Forward troop cover is built lower so a
## standing troop's chest shows above it.
var row_height := ROW_HEIGHT

var _wall: Node3D
var _hitbox: Hitbox
var _shape: BoxShape3D
var _rubble: Node3D
var _shown := 1.0


func setup(layer: int, hit_points: float, accent: Color, bag_height: float = ROW_HEIGHT) -> void:
	row_height = bag_height
	max_hp = hit_points
	hp = hit_points

	_wall = Node3D.new()
	add_child(_wall)
	var bags := Build.prop("SackTrench")
	bags.position = Vector3(0.04, 0.03, -0.09)
	_wall.add_child(bags)

	# A small pennant marks Blue cover. Green cover has none, so nothing
	# stands between the player and the field.
	if layer == Layers.ENEMY_COVER:
		var pole := Build.cylinder(0.022, 0.75, Build.METAL)
		pole.position = Vector3(WIDTH * 0.5 - 0.1, row_height * ROWS + 0.22, 0.0)
		add_child(pole)
		var pennant := Build.box(Vector3(0.32, 0.2, 0.02), accent)
		pennant.position = Vector3(WIDTH * 0.5 - 0.28, row_height * ROWS + 0.48, 0.0)
		add_child(pennant)

	_rubble = Node3D.new()
	var flat := Build.prop("SackTrench_Small")
	flat.scale = Vector3(0.8, 0.16, 0.9)
	_rubble.add_child(flat)
	var pile := Build.prop("Debris_Pile")
	pile.scale = Vector3.ONE * 0.5
	pile.position = Vector3(0.5, 0.0, 0.1)
	_rubble.add_child(pile)
	_rubble.visible = false
	add_child(_rubble)

	_shape = BoxShape3D.new()
	_hitbox = Hitbox.make(self, _shape, layer, "cover")
	add_child(_hitbox)
	_refresh(true)


func is_intact() -> bool:
	return hp > 0.0


func fraction() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)


func height() -> float:
	return row_height * _rows_standing()


func repair() -> void:
	hp = max_hp
	_hitbox.set_enabled(true)
	_refresh(false)


func take_hit(damage: float, _zone: String, _point: Vector3) -> Dictionary:
	if not is_intact():
		return {}
	hp = maxf(0.0, hp - damage)
	_refresh(false)
	damaged.emit(self)
	if not is_intact():
		_hitbox.set_enabled(false)
		destroyed.emit(self)
	return {"hit": false, "cover": true, "killed": not is_intact()}


func _rows_standing() -> int:
	if hp <= 0.0:
		return 0
	return int(ceil(fraction() * ROWS))


func _refresh(instant: bool) -> void:
	var standing := _rows_standing()
	_wall.visible = standing > 0
	_rubble.visible = standing == 0
	var h: float = maxf(0.05, row_height * standing)
	_shape.size = Vector3(WIDTH, h, DEPTH)
	_hitbox.position.y = h * 0.5
	_shown = float(standing) / float(ROWS)
	var target := Vector3(WIDTH / MODEL_WIDTH, maxf(0.05, row_height * standing / MODEL_HEIGHT), DEPTH / MODEL_DEPTH * 1.15)
	if instant or not is_inside_tree():
		_wall.scale = target
	else:
		var tween := create_tween()
		tween.tween_property(_wall, "scale", target, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
