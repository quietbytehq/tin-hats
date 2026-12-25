class_name AiCommander
extends Node3D
## The computer-controlled Blue commander. It waits ducked behind cover,
## stands to fire a burst at the most threatening target, and changes cover
## when its sandbags are nearly gone.

signal went_down
signal hurt(amount: float)

enum Phase { DUCKED, AIMING, BURST, MOVING, DOWN }

const DAMAGE := 22.0
const BURST_SPACING := 0.16
const MOVE_TIME := 0.45

var team := 1
var battle: Node
var settings: Difficulty
var health: Health
var model: SoldierModel
var slots: Array[Vector3] = []
var covers: Array[CoverBlock] = []
var slot_index := 0
var stance := 0.0
var phase: Phase = Phase.DUCKED
## The commander does nothing while inactive (before and after a match).
var active := false

var _wait := 2.0
var _aim_left := 0.0
var _shots_left := 0
var _shot_left := 0.0
var _target: Node3D
var _move_from := Vector3.ZERO
var _move_to := Vector3.ZERO
var _move_t := 0.0
var _exposure_damage := 0.0
var _foe_exposed := 0.0
var _since_duck := 0.0
var _hitboxes: Array[Hitbox] = []


func setup(slot_positions: Array[Vector3], cover_blocks: Array[CoverBlock], start_slot: int, max_health: float, max_armour: float) -> void:
	slots = slot_positions
	covers = cover_blocks
	slot_index = start_slot
	position = slots[slot_index]
	rotation.y = PI

	health = Health.new()
	health.max_health = max_health
	health.max_armour = max_armour
	add_child(health)
	health.died.connect(_on_died)

	model = SoldierModel.new()
	add_child(model)
	model.setup(Build.BLUE, 1.0, Cast.enemy_commander("normal"))
	_hitboxes = model.add_hitboxes(self, Layers.TARGET)


# --- Combatant interface --------------------------------------------------

func is_alive() -> bool:
	return phase != Phase.DOWN


func is_commander() -> bool:
	return true


func aim_point() -> Vector3:
	return model.chest_position()


func current_cover() -> CoverBlock:
	return covers[slot_index]


func has_cover() -> bool:
	return current_cover().is_intact()


func is_exposed() -> bool:
	return phase == Phase.MOVING or stance > 0.5 or not has_cover()


func receive_fire(damage: float, hit_chance: float, flanking: bool = false) -> Vector3:
	var chest := aim_point()
	if phase == Phase.DOWN:
		return chest
	if not is_exposed() and not (flanking and randf() < Troop.FLANK_SHARE):
		var cover := current_cover()
		var point := cover.global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.3, 0.95), 0.0)
		cover.take_hit(damage * 0.5, "cover", point)
		return point
	var chance := hit_chance * (0.6 if phase == Phase.MOVING else 1.0)
	if randf() < chance:
		_apply(damage)
		return chest
	return chest + Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.6), 0.0)


## A physical hit from the player's weapon.
func take_hit(damage: float, zone: String, _point: Vector3) -> Dictionary:
	if phase == Phase.DOWN:
		return {}
	_apply(damage)
	return {"hit": true, "killed": phase == Phase.DOWN, "head": zone == "head", "points": 0, "commander": true}


func _apply(damage: float) -> void:
	health.apply_damage(damage)
	model.flash_hit()
	_exposure_damage += damage
	hurt.emit(damage)


func _on_died() -> void:
	phase = Phase.DOWN
	for box in _hitboxes:
		box.set_enabled(false)
	went_down.emit()


# --- Behaviour ------------------------------------------------------------

