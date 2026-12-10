class_name PracticeTarget
extends Node3D
## A Blue Force practice dummy. Pop-up dummies rise from behind cover for a
## few seconds; movers patrol a rail and come back after being knocked down.

signal destroyed(target: PracticeTarget, points: int, head: bool)

enum Kind { POPUP, MOVER }

const DOWN_OFFSET := -0.78
## Pop-up dummies ride a lift so the chest clears the sandbags.
const UP_OFFSET := 0.45
const HEAD_BONUS := 50

var kind: Kind = Kind.POPUP
var max_hp := 60.0
var hp := 60.0
var points_value := 100
var active := false

# Mover settings.
var limit_left := -11.0
var limit_right := 11.0
var speed := 2.5
var respawn_time := 2.5

var _figure: Node3D
var _body_box: Hitbox
var _head_box: Hitbox
var _body_mesh: MeshInstance3D
var _raise := 0.0
var _want_up := false
var _up_left := 0.0
var _fall := 0.0
var _falling := false
var _respawn_left := 0.0
var _direction := 1.0
var _flash := 0.0


func setup(target_kind: Kind) -> void:
	kind = target_kind
	_figure = Node3D.new()
	add_child(_figure)

	var post := Build.box(Vector3(0.08, 1.5, 0.06), Build.WOOD)
	post.position.y = -0.15
	_figure.add_child(post)
	_body_mesh = Build.box(Vector3(0.56, 0.86, 0.07), Build.BLUE)
	_body_mesh.position.y = 1.0
	_figure.add_child(_body_mesh)
	var ring := Build.cylinder(0.17, 0.02, Color.WHITE)
	ring.rotation.x = PI / 2.0
	ring.position = Vector3(0.0, 1.05, 0.045)
	_figure.add_child(ring)
	var bull := Build.cylinder(0.07, 0.025, Build.BLUE_DARK)
	bull.rotation.x = PI / 2.0
	bull.position = Vector3(0.0, 1.05, 0.05)
	_figure.add_child(bull)
	var head := Build.sphere(0.16, Build.SKIN.darkened(0.1))
	head.position.y = 1.6
	_figure.add_child(head)
	var hat := Build.tin_hat(Build.BLUE)
	hat.position.y = 1.67
	_figure.add_child(hat)

	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(0.6, 0.9, 0.16)
	_body_box = Hitbox.make(self, body_shape, Layers.TARGET, "body")
	_body_box.position.y = 1.0
	_figure.add_child(_body_box)
	var head_shape := SphereShape3D.new()
	head_shape.radius = 0.21
	_head_box = Hitbox.make(self, head_shape, Layers.TARGET, "head")
	_head_box.position.y = 1.64
	_figure.add_child(_head_box)

	if kind == Kind.MOVER:
		_raise = 1.0
		_direction = 1.0 if randf() < 0.5 else -1.0
		_set_active(true)
		hp = max_hp
	else:
		_set_active(false)
	_apply_pose()


## World position of the middle of the chest plate.
func chest_position() -> Vector3:
	return _body_box.global_position


func is_idle() -> bool:
	return kind == Kind.POPUP and not active and not _want_up and not _falling and _raise <= 0.01


## Raises a pop-up dummy for `duration` seconds.
func activate(duration: float) -> void:
	if kind != Kind.POPUP:
		return
	hp = max_hp
	_want_up = true
	_up_left = duration
	_fall = 0.0
	_falling = false
	_set_active(true)


func take_hit(damage: float, zone: String, _point: Vector3) -> Dictionary:
	if not active or hp <= 0.0:
		return {}
	hp -= damage
	_flash = 0.12
	var head := zone == "head"
	if hp > 0.0:
		return {"hit": true, "killed": false, "head": head, "points": 0}
	var points := points_value + (HEAD_BONUS if head else 0)
	_set_active(false)
	_falling = true
	_want_up = false
	_respawn_left = respawn_time
	destroyed.emit(self, points, head)
	return {"hit": true, "killed": true, "head": head, "points": points}


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	_body_mesh.material_override = Build.material(Color.WHITE if _flash > 0.0 else Build.BLUE)

	if _falling:
		_fall = minf(1.0, _fall + delta / 0.22)
	if kind == Kind.POPUP:
		_process_popup(delta)
	else:
		_process_mover(delta)
	_apply_pose()


func _process_popup(delta: float) -> void:
	if _want_up:
		_raise = minf(1.0, _raise + delta / 0.25)
		_up_left -= delta
		if _up_left <= 0.0:
			_want_up = false
			_set_active(false)
	elif _falling:
		_respawn_left -= delta
		if _respawn_left <= respawn_time - 0.7:
			_raise = maxf(0.0, _raise - delta / 0.3)
			if _raise <= 0.0:
				_falling = false
				_fall = 0.0
	else:
		_raise = maxf(0.0, _raise - delta / 0.3)


func _process_mover(delta: float) -> void:
	if _falling:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_falling = false
			_fall = 0.0
			hp = max_hp
			_direction = 1.0 if randf() < 0.5 else -1.0
			position.x = limit_left if _direction > 0.0 else limit_right
			_set_active(true)
		return
	position.x += _direction * speed * delta
	if position.x > limit_right:
		position.x = limit_right
		_direction = -1.0
	elif position.x < limit_left:
		position.x = limit_left
		_direction = 1.0


func _apply_pose() -> void:
	_figure.position.y = lerpf(DOWN_OFFSET, UP_OFFSET, _raise) if kind == Kind.POPUP else 0.0
	_figure.rotation.x = -_fall * deg_to_rad(82.0)


func _set_active(value: bool) -> void:
	active = value
	_body_box.set_enabled(value)
	_head_box.set_enabled(value)
