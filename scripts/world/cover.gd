class_name CoverBlock
extends Node3D
## A destructible sandbag wall. Loses a row of bags for each third of its
## hit points and stops giving cover when the last row goes.

signal damaged(cover: CoverBlock)
signal destroyed(cover: CoverBlock)

const WIDTH := 2.4
const DEPTH := 0.7
const ROWS := 3
const ROW_HEIGHT := 0.38

var max_hp := 300.0
var hp := 300.0
## Height of one row of bags. Forward troop cover is built lower so a
## standing troop's chest shows above it.
var row_height := ROW_HEIGHT

var _rows: Array[Node3D] = []
var _hitbox: Hitbox
var _shape: BoxShape3D
var _rubble: Node3D


func setup(layer: int, hit_points: float, accent: Color, bag_height: float = ROW_HEIGHT) -> void:
	row_height = bag_height
	max_hp = hit_points
	hp = hit_points
	for row in ROWS:
		var holder := Node3D.new()
		holder.position.y = row_height * (row + 0.5)
		var count := 3 if row % 2 == 0 else 2
		var bag_length := WIDTH / 3.0
		for i in count:
			var bag := Build.capsule(row_height * 0.52, bag_length * 1.02, Build.SANDBAG.darkened(0.05 * ((row + i) % 2)))
			bag.rotation.z = PI / 2.0
			bag.scale = Vector3(1.0, 1.0, DEPTH / (row_height * 1.04))
			bag.position.x = (i - (count - 1) / 2.0) * bag_length
			holder.add_child(bag)
		add_child(holder)
		_rows.append(holder)
	# Faction marker so each side's cover reads at a glance.
	var marker := Build.box(Vector3(0.5, 0.16, 0.03), accent)
	marker.position = Vector3(0.0, 0.0, DEPTH * 0.5 + 0.02)
	_rows[1].add_child(marker)
	var marker_back := Build.box(Vector3(0.5, 0.16, 0.03), accent)
	marker_back.position = Vector3(0.0, 0.0, -DEPTH * 0.5 - 0.02)
	_rows[1].add_child(marker_back)

	_rubble = Node3D.new()
	for i in 4:
		var flat := Build.capsule(0.16, 0.7, Build.SANDBAG.darkened(0.2))
		flat.rotation = Vector3(0.0, i * 0.9, PI / 2.0)
		flat.scale.y = 0.45
		flat.position = Vector3((i - 1.5) * 0.55, 0.07, (i % 2 - 0.5) * 0.4)
		_rubble.add_child(flat)
	_rubble.visible = false
	add_child(_rubble)

	_shape = BoxShape3D.new()
	_hitbox = Hitbox.make(self, _shape, layer, "cover")
	add_child(_hitbox)
	_refresh()


func is_intact() -> bool:
	return hp > 0.0


func fraction() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)


func height() -> float:
	return row_height * _rows_standing()


func repair() -> void:
	hp = max_hp
	_hitbox.set_enabled(true)
	_refresh()


func take_hit(damage: float, _zone: String, _point: Vector3) -> Dictionary:
	if not is_intact():
		return {}
	hp = maxf(0.0, hp - damage)
	_refresh()
	damaged.emit(self)
	if not is_intact():
		_hitbox.set_enabled(false)
		destroyed.emit(self)
	return {"hit": false, "cover": true, "killed": not is_intact()}


func _rows_standing() -> int:
	if hp <= 0.0:
		return 0
	return int(ceil(fraction() * ROWS))


func _refresh() -> void:
	var standing := _rows_standing()
	for row in ROWS:
		_rows[row].visible = row < standing
	_rubble.visible = standing == 0
	var h: float = maxf(0.05, row_height * standing)
	_shape.size = Vector3(WIDTH, h, DEPTH)
	_hitbox.position.y = h * 0.5
