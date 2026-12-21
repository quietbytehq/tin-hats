class_name PlayerSoldier
extends Node3D
## The player's soldier: ducks behind cover, pops up to fire, moves between
## fixed cover slots. Movement follows the WarFriends model chosen for 1.0.

signal shot_fired(weapon: WeaponData, from: Vector3, to: Vector3, result: Dictionary, normal: Vector3)
signal weapon_changed(weapon: WeaponState)
signal reload_started(weapon: WeaponState)
signal reload_finished(weapon: WeaponState)
signal dry_fire
signal slot_changed(index: int)
signal hurt(amount: float)
signal went_down

enum State { READY, MOVING, DOWN }

const RISE_TIME := 0.16
const DUCK_TIME := 0.2
const MOVE_TIME := 0.42
const SWITCH_TIME := 0.3
const FIRE_BUFFER := 0.35
## Share of an incoming round's damage that sandbags take.
const COVER_DAMAGE_SCALE := 0.5
const ACTIONS: Array[StringName] = [&"fire", &"zoom", &"cover_left", &"cover_right", &"reload"]

var team := 0
## While frozen the soldier stays ducked and ignores input.
var frozen := false
var health: Health
var model: SoldierModel
var rig: CameraRig
var weapons: Array[WeaponState] = []
var weapon_index := 0
var slots: Array[Vector3] = []
var covers: Array[CoverBlock] = []
var slot_index := 0
var state: State = State.READY
var stance := 0.0
var shots_fired := 0
var shots_hit := 0
## Test hook: action name -> bool. Overrides real input when present.
var input_override: Dictionary = {}

var _held: Dictionary = {}
var _pressed: Dictionary = {}
var _switch_left := 0.0
var _fire_queued := 0.0
var _move_from := Vector3.ZERO
var _move_to := Vector3.ZERO
var _move_t := 0.0
var _move_dir := 0.0


func setup(slot_positions: Array[Vector3], cover_blocks: Array[CoverBlock], start_slot: int) -> void:
	slots = slot_positions
	covers = cover_blocks
	slot_index = start_slot
	position = slots[slot_index]

	health = Health.new()
	health.name = "Health"
	add_child(health)
	health.died.connect(_on_died)

	model = SoldierModel.new()
	model.name = "Model"
	add_child(model)
	model.setup(Build.GREEN, 1.0, Cast.commanders()[0])

	for data in WeaponLibrary.starter_set():
		weapons.append(WeaponState.new(data))
	model.set_weapon(current_weapon().data.model_name)


func current_weapon() -> WeaponState:
	return weapons[weapon_index]


func current_cover() -> CoverBlock:
	if slot_index < 0 or slot_index >= covers.size():
		return null
	return covers[slot_index]


func has_cover() -> bool:
	var cover := current_cover()
	return cover != null and cover.is_intact()


func is_exposed() -> bool:
	return state == State.MOVING or stance > 0.5 or not has_cover()


func is_zoomed() -> bool:
	return rig != null and rig.zoom_amount > 0.6


func accuracy() -> float:
	if shots_fired == 0:
		return 0.0
	return float(shots_hit) / float(shots_fired)


## Current cone half-angle in degrees, including bloom, zoom and stance.
func current_spread() -> float:
	var w := current_weapon()
	var spread := w.spread()
	if rig != null:
		spread *= lerpf(1.0, w.data.zoom_spread_scale, rig.zoom_amount)
	return spread


func select_weapon(index: int) -> void:
	if state == State.DOWN or index == weapon_index or index < 0 or index >= weapons.size():
		return
	current_weapon().cancel_reload()
	weapon_index = index
	_switch_left = SWITCH_TIME
	_fire_queued = 0.0
	model.set_weapon(current_weapon().data.model_name)
	weapon_changed.emit(current_weapon())


func cycle_weapon(step: int) -> void:
	select_weapon(posmod(weapon_index + step, weapons.size()))


func start_reload() -> void:
	if state == State.DOWN:
		return
	if current_weapon().start_reload():
		reload_started.emit(current_weapon())


func request_move(direction: int) -> bool:
	if state != State.READY:
		return false
	var target := slot_index + direction
	if target < 0 or target >= slots.size():
		return false
	state = State.MOVING
	_move_from = position
	_move_to = slots[target]
	_move_t = 0.0
	_move_dir = float(direction)
	slot_index = target
	return true


# Combatant interface, shared with Troop and AiCommander.
func is_alive() -> bool:
	return state != State.DOWN


func is_commander() -> bool:
	return true


func aim_point() -> Vector3:
	return model.chest_position()


func receive_fire(damage: float, hit_chance: float, flanking: bool = false) -> Vector3:
	return resolve_incoming(damage, hit_chance, flanking)