func _process(delta: float) -> void:
	if phase == Phase.DOWN:
		model.down = move_toward(model.down, 1.0, delta / 0.35)
		stance = move_toward(stance, 0.0, delta / 0.2)
		model.stance = stance
		return
	if not active:
		stance = move_toward(stance, 0.0, delta / 0.2)
		model.stance = stance
		return
	# A target lost mid-burst costs a fresh aim interval. Never fire
	# immediately at a replacement or replenish a burst in progress.
	if phase==Phase.AIMING or phase==Phase.BURST:
		if not is_instance_valid(_target) or not _target.call("is_alive"):
			if phase==Phase.BURST:
				_duck(1.0)
			else:
				_target=battle.call("pick_commander_target")
				if _target==null:
					_duck(0.6)
				else:
					_aim_left=settings.aim_time
	match phase:
		Phase.DUCKED:
			stance = move_toward(stance, 0.0, delta / 0.2)
			_wait -= delta
			_since_duck += delta
			if stance <= 0.05 and _wants_to_move():
				_start_move()
			elif _sees_opening(delta):
				# The player has stood in the open too long: answer at once.
				_target = battle.call("commander_of", 0)
				phase = Phase.AIMING
				_aim_left = settings.aim_time * 0.5
				_exposure_damage = 0.0
			elif _wait <= 0.0:
				_target = battle.call("pick_commander_target")
				if _target == null:
					_wait = 0.8
				else:
					phase = Phase.AIMING
					_aim_left = settings.aim_time
					_exposure_damage = 0.0
		Phase.AIMING:
			stance = move_toward(stance, 1.0, delta / 0.16)
			_aim_left -= delta
			if _flinched():
				_duck(0.6)
			elif _aim_left <= 0.0 and stance >= 0.95:
				phase = Phase.BURST
				_shots_left = settings.burst
				_shot_left = 0.0
		Phase.BURST:
			_shot_left -= delta
			if _flinched():
				_duck(0.6)
			elif _shot_left <= 0.0:
				if is_instance_valid(_target) and _target.call("is_alive"):
					battle.call("commander_fire", self, _target)
					model.kick()
				_shots_left -= 1
				_shot_left = BURST_SPACING
				if _shots_left <= 0:
					_duck(1.0)
		Phase.MOVING:
			_move_t += delta / MOVE_TIME
			var eased := smoothstep(0.0, 1.0, clampf(_move_t, 0.0, 1.0))
			position = _move_from.lerp(_move_to, eased)
			stance = move_toward(stance, 0.5, delta / 0.1)
			model.moving = true
			model.run_yaw = PI * 0.5 if _move_to.x > _move_from.x else -PI * 0.5
			if _move_t >= 1.0:
				position = _move_to
				model.moving = false
				_duck(0.5)
	model.stance = stance
	_face_target()


func _sees_opening(delta: float) -> bool:
	var foe: Node3D = battle.call("commander_of", 0)
	if foe == null or not foe.call("is_alive") or not foe.call("is_exposed"):
		_foe_exposed = 0.0
		return false
	_foe_exposed += delta
	return _foe_exposed >= settings.reaction and _since_duck >= settings.duck_min * 0.5


func _duck(wait_scale: float) -> void:
	phase = Phase.DUCKED
	_since_duck = 0.0
	_foe_exposed = 0.0
	_wait = randf_range(settings.duck_min, settings.duck_max) * wait_scale


func _flinched() -> bool:
	return settings.flinch_damage > 0.0 and _exposure_damage >= settings.flinch_damage


func _best_neighbour() -> int:
	var best := -1
	var best_fraction := current_cover().fraction() + 0.25
	for step: int in [-1, 1]:
		var index := slot_index + step
		if index < 0 or index >= slots.size():
			continue
		if covers[index].fraction() > best_fraction:
			best = index
			best_fraction = covers[index].fraction()
	return best


func _wants_to_move() -> bool:
	if current_cover().fraction() < 0.3 and _best_neighbour() >= 0:
		return true
	return settings.relocates and _wait <= 0.0 and randf() < 0.25 and _random_neighbour() >= 0


func _random_neighbour() -> int:
	var options: Array[int] = []
	for step: int in [-1, 1]:
		var index := slot_index + step
		if index >= 0 and index < slots.size() and covers[index].fraction() > 0.4:
			options.append(index)
	if options.is_empty():
		return -1
	return options.pick_random()


func _start_move() -> void:
	var target := _best_neighbour()
	if target < 0:
		target = _random_neighbour()
	if target < 0:
		return
	phase = Phase.MOVING
	_move_from = position
	_move_to = slots[target]
	_move_t = 0.0
	slot_index = target


func _face_target() -> void:
	if phase == Phase.DUCKED or phase == Phase.MOVING or not is_instance_valid(_target):
		model.aim_yaw = lerp_angle(model.aim_yaw, 0.0, 0.1)
		return
	var local: Vector3 = to_local(_target.call("aim_point"))
	model.aim_yaw = lerp_angle(model.aim_yaw, atan2(-local.x, -local.z), 0.25)
