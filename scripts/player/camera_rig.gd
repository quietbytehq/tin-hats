class_name CameraRig
extends Node3D
## Third-person camera behind the player's soldier. The crosshair sits at the
## centre of the screen; mouse or right stick turns the view within limits.

const BASE_FOV := 52.0
const YAW_LIMIT := 1.2
const PITCH_MIN := -0.5
const PITCH_MAX := 0.5
const MOUSE_SENSITIVITY := 0.0022
const STICK_SPEED := 1.9
const CAMERA_OFFSET := Vector3(1.15, 1.3, 3.8)

var camera: Camera3D
var follow: Node3D
var yaw := 0.0
var pitch := -0.13
## 0 = normal view, 1 = fully zoomed.
var zoom_amount := 0.0

var _pitch_pivot: Node3D
var _zoom_target := 0.0
var _zoom_fov := 45.0
var _kick := 0.0
var _shake := 0.0


func setup(follow_node: Node3D) -> void:
	follow = follow_node
	_pitch_pivot = Node3D.new()
	add_child(_pitch_pivot)
	camera = Camera3D.new()
	camera.position = CAMERA_OFFSET
	camera.fov = BASE_FOV
	camera.near = 0.1
	camera.far = 400.0
	_pitch_pivot.add_child(camera)
	camera.make_current()
	InkLines.attach(camera)
	global_position = _anchor()
	_apply()


func set_zoom(on: bool, fov: float) -> void:
	_zoom_target = 1.0 if on else 0.0
	_zoom_fov = fov


func kick(degrees: float) -> void:
	_kick += deg_to_rad(degrees)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func add_look(delta_yaw: float, delta_pitch: float) -> void:
	yaw = clampf(yaw + delta_yaw, -YAW_LIMIT, YAW_LIMIT)
	pitch = clampf(pitch + delta_pitch, PITCH_MIN, PITCH_MAX)


## Turns the view so the crosshair rests on a world point. Used by tests.
func look_at_point(point: Vector3) -> void:
	for i in 6:
		_apply()
		var to: Vector3 = point - camera.global_position
		yaw = clampf(atan2(-to.x, -to.z), -YAW_LIMIT, YAW_LIMIT)
		pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), PITCH_MIN, PITCH_MAX)
	_kick = 0.0
	_apply()


func sensitivity_scale() -> float:
	return camera.fov / BASE_FOV


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		var s := MOUSE_SENSITIVITY * sensitivity_scale()
		add_look(-motion.relative.x * s, -motion.relative.y * s)


func _process(delta: float) -> void:
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick.length_squared() > 0.0:
		var speed := STICK_SPEED * sensitivity_scale() * delta
		add_look(-stick.x * speed * (0.4 + 0.6 * stick.length()), -stick.y * speed * 0.7)
	zoom_amount = move_toward(zoom_amount, _zoom_target, delta / 0.14)
	camera.fov = lerpf(BASE_FOV, _zoom_fov, zoom_amount)
	_kick = lerpf(_kick, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_shake = maxf(0.0, _shake - delta * 2.5)
	if follow != null:
		global_position = global_position.lerp(_anchor(), clampf(delta * 9.0, 0.0, 1.0))
	_apply()


func _anchor() -> Vector3:
	if follow == null:
		return global_position
	return follow.global_position + Vector3(0.0, 1.45, 0.0)


func _apply() -> void:
	rotation.y = yaw
	_pitch_pivot.rotation.x = pitch + _kick
	var jitter := Vector3.ZERO
	if _shake > 0.0:
		jitter = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * 0.04 * _shake
	camera.position = CAMERA_OFFSET + jitter
	force_update_transform()
	_pitch_pivot.force_update_transform()
	camera.force_update_transform()
