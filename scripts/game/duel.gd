class_name Duel
extends GameSession
## Commander Duel against the computer. Each commander fights from cover and
## spends Command Energy to deploy computer-controlled troops into three
## lanes. Knock out the enemy commander, or have more health when time runs
## out, to win.

const MATCH_SECONDS := 180.0
const ENERGY_MAX := 300.0
const ENERGY_START := 100.0
const ENERGY_REGEN := 9.0
const MAX_TROOPS := 6
const MAX_PER_LANE := 3
const COMMANDER_HEALTH := 900.0
const COMMANDER_ARMOUR := 200.0
const DEPLOY_KEYS: Array[String] = ["F", "G"]
const DEPLOY_PAD: Array[String] = ["D-pad up", "D-pad down"]

## Remembered so "play again" keeps the same opponent.
static var last_difficulty := -1
## Which of Cast.commanders() the player leads with.
static var commander_index := 0
static var rematch := false

var difficulty: Difficulty
var enemy: AiCommander
## troops[0] are Green, troops[1] are Blue.
var troops: Array[Array] = [[], []]
var energy: Array[float] = [ENERGY_START, ENERGY_START]
var time_left := MATCH_SECONDS
## "", "victory", "defeat" or "draw".
var result := ""
var selected_lane := 1
var countdown := 0.0
var troop_types: Array[TroopData] = []
var deployed: Array[int] = [0, 0]
var lost: Array[int] = [0, 0]
## Tests set this to skip the difficulty menu (0, 1 or 2).
var auto_start := -1

var _think_left := 3.0
var _countdown_from := 0.0
var _bark_wait := 0.0
var _facing_left := 0.0
var _lane_marker: MeshInstance3D


func _field_options() -> Dictionary:
	return {"field_cover": true, "commander_cover_hp": 380.0}


func _setup() -> void:
	mode = Mode.SETUP
	troop_types = TroopLibrary.all()
	player.health.max_health = COMMANDER_HEALTH
	player.health.max_armour = COMMANDER_ARMOUR
	player.health.reset()
	player.frozen = true

	enemy = AiCommander.new()
	enemy.name = "EnemyCommander"
	field.add_child(enemy)
	enemy.battle = self
	enemy.setup(field.blue_slots, field.blue_covers, 2, COMMANDER_HEALTH, COMMANDER_ARMOUR)
	enemy.went_down.connect(_on_enemy_down)

	_lane_marker = Build.box(Vector3(1.9, 0.03, 0.45), Color(0.75, 1.0, 0.35, 0.6))
	_lane_marker.material_override = Build.material(Color(0.75, 1.0, 0.35, 0.6), 0.4, true)
	_lane_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.place(_lane_marker, Vector3(Battlefield.LANE_X[selected_lane], 0.03, Battlefield.FIELD_COVER_Z + 1.75))

	_dress_player()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if auto_start >= 0:
		begin(auto_start, 0.0)
	elif rematch and last_difficulty >= 0:
		begin(last_difficulty, 3.0)
	rematch = false


func _dress_player() -> void:
	var options := Cast.commanders()
	commander_index = posmod(commander_index, options.size())
	player.model.apply_look(options[commander_index])
	# While choosing, the commander turns to face the camera.
	player.model.emote("Salute", 1.4, true)
	_facing_left = 9999.0


## Chooses the opponent and starts the countdown.
func begin(difficulty_index: int, countdown_seconds: float = 3.0) -> void:
	difficulty = Difficulty.by_index(difficulty_index)
	last_difficulty = difficulty_index
	enemy.settings = difficulty
	enemy.model.apply_look(Cast.enemy_commander(difficulty.id))
	_facing_left = 0.0
	player.model.emote("Salute", 0.0)
	if countdown_seconds > 0.0:
		enemy.model.emote("Laugh", countdown_seconds)
		enemy.model.say_line("start", countdown_seconds)
	countdown = countdown_seconds
	_countdown_from = countdown_seconds
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if countdown <= 0.0:
		_start_match()


