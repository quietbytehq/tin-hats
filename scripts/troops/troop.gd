class_name Troop
extends Node3D
## A computer-controlled soldier deployed by a commander. It runs up its
## lane, takes cover, and pops up to fire short bursts. Infantry push on
## once their lane is clear; Defenders hold the first cover.

signal died(troop: Troop)

enum State { ADVANCE, HOLD, DOWN }
enum Fire { DUCKED, AIMING, BURST }

## Share of flanking rounds that get round a commander's sandbags.
const FLANK_SHARE := 0.5

var data: TroopData
var team := 0
var lane := 0
var battle: Node
var health: Health
var model: SoldierModel
var state: State = State.ADVANCE
var stance := 0.85
## Each waypoint: {"pos": Vector3, "cover": CoverBlock or null}.
var waypoints: Array[Dictionary] = []
var waypoint_index := 0

var _fire: Fire = Fire.DUCKED
var _cycle_left := 0.6
var _aim_left := 0.0
var _shots_left := 0
var _shot_left := 0.0
var _target: Node3D
var _hold_time := 0.0
var _run_time := 0.0
var _bar: HealthBar3D
var _hitboxes: Array[Hitbox] = []
var _remove_left := 2.5


func setup(troop_data: TroopData, troop_team: int, troop_lane: int, owner_battle: Node, path: Array[Dictionary]) -> void:
	data = troop_data
	team = troop_team
	lane = troop_lane
	battle = owner_battle
	waypoints = path
	rotation.y = 0.0 if team == 0 else PI

	health = Health.new()
	health.max_health = data.max_health
	health.max_armour = data.max_armour
	health.protection = data.protection
	add_child(health)
	health.died.connect(_on_died)

	var colour := Build.GREEN if team == 0 else Build.BLUE
	model = SoldierModel.new()
	add_child(model)
	model.setup(colour)
	model.scale = Vector3.ONE * data.body_scale
	model.set_barrel(0.38)
	if data.has_shield:
		var shield := Node3D.new()
		shield.add_child(Build.box(Vector3(0.72, 1.0, 0.06), colour.darkened(0.35)))
		var stripe := Build.box(Vector3(0.72, 0.14, 0.07), Color.WHITE)
		stripe.position.y = 0.2
		shield.add_child(stripe)
		model.add_to_torso(shield, Vector3(-0.08, 0.2, -0.46))

	# Only Blue troops need physical hitboxes: they are the ones the player
	# shoots. Fire between computer-controlled soldiers is resolved by rule.
	if team == 1:
		var chest := BoxShape3D.new()
		chest.size = Vector3(0.52, 0.72, 0.36)
		_add_hitbox(chest, "body", Vector3(0.0, 0.33, 0.0), true)
		var head := SphereShape3D.new()
		head.radius = 0.2
		_add_hitbox(head, "head", Vector3(0.0, 0.83, 0.0), true)
		var legs := BoxShape3D.new()
		legs.size = Vector3(0.42, 0.86, 0.3)
		_add_hitbox(legs, "body", Vector3(0.0, 0.43, 0.0), false)

	_bar = HealthBar3D.new()
	add_child(_bar)
	_bar.setup(colour.lightened(0.15))
	_bar.position.y = 2.15


func _add_hitbox(shape: Shape3D, zone: String, at: Vector3, on_torso: bool) -> void:
	var box := Hitbox.make(self, shape, Layers.TARGET, zone)
	if on_torso:
		model.add_to_torso(box, at)
	else:
		model.add_to_body(box, at)
	_hitboxes.append(box)


# --- Combatant interface --------------------------------------------------

func is_alive() -> bool:
	return state != State.DOWN


func is_commander() -> bool:
	return false


func aim_point() -> Vector3:
	return model.chest_position()


func muzzle_position() -> Vector3:
	return model.muzzle_position()


func current_cover() -> CoverBlock:
	if state != State.HOLD or waypoint_index >= waypoints.size():
		return null
	var cover: CoverBlock = waypoints[waypoint_index].get("cover")
	return cover


func has_cover() -> bool:
	var cover := current_cover()
	return cover != null and cover.is_intact()


func is_exposed() -> bool:
	return state == State.ADVANCE or stance > 0.5 or not has_cover()


func has_advanced() -> bool:
	return waypoint_index >= 1