## Resolves one incoming round. Returns where the tracer should end.
## Flanking fire, from troops that have pushed past the centre line, gets
## round the sandbags half of the time.
func resolve_incoming(damage: float, hit_chance: float, flanking: bool = false) -> Vector3:
	var chest := model.chest_position()
	if state == State.DOWN:
		return chest
	var cover := current_cover()
	if not is_exposed() and cover != null and not (flanking and randf() < Troop.FLANK_SHARE):
		var point := cover.global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.3, 0.95), -CoverBlock.DEPTH * 0.5)
		cover.take_hit(damage * COVER_DAMAGE_SCALE, "cover", point)
		return point
	var chance := hit_chance
	if state == State.MOVING:
		chance *= 0.6
	elif stance <= 0.5:
		chance *= 0.75
	if randf() < chance:
		health.apply_damage(damage)
		model.flash_hit()
		hurt.emit(damage)
		return chest
	return chest + Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.6), 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"weapon_next"):
		cycle_weapon(1)
	elif event.is_action_pressed(&"weapon_prev"):
		cycle_weapon(-1)
	elif event.is_action_pressed(&"weapon_1"):
		select_weapon(0)
	elif event.is_action_pressed(&"weapon_2"):
		select_weapon(1)
	elif event.is_action_pressed(&"weapon_3"):
		select_weapon(2)


func _physics_process(delta: float) -> void:
	_read_input()
	if frozen and state != State.DOWN:
		stance = move_toward(stance, 0.0, delta / DUCK_TIME)
		if rig != null:
			rig.set_zoom(false, CameraRig.BASE_FOV)
		_pose()
		return
	if state == State.DOWN:
		stance = move_toward(stance, 0.0, delta / DUCK_TIME)
		model.down = move_toward(model.down, 1.0, delta / 0.35)
		_pose()
		return

	var w := current_weapon()
	if w.tick(delta):
		reload_finished.emit(w)
	_switch_left = maxf(0.0, _switch_left - delta)
	_fire_queued = maxf(0.0, _fire_queued - delta)
	if _pressed[&"fire"]:
		_fire_queued = FIRE_BUFFER
	var fire: bool = _held[&"fire"]
	var zoom: bool = _held[&"zoom"]

	if state == State.MOVING:
		_move_t += delta / MOVE_TIME
		var eased := smoothstep(0.0, 1.0, clampf(_move_t, 0.0, 1.0))
		position = _move_from.lerp(_move_to, eased)
		stance = move_toward(stance, 0.5, delta / 0.1)
		model.moving = true
		model.run_yaw = -_move_dir * PI * 0.5
		if _move_t >= 1.0:
			position = _move_to
			state = State.READY
			model.moving = false
			slot_changed.emit(slot_index)
	else:
		var wants_fire := fire or _fire_queued > 0.0
		var want_up := zoom or (wants_fire and not w.is_reloading())
		stance = move_toward(stance, 1.0 if want_up else 0.0, delta / (RISE_TIME if want_up else DUCK_TIME))
		if _pressed[&"cover_left"]:
			request_move(-1)
		elif _pressed[&"cover_right"]:
			request_move(1)
		if _pressed[&"reload"]:
			start_reload()
		if stance >= 0.95 and _switch_left <= 0.0 and state == State.READY:
			var trigger: bool = fire if w.data.automatic else _fire_queued > 0.0
			if trigger:
				if w.can_fire():
					_shoot(w)
					_fire_queued = 0.0
				elif w.ammo <= 0 and not w.is_reloading():
					_fire_queued = 0.0
					dry_fire.emit()
					start_reload()

	if rig != null:
		rig.set_zoom(zoom and state == State.READY and stance > 0.5, w.data.zoom_fov)
	_pose()


func _pose() -> void:
	model.stance = stance
	if rig != null:
		model.aim_yaw = rig.yaw
		model.aim_pitch = rig.pitch


func _read_input() -> void:
	for action in ACTIONS:
		var was: bool = _held.get(action, false)
		var now: bool
		if input_override.has(action):
			now = bool(input_override[action])
		else:
			now = Input.is_action_pressed(action)
		_held[action] = now
		_pressed[action] = now and not was


func _shoot(w: WeaponState) -> void:
	var spread := current_spread()
	w.fire()
	shots_fired += 1
	var space := get_world_3d().direct_space_state
	var mask := Layers.WORLD | Layers.ENEMY_COVER | Layers.TARGET
	var cam_origin: Vector3 = rig.camera.global_position if rig != null else model.muzzle_position()
	var cam_dir: Vector3 = -rig.camera.global_basis.z if rig != null else -global_basis.z
	var aim_point := cam_origin + cam_dir * 300.0
	var aim_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam_origin, aim_point, mask))
	if not aim_hit.is_empty():
		aim_point = aim_hit["position"]

	var from := model.muzzle_position()
	var direction := _spread_direction((aim_point - from).normalized(), deg_to_rad(spread))
	var to := from + direction * w.data.range_max
	var normal := Vector3.UP
	var result: Dictionary = {}
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))
	if not hit.is_empty():
		to = hit["position"]
		normal = hit["normal"]
		var collider: Object = hit["collider"]
		if collider is Hitbox:
			result = (collider as Hitbox).hit(w.data.damage_at(from.distance_to(to)), to, w.data.head_multiplier)
			if result.get("hit", false):
				shots_hit += 1
	model.kick()
	if rig != null:
		rig.kick(w.data.recoil)
	shot_fired.emit(w.data, from, to, result, normal)


func _spread_direction(direction: Vector3, angle: float) -> Vector3:
	if angle <= 0.0:
		return direction
	var side := direction.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(direction).normalized()
	var radius := tan(angle) * sqrt(randf())
	var theta := randf() * TAU
	return (direction + side * cos(theta) * radius + up * sin(theta) * radius).normalized()


func _on_died() -> void:
	state = State.DOWN
	current_weapon().cancel_reload()
	if rig != null:
		rig.set_zoom(false, CameraRig.BASE_FOV)
	went_down.emit()