func _start_match() -> void:
	countdown = 0.0
	mode = Mode.RUNNING
	player.frozen = false
	enemy.active = true
	_think_left = difficulty.think_interval + 1.0
	show_message("Knock out %s." % enemy.model.look.display_name, 3.0)
	player.model.say_line("start", 2.6)
	if not player.hurt.is_connected(_on_player_hurt):
		player.hurt.connect(_on_player_hurt)


func _process(delta: float) -> void:
	super._process(delta)
	if get_tree().paused:
		return
	_bark_wait -= delta
	if _facing_left > 0.0 and mode == Mode.SETUP:
		# Keep the commander turned toward the camera, standing easy.
		player.model.emote("Salute", 0.5, true)
	if mode == Mode.SETUP and difficulty != null and countdown > 0.0:
		if int(ceil(countdown)) != int(ceil(countdown - delta)) or countdown == _countdown_from:
			sfx.play("countdown", -6.0, 0.0)
		countdown -= delta
		if countdown <= 0.0:
			_start_match()


func _setup_input(event: InputEvent) -> bool:
	if difficulty != null:
		return false
	for step: int in [-1, 1]:
		if event.is_action_pressed(&"cover_left" if step < 0 else &"cover_right"):
			commander_index += step
			_dress_player()
			player.model.say_line("start", 2.4)
			sfx.play("switch", -6.0)
			return true
	for i in 3:
		if event.is_action_pressed(StringName("weapon_%d" % (i + 1))):
			begin(i)
			return true
	if event.is_action_pressed(&"confirm"):
		begin(1)
		return true
	return false


func _over_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"confirm"):
		rematch = true
		restart()
		return true
	if event.is_action_pressed(&"reload"):
		rematch = false
		restart()
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if mode != Mode.RUNNING:
		return
	for i in troop_types.size():
		if event.is_action_pressed(StringName("deploy_%d" % (i + 1))):
			_player_deploy(i)


func _player_deploy(type_index: int) -> void:
	var data := troop_types[type_index]
	var reason := deploy_block_reason(0, data, selected_lane)
	if reason != "":
		show_message(reason, 1.6)
		sfx.play("dry", -4.0)
		return
	deploy(0, data.id, selected_lane)


# --- Deployment -----------------------------------------------------------

func alive_troops(team: int) -> Array[Troop]:
	var alive: Array[Troop] = []
	for troop: Troop in troops[team]:
		if is_instance_valid(troop) and troop.is_alive():
			alive.append(troop)
	return alive


func lane_count(team: int, lane: int) -> int:
	var count := 0
	for troop in alive_troops(team):
		if troop.lane == lane:
			count += 1
	return count


func lane_has_enemy_troops(team: int, lane: int) -> bool:
	return lane_count(1 - team, lane) > 0


## Returns why a deployment is not allowed, or "" if it is.
func deploy_block_reason(team: int, data: TroopData, lane: int) -> String:
	if energy[team] < data.cost:
		return "Not enough Command Energy."
	if alive_troops(team).size() >= MAX_TROOPS:
		return "Troop limit reached."
	if lane_count(team, lane) >= MAX_PER_LANE:
		return "That lane is full."
	return ""


func deploy(team: int, troop_id: String, lane: int) -> Troop:
	var data := TroopLibrary.by_id(troop_id)
	if deploy_block_reason(team, data, lane) != "":
		return null
	energy[team] -= data.cost
	deployed[team] += 1
	var side := 1.0 if team == 0 else -1.0
	var offsets: Array[float] = [-0.65, 0.65, 0.0]
	var x: float = Battlefield.LANE_X[lane] + offsets[lane_count(team, lane) % 3]
	var own: Array[CoverBlock] = field.green_field_covers if team == 0 else field.blue_field_covers
	var theirs: Array[CoverBlock] = field.blue_field_covers if team == 0 else field.green_field_covers
	var path: Array[Dictionary] = [
		{"pos": Vector3(x, 0.0, side * (Battlefield.FIELD_COVER_Z + 0.85)), "cover": own[lane]},
	]
	if data.advances:
		path.append({"pos": Vector3(x, 0.0, -side * (Battlefield.FIELD_COVER_Z - 0.85)), "cover": theirs[lane]})
	var troop := Troop.new()
	field.add_child(troop)
	troop.position = Vector3(x, 0.0, side * Battlefield.SPAWN_Z)
	troop.setup(data, team, lane, self, path)
	troop.died.connect(_on_troop_died)
	troops[team].append(troop)
	if team == 0:
		sfx.play("deploy", -6.0, 0.03)
	_bark(troop.model, "deploy", 0.6 if team == 0 else 0.3)
	return troop