## Resolves one round fired by a computer-controlled soldier.
func receive_fire(damage: float, hit_chance: float, _flanking: bool = false) -> Vector3:
	var chest := aim_point()
	if state == State.DOWN:
		return chest
	var miss := chest + Vector3(randf_range(-0.6, 0.6), randf_range(0.1, 0.7), 0.0)
	if not is_exposed():
		var cover := current_cover()
		if randf() < 0.75:
			var point := cover.global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.3, 0.95), 0.0)
			cover.take_hit(damage * 0.5, "cover", point)
			return point
		return miss
	var chance := hit_chance * (0.7 if state == State.ADVANCE else 1.0)
	if randf() >= chance:
		return miss
	_apply(damage * (0.5 if data.has_shield else 1.0))
	return chest


## A physical hit from the player's weapon.
func take_hit(damage: float, zone: String, _point: Vector3) -> Dictionary:
	if state == State.DOWN:
		return {}
	var head := zone == "head"
	var shielded := data.has_shield and not head
	_apply(damage * (0.45 if shielded else 1.0))
	return {"hit": true, "killed": state == State.DOWN, "head": head, "points": 0, "troop": true, "shielded": shielded}


func _apply(damage: float) -> void:
	health.apply_damage(damage)
	model.flash_hit()
	_bar.set_fraction(health.health / health.max_health)


func _on_died() -> void:
	state = State.DOWN
	for box in _hitboxes:
		box.set_enabled(false)
	_bar.visible = false
	died.emit(self)


# --- Behaviour ------------------------------------------------------------

func _process(delta: float) -> void:
	match state:
		State.DOWN:
			model.down = move_toward(model.down, 1.0, delta / 0.3)
			stance = move_toward(stance, 0.0, delta / 0.2)
			_remove_left -= delta
			if _remove_left <= 0.0:
				queue_free()
		State.ADVANCE:
			_advance(delta)
		State.HOLD:
			_hold(delta)
	model.stance = stance


func _advance(delta: float) -> void:
	var goal: Vector3 = waypoints[waypoint_index]["pos"]
	position = position.move_toward(goal, data.speed * delta)
	_run_time += delta
	model.position.y = absf(sin(_run_time * 11.0)) * 0.05
	stance = move_toward(stance, 0.85, delta / 0.15)
	if position.distance_to(goal) < 0.05:
		model.position.y = 0.0
		state = State.HOLD
		_fire = Fire.DUCKED
		_cycle_left = randf_range(0.3, 0.9)
		_hold_time = 0.0


func _hold(delta: float) -> void:
	_hold_time += delta
	var low := 0.0 if has_cover() else 0.65
	match _fire:
		Fire.DUCKED:
			stance = move_toward(stance, low, delta / 0.2)
			_cycle_left -= delta
			if _should_push():
				waypoint_index += 1
				state = State.ADVANCE
				return
			if _cycle_left <= 0.0:
				_target = battle.call("pick_target", self)
				if _target == null:
					_cycle_left = 0.6
				else:
					_fire = Fire.AIMING
					_aim_left = data.aim_time
		Fire.AIMING:
			stance = move_toward(stance, 1.0, delta / 0.18)
			_aim_left -= delta
			if _aim_left <= 0.0 and stance >= 0.95:
				_fire = Fire.BURST
				_shots_left = data.burst
				_shot_left = 0.0
		Fire.BURST:
			_shot_left -= delta
			if _shot_left <= 0.0:
				if is_instance_valid(_target) and _target.call("is_alive"):
					battle.call("troop_fire", self, _target)
					model.kick()
				_shots_left -= 1
				_shot_left = data.burst_spacing
				if _shots_left <= 0:
					_fire = Fire.DUCKED
					_cycle_left = data.cycle_time * randf_range(0.8, 1.2)
	_face_target()


func _should_push() -> bool:
	if not data.advances or waypoint_index >= waypoints.size() - 1:
		return false
	if _hold_time < data.first_hold:
		return false
	return not battle.call("lane_has_enemy_troops", team, lane)


func _face_target() -> void:
	if _fire == Fire.DUCKED or not is_instance_valid(_target):
		model.aim_yaw = lerp_angle(model.aim_yaw, 0.0, 0.1)
		return
	var local: Vector3 = to_local(_target.call("aim_point"))
	model.aim_yaw = lerp_angle(model.aim_yaw, atan2(-local.x, -local.z), 0.25)
