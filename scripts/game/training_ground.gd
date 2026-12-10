class_name TrainingGround
extends GameSession
## Phase 1 combat slice: practice dummies, a far gong, supply crates and two
## scripted practice guns. There are no AI opponents and no networking here.

const BEST_PATH := "user://training.cfg"
const RAMP_SECONDS := 240.0
const TURRET_DAMAGE := 9.0
const TURRET_HIT_CHANCE := 0.5

var score := 0
var best_score := 0
var new_best := false
var kills := 0
var headshots := 0
## Tests switch this off to place targets by hand.
var auto_spawn := true

var popups: Array[PracticeTarget] = []
var movers: Array[PracticeTarget] = []
var turrets: Array[PracticeTurret] = []
var gong: Gong

var _spawn_left := 1.2
var _supply_left := 32.0
var _supply: SupplyCrate
var _mover_speeds: Array[float] = []


func _setup() -> void:
	_build_targets()
	_build_turrets()
	_load_best()
	show_message("Training ground. Knock down the blue dummies.", 5.0)


func _add_target(kind: PracticeTarget.Kind, at: Vector3, hit_points: float, points: int) -> PracticeTarget:
	var target := PracticeTarget.new()
	target.max_hp = hit_points
	target.points_value = points
	field.place(target, at)
	target.setup(kind)
	return target


func _build_targets() -> void:
	# One pop-up dummy behind each enemy sandbag wall.
	for cover in field.blue_covers:
		var at := cover.position + Vector3(randf_range(-0.5, 0.5), 0.0, -0.85)
		popups.append(_add_target(PracticeTarget.Kind.POPUP, at, 60.0, 100))
	# Two more behind low walls at the back of the field.
	for x: float in [-5.5, 5.5]:
		field.place(Build.solid_box(Vector3(2.2, 1.15, 0.4), Color("8f8a7c")), Vector3(x, 0.575, -18.5))
		popups.append(_add_target(PracticeTarget.Kind.POPUP, Vector3(x, 0.0, -19.3), 60.0, 150))
	# Movers on two rails.
	var rails: Array[Dictionary] = [
		{"z": -2.5, "speed": 2.6, "hp": 70.0, "points": 150},
		{"z": -14.0, "speed": 3.8, "hp": 70.0, "points": 200},
	]
	for rail in rails:
		var z: float = rail["z"]
		field.place(Build.box(Vector3(23.5, 0.06, 0.14), Build.METAL), Vector3(0.0, 0.03, z))
		var mover := _add_target(PracticeTarget.Kind.MOVER, Vector3(randf_range(-8.0, 8.0), 0.0, z), rail["hp"], rail["points"])
		mover.speed = rail["speed"]
		movers.append(mover)
		_mover_speeds.append(mover.speed)
	# A gong on a far tower for the sniper rifle.
	field.place(Build.solid_box(Vector3(0.35, 5.6, 0.35), Build.METAL), Vector3(0.0, 2.8, -34.4))
	field.place(Build.box(Vector3(1.4, 0.12, 0.12), Build.METAL), Vector3(0.0, 6.2, -34.2))
	gong = Gong.new()
	field.place(gong, Vector3(0.0, 5.55, -34.0))
	gong.setup()


func _build_turrets() -> void:
	for x: float in [-6.0, 6.0]:
		var turret := PracticeTurret.new()
		field.place(turret, Vector3(x, 0.0, -Battlefield.BASE_Z - 3.5))
		turret.setup()
		turret.aim_target = player
		turret.shot.connect(_on_turret_shot)
		turret.warning.connect(func(_t: PracticeTurret) -> void: sfx.play("warn", -10.0, 0.0))
		turret.destroyed.connect(_on_turret_destroyed)
		turrets.append(turret)


func difficulty() -> float:
	return clampf(elapsed / RAMP_SECONDS, 0.0, 1.0)


func add_score(points: int) -> void:
	score += points


func hud_score() -> Dictionary:
	var seconds := int(elapsed)
	return {
		"label": "SCORE",
		"value": "%d" % score,
		"lines": [
			"Time %d:%02d    Accuracy %d%%" % [seconds / 60, seconds % 60, int(round(player.accuracy() * 100.0))],
			"Best %d    Knockdowns %d" % [best_score, kills],
		],
	}