func _on_troop_died(troop: Troop) -> void:
	lost[troop.team] += 1
	if troop.team == 0:
		sfx.play("down", -10.0)
	troops[troop.team].erase(troop)
	effects.puff(troop.aim_point(), Color("d8cfb8"), 1.3, 0.6)
	effects.impact(troop.aim_point(), Vector3.UP, Build.GREEN if troop.team == 0 else Build.BLUE, 10)
	if result != "":
		return
	# Somebody on the other side enjoys it.
	var winners := alive_troops(1 - troop.team)
	if not winners.is_empty() and randf() < 0.6:
		var happy: Troop = winners[randi() % winners.size()]
		happy.model.emote("Cheer", 1.0)
		_bark(happy.model, "kill", 0.7)
	elif troop.team == 0 and enemy.is_alive() and randf() < 0.5:
		_bark(enemy.model, "taunt", 1.0)
	elif troop.team == 1:
		_bark(player.model, "kill", 0.4)


## Has a soldier say one of their lines, without everyone talking at once.
func _bark(model: SoldierModel, occasion: String, chance: float = 1.0) -> void:
	if _bark_wait > 0.0 or randf() > chance or model.is_speaking():
		return
	_bark_wait = 1.6
	model.say_line(occasion)


func _on_player_hurt(damage: float) -> void:
	if result != "":
		return
	if damage >= 15.0:
		_bark(enemy.model, "taunt", 0.12)
	_bark(player.model, "hurt", 0.06)


# --- Fire between computer-controlled soldiers ----------------------------

func commander_of(team: int) -> Node3D:
	return player if team == 0 else enemy


## Chooses what a troop shoots at: enemy troops first, then the commander.
func pick_target(shooter: Troop) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for other in alive_troops(1 - shooter.team):
		var distance := shooter.global_position.distance_to(other.global_position)
		if distance > shooter.data.attack_range:
			continue
		var score := distance - (4.0 if other.lane == shooter.lane else 0.0)
		if score < best_score:
			best_score = score
			best = other
	if best != null:
		return best
	var commander := commander_of(1 - shooter.team)
	if commander != null and commander.call("is_alive"):
		if shooter.global_position.distance_to(commander.global_position) <= shooter.data.attack_range:
			return commander
	return null


## Chooses what the Blue commander shoots at.
func pick_commander_target() -> Node3D:
	var best: Node3D = null
	var best_score := -INF
	for troop in alive_troops(0):
		var score := randf() * 0.6
		if troop.has_advanced():
			score += 2.0
		if troop.is_exposed():
			score += 1.0
		if score > best_score:
			best_score = score
			best = troop
	if player.is_alive():
		var score := 1.8 + randf() * 0.6 + (0.8 if player.is_exposed() else 0.0)
		if score > best_score:
			best = player
	return best


func _range_scale(distance: float, max_range: float) -> float:
	return lerpf(1.0, 0.55, clampf((distance - 6.0) / maxf(1.0, max_range - 6.0), 0.0, 1.0))


func troop_fire(shooter: Troop, target: Node3D) -> void:
	if mode != Mode.RUNNING:
		return
	var from := shooter.muzzle_position()
	var distance := from.distance_to(target.global_position)
	var chance := shooter.data.accuracy * _range_scale(distance, shooter.data.attack_range)
	if shooter.team == 1:
		chance *= difficulty.troop_accuracy_scale
	var damage := shooter.data.damage * (difficulty.damage_scale if shooter.team == 1 else 1.0)
	var flanking: bool = shooter.has_advanced() and target.call("is_commander")
	var end: Vector3 = target.call("receive_fire", damage, chance, flanking)
	_show_shot(from, end, shooter.team, -15.0)


