extends SceneTree
## Headless checks of the phase 1 combat rules.
## Run with: godot --headless --path . -s tests/sim_test.gd

var _failures: Array[String] = []
var _checks := 0


func _initialize() -> void:
	_test_health()
	_test_weapon()
	await _test_training_ground()
	for failure in _failures:
		printerr("FAIL: ", failure)
	print("sim test: %d checks, %d failed" % [_checks, _failures.size()])
	Build.clear_cache()
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _test_health() -> void:
	var h := Health.new()
	h.max_health = 100.0
	h.max_armour = 60.0
	h.protection = 0.35
	h.reset()
	h.apply_damage(20.0)
	_check(is_equal_approx(h.armour, 53.0), "armour should absorb 35% of a hit")
	_check(is_equal_approx(h.health, 87.0), "health should take the remaining 65%")
	h.armour = 2.0
	h.apply_damage(20.0)
	_check(is_equal_approx(h.armour, 0.0), "armour should not go below zero")
	_check(is_equal_approx(h.health, 69.0), "health takes what armour cannot absorb")
	h.heal(500.0)
	_check(is_equal_approx(h.health, 100.0), "healing is capped at maximum health")
	h.apply_damage(1000.0)
	_check(h.is_dead(), "lethal damage should kill")
	h.heal(50.0)
	_check(h.is_dead(), "the dead cannot be healed")
	h.free()


func _test_weapon() -> void:
	var w := WeaponState.new(WeaponLibrary.rifle())
	_check(w.can_fire(), "a fresh weapon can fire")
	w.fire()
	_check(w.ammo == 29, "firing uses one round")
	_check(not w.can_fire(), "cooldown blocks the next shot")
	w.tick(w.data.shot_interval() + 0.001)
	_check(w.can_fire(), "weapon fires again after its interval")
	_check(w.start_reload(), "a partly used magazine can be reloaded")
	_check(not w.can_fire(), "cannot fire while reloading")
	_check(not w.tick(w.data.reload_time * 0.5), "reload is not finished halfway")
	_check(w.tick(w.data.reload_time), "reload reports completion")
	_check(w.ammo == w.data.magazine_size, "reload refills the magazine")
	_check(not w.start_reload(), "a full magazine does not reload")
	var sniper := WeaponLibrary.sniper()
	_check(sniper.damage_at(10.0) > WeaponLibrary.rifle().damage_at(10.0) * 3.0, "sniper hits much harder than the rifle")
	_check(WeaponLibrary.rifle().damage_at(150.0) < WeaponLibrary.rifle().damage_at(10.0), "rifle damage falls off with range")


func _test_training_ground() -> void:
	var scene: PackedScene = load("res://scenes/training_ground.tscn")
	_check(scene != null, "training ground scene loads")
	if scene == null:
		return
	var ground: TrainingGround = scene.instantiate()
	ground.persist = false
	root.add_child(ground)
	ground.auto_spawn = false
	for turret in ground.turrets:
		turret.enabled = false
	await _frames(10)
	var player := ground.player
	_check(player != null and player.weapons.size() == 3, "player has three weapons")
	_check(ground.popups.size() == 6 and ground.movers.size() == 2, "targets are in place")

	# Ducked behind cover: incoming rounds hit the sandbags.
	var cover := player.current_cover()
	var cover_before := cover.hp
	for i in 10:
		player.resolve_incoming(9.0, 1.0)
	_check(is_equal_approx(player.health.health, player.health.max_health), "a ducked soldier takes no damage")
	_check(cover.hp < cover_before, "cover absorbs rounds aimed at a ducked soldier")

	# Hold fire on a raised dummy: the soldier stands up, shoots and scores.
	var target := ground.popups[1]
	target.activate(30.0)
	await _frames(30)
	ground.rig.look_at_point(target.chest_position())
	player.input_override = {&"fire": true}
	await _frames(90)
	_check(player.shots_fired > 5, "holding fire shoots an automatic weapon (%d shots)" % player.shots_fired)
	_check(player.shots_hit > 0, "aimed shots hit the dummy (%d hits)" % player.shots_hit)
	_check(ground.kills >= 1, "the dummy is knocked down")
	_check(ground.score >= 100, "knocking a dummy down scores (score %d)" % ground.score)
	player.input_override = {&"fire": false}
	await _frames(30)
	_check(player.stance < 0.1, "releasing fire ducks the soldier")

	# Standing up exposes the soldier.
	player.input_override = {&"zoom": true}
	await _frames(30)
	_check(player.is_exposed(), "a standing soldier is exposed")
	_check(ground.rig.camera.fov < CameraRig.BASE_FOV - 5.0, "zoom narrows the view")
	player.resolve_incoming(20.0, 1.0)
	_check(player.health.health < player.health.max_health, "an exposed soldier takes damage")
	_check(player.health.armour < player.health.max_armour, "armour absorbs part of the hit")
	player.input_override = {}
	await _frames(30)

	# Changing cover.
	var slot := player.slot_index
	_check(player.request_move(1), "can move to the next cover")
	_check(player.is_exposed(), "moving between cover is exposed")
	await _frames(40)
	_check(player.slot_index == slot + 1 and player.state == PlayerSoldier.State.READY, "arrives at the next cover")
	_check(not player.request_move(5), "cannot move past the last cover")

	# Sniper rifle on the far gong, then reload.
	player.select_weapon(2)
	_check(player.current_weapon().data.id == "eagle", "weapon 3 is the sniper rifle")
	await _frames(30)
	ground.rig.look_at_point(ground.gong.global_position)
	player.input_override = {&"zoom": true}
	await _frames(40)
	var score_before := ground.score
	player.input_override = {&"zoom": true, &"fire": true}
	await _frames(10)
	player.input_override = {&"zoom": true, &"fire": false}
	await _frames(10)
	_check(player.current_weapon().ammo == 4, "the sniper rifle fires one round per press (ammo %d)" % player.current_weapon().ammo)
	_check(ground.score == score_before + ground.gong.points_value, "a zoomed sniper shot rings the far gong")
	player.input_override = {}
	player.start_reload()
	_check(player.current_weapon().is_reloading(), "reload starts")
	await _frames(int(player.current_weapon().data.reload_time * 60.0) + 20)
	_check(player.current_weapon().ammo == 5, "reload completes")

	# Destroyed cover no longer protects.
	player.current_cover().take_hit(100000.0, "cover", Vector3.ZERO)
	_check(not player.has_cover() and player.is_exposed(), "destroyed cover leaves the soldier exposed")

	# Going down ends the session.
	player.health.apply_damage(100000.0)
	await _frames(5)
	_check(ground.mode == GameSession.Mode.OVER, "losing all health ends the session")
	var shots := player.shots_fired
	player.input_override = {&"fire": true}
	await _frames(30)
	_check(player.shots_fired == shots, "a downed soldier cannot fire")
	ground.queue_free()
	# Let the audio server release any sound that was still playing.
	await _frames(20)
