extends SceneTree
## Headless checks of the Commander Duel rules.
## Run with: godot --headless --path . -s tests/duel_test.gd

var _failures: Array[String] = []
var _checks := 0


func _initialize() -> void:
	await _test_deploy_and_fight()
	await _test_outcomes()
	await _test_full_match()
	Engine.time_scale = 1.0
	for failure in _failures:
		printerr("FAIL: ", failure)
	print("duel test: %d checks, %d failed" % [_checks, _failures.size()])
	Build.clear_cache()
	HealthBar3D.clear_cache()
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


## Waits for a span of match time, whatever the time scale.
func _match_seconds(duel: Duel, seconds: float) -> void:
	var until := duel.elapsed + seconds
	while duel.elapsed < until and duel.mode == GameSession.Mode.RUNNING:
		await process_frame


func _new_duel(difficulty_index: int) -> Duel:
	var scene: PackedScene = load("res://scenes/duel.tscn")
	var duel: Duel = scene.instantiate()
	duel.persist = false
	duel.auto_start = difficulty_index
	root.add_child(duel)
	await _frames(5)
	return duel


func _close(duel: Duel) -> void:
	duel.queue_free()
	await _frames(20)


func _test_deploy_and_fight() -> void:
	Engine.time_scale = 1.0
	var duel := await _new_duel(1)
	_check(duel.mode == GameSession.Mode.RUNNING, "auto-start begins the match")
	_check(duel.difficulty.id == "normal", "difficulty 1 is Normal")
	_check(is_equal_approx(duel.player.health.max_health, Duel.COMMANDER_HEALTH), "commander health is set for the duel")
	duel.enemy.active = false  # keep the enemy commander quiet for this part
	duel._think_left = 1000.0

	var start_energy: float = duel.energy[0]
	var infantry := duel.deploy(0, "infantry", 1)
	_check(infantry != null, "infantry deploys")
	_check(is_equal_approx(duel.energy[0], start_energy - 50.0), "deploying costs Command Energy")
	_check(duel.deploy(0, "defender", 1) == null, "cannot deploy without enough energy")
	duel.energy[0] = 300.0
	var defender := duel.deploy(0, "defender", 0)
	_check(defender != null and defender.data.has_shield, "defender deploys with a shield")
	_check(duel.lane_count(0, 1) == 1 and duel.lane_count(0, 0) == 1, "troops are counted per lane")

	Engine.time_scale = 4.0
	await _match_seconds(duel, 4.0)
	_check(infantry.state == Troop.State.HOLD, "infantry reaches its first cover and holds")
	_check(not infantry.has_advanced(), "infantry starts at the first cover")
	var enemy_before: float = duel.enemy.health.health + duel.field.blue_covers[duel.enemy.slot_index].hp
	await _match_seconds(duel, 14.0)
	_check(infantry.has_advanced(), "infantry pushes on when its lane is clear")
	_check(not defender.has_advanced(), "defenders hold the first cover")
	var enemy_after: float = duel.enemy.health.health + duel.field.blue_covers[duel.enemy.slot_index].hp
	_check(enemy_after < enemy_before, "troops in range wear down the enemy commander or his cover")

	# Blue troops stop a push: infantry must not advance into a held lane.
	duel.energy[1] = 300.0
	var blue := duel.deploy(1, "infantry", 2)
	_check(blue != null and blue.team == 1, "the computer side can deploy")
	duel.energy[0] = 300.0
	var second := duel.deploy(0, "infantry", 2)
	await _match_seconds(duel, 5.0)
	_check(duel.lane_has_enemy_troops(0, 2) == blue.is_alive(), "lane occupancy tracks living troops")
	if blue.is_alive():
		_check(not second.has_advanced(), "infantry does not push into a defended lane")

	# The player's rifle knocks out a Blue troop through the normal hit path.
	var result := blue.take_hit(1000.0, "head", blue.aim_point())
	_check(result.get("killed", false) and result.get("troop", false), "a lethal hit knocks out a troop")
	await _frames(10)
	_check(duel.lost[1] == 1, "losses are counted")

	# Limits.
	duel.energy[0] = 10000.0
	for i in 10:
		duel.deploy(0, "infantry", i % 3)
	_check(duel.alive_troops(0).size() <= Duel.MAX_TROOPS, "the troop limit holds (%d alive)" % duel.alive_troops(0).size())
	await _close(duel)


func _test_outcomes() -> void:
	Engine.time_scale = 1.0
	var duel := await _new_duel(0)
	duel.enemy.take_hit(100000.0, "body", Vector3.ZERO)
	await _frames(5)
	_check(duel.result == "victory" and duel.mode == GameSession.Mode.OVER, "knocking out the enemy commander wins")
	await _close(duel)

	duel = await _new_duel(0)
	duel.player.health.apply_damage(100000.0)
	await _frames(5)
	_check(duel.result == "defeat", "losing your commander loses the match")
	await _close(duel)

	duel = await _new_duel(0)
	duel.enemy.active = false
	duel._think_left = 1000.0
	duel.enemy.health.apply_damage(60.0)
	duel.time_left = 0.05
	await _frames(10)
	_check(duel.result == "victory", "more health when time runs out wins (got '%s')" % duel.result)
	await _close(duel)

	duel = await _new_duel(0)
	duel.enemy.active = false
	duel._think_left = 1000.0
	duel.time_left = 0.05
	await _frames(10)
	_check(duel.result == "draw", "equal health when time runs out is a draw (got '%s')" % duel.result)
	await _close(duel)


func _test_full_match() -> void:
	# An idle player against Normal: the match must end by itself, and the
	# computer must both deploy troops and hurt a commander who does nothing.
	Engine.time_scale = 8.0
	var duel := await _new_duel(1)
	var guard := 0
	while duel.mode != GameSession.Mode.OVER and guard < 60 * 40:
		await physics_frame
		guard += 1
	_check(duel.mode == GameSession.Mode.OVER, "a match ends within its time limit")
	_check(duel.deployed[1] >= 3, "the computer deploys troops (%d)" % duel.deployed[1])
	_check(duel.result == "defeat", "an idle player loses to Normal (got '%s')" % duel.result)
	print("idle match: result %s after %d s, player health %d, enemy health %d, enemy troops %d" % [
		duel.result, int(duel.elapsed), int(duel.player.health.health), int(duel.enemy.health.health), duel.deployed[1]])
	await _close(duel)