func commander_fire(shooter: AiCommander, target: Node3D) -> void:
	if mode != Mode.RUNNING:
		return
	var from := shooter.model.muzzle_position()
	var end: Vector3 = target.call("receive_fire", AiCommander.DAMAGE * difficulty.damage_scale, difficulty.accuracy)
	_show_shot(from, end, shooter.team, -8.0)


func _show_shot(from: Vector3, to: Vector3, team: int, volume_db: float) -> void:
	effects.tracer(from, to, Effects.TRACER_PLAYER if team == 0 else Effects.TRACER_ENEMY)
	effects.muzzle_flash(from, 0.8)
	sfx.play("turret", volume_db, 0.12)


# --- Match flow -----------------------------------------------------------

func _tick(delta: float) -> void:
	time_left = maxf(0.0, time_left - delta)
	energy[0] = minf(ENERGY_MAX, energy[0] + ENERGY_REGEN * delta)
	energy[1] = minf(ENERGY_MAX, energy[1] + ENERGY_REGEN * difficulty.energy_scale * delta)
	_update_lane()
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = difficulty.think_interval * randf_range(0.8, 1.3)
		_enemy_think()
	if time_left <= 0.0:
		_finish_on_time()


func _update_lane() -> void:
	var origin := rig.camera.global_position
	var direction := -rig.camera.global_basis.z
	var x := origin.x + direction.x * 12.0
	if direction.y < -0.02:
		var t := -origin.y / direction.y
		x = origin.x + direction.x * minf(t, 40.0)
	var best := 0
	for i in Battlefield.LANE_X.size():
		if absf(Battlefield.LANE_X[i] - x) < absf(Battlefield.LANE_X[best] - x):
			best = i
	selected_lane = best
	_lane_marker.position.x = lerpf(_lane_marker.position.x, Battlefield.LANE_X[best], 0.35)


## Weight a flanking squad more heavily than a new arrival. Recruit keeps
## choosing uniformly. Lane caps and command energy are checked separately.
func _lane_pressure(lane: int) -> float:
	if not difficulty.counters_lanes:
		return 0.0
	var pressure := -float(lane_count(1,lane))
	for troop in alive_troops(0):
		if troop.lane==lane:
			pressure += 1.75 if troop.has_advanced() else 1.0
	return pressure

## The computer commander's deployment decision.
func _enemy_think() -> void:
	if alive_troops(1).size() >= MAX_TROOPS:
		return
	var lanes: Array[int] = []
	var best_threat := -INF
	for lane in Battlefield.LANE_X.size():
		if lane_count(1, lane) >= MAX_PER_LANE:
			continue
		var threat := _lane_pressure(lane)
		if threat > best_threat + 0.01:
			best_threat = threat
			lanes = [lane]
		elif absf(threat - best_threat) <= 0.01:
			lanes.append(lane)
	if lanes.is_empty():
		return
	var lane: int = lanes.pick_random()
	var has_defender := false
	for troop in alive_troops(1):
		if troop.lane == lane and troop.data.has_shield:
			has_defender = true
	var id := "infantry"
	if not has_defender and randf() < difficulty.defender_share:
		id = "defender"
	if best_threat>0 and id=="defender" and energy[1]<TroopLibrary.by_id(id).cost:
		id="infantry"
	if energy[1] >= TroopLibrary.by_id(id).cost:
		deploy(1, id, lane)


func _on_enemy_down() -> void:
	_end("victory")


func _on_player_down() -> void:
	_end("defeat")


func _finish_on_time() -> void:
	var mine := player.health.health / player.health.max_health
	var theirs := enemy.health.health / enemy.health.max_health
	if absf(mine - theirs) < 0.005:
		_end("draw")
	elif mine > theirs:
		_end("victory")
	else:
		_end("defeat")


