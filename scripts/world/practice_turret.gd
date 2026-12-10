class_name PracticeTurret
extends Node3D
## A scripted practice gun. It blinks a warning light, then fires a short
## burst at the player's position. It is not an AI opponent.

signal shot(turret: PracticeTurret, from: Vector3)
signal warning(turret: PracticeTurret)
signal destroyed(turret: PracticeTurret, points: int)

enum Phase { IDLE, WARN, BURST, DEAD }

var max_hp := 150.0
var hp := 150.0
var points_value := 250
var interval := 5.5
var burst_size := 4
var burst_spacing := 0.15
var warn_time := 0.9
var respawn_time := 18.0
var aim_target: Node3D
var enabled := true

var _phase: Phase = Phase.IDLE
var _timer := 0.0
var _shots_left := 0
var _head: Node3D
var _barrel_tip: Marker3D
var _light: MeshInstance3D
var _hitbox: Hitbox
var _blink := 0.0
var _tilt := 0.0


func setup() -> void:
	var post := Build.cylinder(0.09, 1.5, Build.METAL)
	post.position.y = 0.75
	add_child(post)
	var base := Build.cylinder(0.3, 0.1, Build.METAL.darkened(0.2))
	base.position.y = 0.05
	add_child(base)
	_head = Node3D.new()
	_head.position.y = 1.65
	add_child(_head)
	_head.add_child(Build.box(Vector3(0.5, 0.36, 0.62), Build.BLUE_DARK))
	var barrel := Build.cylinder(0.045, 0.7, Build.METAL.darkened(0.3))
	barrel.rotation.x = PI / 2.0
	barrel.position = Vector3(0.0, 0.0, -0.6)
	_head.add_child(barrel)
	_barrel_tip = Marker3D.new()
	_barrel_tip.position = Vector3(0.0, 0.0, -0.98)
	_head.add_child(_barrel_tip)
	_light = Build.sphere(0.08, Color("3a1010"))
	_light.position = Vector3(0.0, 0.26, 0.0)
	_head.add_child(_light)

	var shape := BoxShape3D.new()
	shape.size = Vector3(0.62, 0.5, 0.74)
	_hitbox = Hitbox.make(self, shape, Layers.TARGET, "body")
	_head.add_child(_hitbox)
	_timer = interval * randf_range(0.4, 1.0)


func is_alive() -> bool:
	return _phase != Phase.DEAD


func muzzle_position() -> Vector3:
	return _barrel_tip.global_position


func take_hit(damage: float, _zone: String, _point: Vector3) -> Dictionary:
	if _phase == Phase.DEAD:
		return {}
	hp -= damage
	if hp > 0.0:
		return {"hit": true, "killed": false, "head": false, "points": 0}
	_phase = Phase.DEAD
	_timer = respawn_time
	_hitbox.set_enabled(false)
	destroyed.emit(self, points_value)
	return {"hit": true, "killed": true, "head": false, "points": points_value}


func _process(delta: float) -> void:
	_blink += delta
	match _phase:
		Phase.DEAD:
			_tilt = minf(1.0, _tilt + delta * 3.0)
			_timer -= delta
			if _timer <= 0.0:
				hp = max_hp
				_tilt = 0.0
				_hitbox.set_enabled(true)
				_phase = Phase.IDLE
				_timer = interval
		Phase.IDLE:
			_track(delta)
			_timer -= delta
			if _timer <= 0.0 and enabled and aim_target != null:
				_phase = Phase.WARN
				_timer = warn_time
				warning.emit(self)
		Phase.WARN:
			_track(delta)
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.BURST
				_shots_left = burst_size
				_timer = 0.0
		Phase.BURST:
			_track(delta)
			_timer -= delta
			if _timer <= 0.0:
				shot.emit(self, muzzle_position())
				_shots_left -= 1
				_timer = burst_spacing
				if _shots_left <= 0:
					_phase = Phase.IDLE
					_timer = interval
	_update_light()
	if _phase == Phase.DEAD:
		_head.rotation.x = -_tilt * deg_to_rad(38.0)


func _track(delta: float) -> void:
	if aim_target == null:
		return
	var to: Vector3 = aim_target.global_position + Vector3(0.0, 1.2, 0.0) - _head.global_position
	if to.length() < 0.1:
		return
	var want := Basis.looking_at(to.normalized(), Vector3.UP)
	_head.global_basis = _head.global_basis.slerp(want, clampf(delta * 6.0, 0.0, 1.0)).orthonormalized()


func _update_light() -> void:
	var colour := Color("3a1010")
	var glow := 0.0
	if _phase == Phase.WARN or _phase == Phase.BURST:
		if fmod(_blink, 0.2) < 0.1 or _phase == Phase.BURST:
			colour = Color("ff3b2e")
			glow = 2.5
	elif _phase == Phase.DEAD:
		colour = Color("222222")
	_light.material_override = Build.material(colour, glow)