func hud_over() -> Dictionary:
	var seconds := int(elapsed)
	return {
		"title": "YOU ARE DOWN",
		"colour": Hud.HEALTH,
		"lines": [
			"Score %d%s" % [score, "  -  new best!" if new_best else ""],
			"Time %d:%02d     Knockdowns %d     Headshots %d     Accuracy %d%%" % [seconds / 60, seconds % 60, kills, headshots, int(round(player.accuracy() * 100.0))],
		],
		"keys": "Enter  try again        Q  title screen",
		"pad_keys": "A  try again        B  title screen",
	}


func _tick(delta: float) -> void:
	var level := difficulty()
	for turret in turrets:
		turret.interval = lerpf(6.0, 3.2, level)
	for i in movers.size():
		movers[i].speed = _mover_speeds[i] * lerpf(1.0, 1.6, level)
	if not auto_spawn:
		return
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		var idle: Array[PracticeTarget] = []
		for target in popups:
			if target.is_idle():
				idle.append(target)
		if not idle.is_empty():
			var chosen: PracticeTarget = idle.pick_random()
			chosen.activate(lerpf(4.2, 2.4, level))
		_spawn_left = lerpf(2.0, 0.85, level) * randf_range(0.8, 1.25)
	_supply_left -= delta
	if _supply_left <= 0.0:
		_supply_left = 30.0
		if not is_instance_valid(_supply) and _needs_supplies():
			_drop_supply()


func _needs_supplies() -> bool:
	var h := player.health
	if h.health < h.max_health or h.armour < h.max_armour:
		return true
	for cover in field.green_covers:
		if cover.fraction() < 0.6:
			return true
	return false


func _drop_supply() -> void:
	_supply = SupplyCrate.new()
	field.place(_supply, Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(2.0, 4.0)))
	_supply.setup()
	_supply.collected.connect(_on_supply_collected)
	show_message("Supply crate dropped. Shoot it open.", 3.0)


func _on_supply_collected(_crate: SupplyCrate) -> void:
	player.health.heal(40.0)
	player.health.add_armour(30.0)
	var worst: CoverBlock = null
	for cover in field.green_covers:
		if worst == null or cover.fraction() < worst.fraction():
			worst = cover
	if worst != null and worst.fraction() < 1.0:
		worst.repair()
	sfx.play("supply", -3.0, 0.0)
	show_message("Supplies: health and armour restored, cover repaired.", 3.5)


func _on_hit_scored(result: Dictionary, at: Vector3) -> void:
	var killed: bool = result.get("killed", false)
	var head: bool = result.get("head", false)
	var points: int = result.get("points", 0)
	if killed and not result.get("supply", false):
		kills += 1
		if head:
			headshots += 1
	if points > 0:
		add_score(points)
		var label := "+%d" % points
		if head and killed:
			label = "HEADSHOT +%d" % points
		effects.popup_text(at, label, Hud.GOLD if head else Color.WHITE)


func _on_turret_shot(_turret: PracticeTurret, from: Vector3) -> void:
	if mode != Mode.RUNNING:
		return
	var end := player.resolve_incoming(TURRET_DAMAGE, TURRET_HIT_CHANCE)
	effects.tracer(from, end, Effects.TRACER_ENEMY)
	effects.muzzle_flash(from)
	sfx.play("turret", -9.0)


func _on_turret_destroyed(turret: PracticeTurret, _points: int) -> void:
	effects.impact(turret.muzzle_position(), Vector3.UP, Build.METAL, 18)
	show_message("Practice gun knocked out. It will be back.", 2.5)


func _on_player_down() -> void:
	for turret in turrets:
		turret.enabled = false
	new_best = score > best_score
	if new_best:
		best_score = score
		_save_best()
	finish()


func _load_best() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	if config.load(BEST_PATH) == OK:
		best_score = int(config.get_value("training", "best_score", 0))


func _save_best() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("training", "best_score", best_score)
	config.save(BEST_PATH)