func _end(outcome: String) -> void:
	if result != "":
		return
	result = outcome
	enemy.active = false
	player.frozen = true
	for team in 2:
		for troop in alive_troops(team):
			troop.set_process(false)
	if outcome == "victory":
		sfx.play("victory", -2.0, 0.0)
	elif outcome == "defeat":
		sfx.play("defeat", -2.0, 0.0)
	_celebrate(outcome)
	finish()


## Winners cheer, losers sulk, and both commanders have the last word.
func _celebrate(outcome: String) -> void:
	if outcome == "draw":
		return
	var green_won := outcome == "victory"
	for team in 2:
		var won := (team == 0) == green_won
		for troop in alive_troops(team):
			troop.model.emote("Cheer" if won else "Sad", 60.0, team == 0)
	if player.is_alive():
		player.model.emote("Cheer" if green_won else "Sad", 60.0, true)
		player.model.say_line("win" if green_won else "lose", 4.0)
	if enemy.is_alive():
		enemy.model.emote("Sad" if green_won else "Laugh", 60.0)
		enemy.model.say_line("lose" if green_won else "win", 4.0)


func _on_hit_scored(hit: Dictionary, at: Vector3) -> void:
	if hit.get("commander", false) and not hit.get("killed", false):
		_bark(enemy.model, "hurt", 0.5 if hit.get("head", false) else 0.05)
	if hit.get("troop", false) and hit.get("killed", false):
		effects.popup_text(at, "HEADSHOT" if hit.get("head", false) else "DOWN", Hud.GOLD if hit.get("head", false) else Color.WHITE)
	elif hit.get("commander", false) and hit.get("head", false):
		effects.popup_text(at, "HEADSHOT", Hud.GOLD)


# --- HUD ------------------------------------------------------------------

func hud_setup() -> Dictionary:
	if difficulty != null:
		return {
			"title": "GET READY",
			"colour": Color.WHITE,
			"lines": ["%s  (%s opponent)" % [enemy.model.look.display_name, difficulty.display_name], "%d" % int(ceil(countdown))],
			"keys": "",
			"pad_keys": "",
		}
	return {
		"title": "COMMANDER DUEL",
		"colour": Color.WHITE,
		"lines": [
			"Knock out the Blue commander, or have more health after %d minutes." % int(MATCH_SECONDS / 60.0),
			"Deploy troops with Command Energy to press the attack.",
			"",
			"Your commander:  %s" % player.model.look.display_name,
			player.model.look.blurb,
			"",
			"Choose your opponent",
		],
		"keys": "A / D  change commander        1  Recruit        2  Normal        3  Veteran        Q  title screen",
		"pad_keys": "LB / RB  change commander        A  Normal        B  title screen",
	}


func hud_over() -> Dictionary:
	var title := "DRAW"
	var colour := Color.WHITE
	if result == "victory":
		title = "VICTORY"
		colour = Hud.GOLD
	elif result == "defeat":
		title = "DEFEAT"
		colour = Hud.HEALTH
	var seconds := int(elapsed)
	var how := "Time ran out."
	if not enemy.is_alive():
		how = "%s is down." % enemy.model.look.display_name
	elif not player.is_alive():
		how = "Your commander is down."
	return {
		"title": title,
		"colour": colour,
		"lines": [
			"%s  %s opponent." % [how, difficulty.display_name],
			"Your health %d%%     Enemy health %d%%     Time %d:%02d" % [
				int(round(player.health.health / player.health.max_health * 100.0)),
				int(round(enemy.health.health / enemy.health.max_health * 100.0)),
				seconds / 60, seconds % 60,
			],
			"Troops deployed %d (lost %d)     Enemy troops %d (knocked out %d)     Accuracy %d%%" % [
				deployed[0], lost[0], deployed[1], lost[1], int(round(player.accuracy() * 100.0)),
			],
		],
		"keys": "Enter  play again        R  change opponent        Q  title screen",
		"pad_keys": "A  play again        X  change opponent        B  title screen",
	}


func hud_hint(gamepad: bool) -> Array[String]:
	var lines := super.hud_hint(gamepad)
	if gamepad:
		lines.insert(4, "D-pad up / down  deploy troops")
	else:
		lines.insert(4, "F / G  deploy infantry / defender")
	return lines
