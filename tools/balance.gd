extends SceneTree
## Plays Commander Duels with a scripted stand-in for a human player and
## prints the results. A rough guide for tuning, not a test.
## Run with: godot --headless --path . -s tools/balance.gd -- <matches> [difficulty 0-2]

const REACTION := 0.35
const AIM_ERROR := 0.22

var _target: Node3D
var _seen_for := 0.0
var _decide_left := 0.0
var _on_commander := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var matches := 3
	if args.size() > 0:
		matches = int(args[0])
	var only := -1
	if args.size() > 1:
		only = int(args[1])
	# Headless Godot runs about 60 loops a second, so a higher time scale
	# means coarser decisions. Five keeps the stand-in's reactions meaningful.
	Engine.time_scale = 5.0
	for difficulty in 3:
		if only >= 0 and difficulty != only:
			continue
		var wins := 0
		var draws := 0
		var total_time := 0.0
		var lines: Array[String] = []
		for i in matches:
			var duel := await _play(difficulty)
			if duel.result == "victory":
				wins += 1
			elif duel.result == "draw":
				draws += 1
			total_time += duel.elapsed
			lines.append("%s %ds me %d%% them %d%% acc %d%% (fired at commander for %ds)" % [
				duel.result, int(duel.elapsed),
				int(duel.player.health.health / duel.player.health.max_health * 100.0),
				int(duel.enemy.health.health / duel.enemy.health.max_health * 100.0),
				int(duel.player.accuracy() * 100.0), int(_on_commander)])
			duel.queue_free()
			for f in 20:
				await physics_frame
		print("%s: stand-in player won %d of %d (%d draws), average %d s" % [
			Difficulty.by_index(difficulty).display_name, wins, matches, draws, int(total_time / matches)])
		for line in lines:
			print("    ", line)
	Engine.time_scale = 1.0
	Build.clear_cache()
	HealthBar3D.clear_cache()
	quit(0)


func _play(difficulty: int) -> Duel:
	var scene: PackedScene = load("res://scenes/duel.tscn")
	var duel: Duel = scene.instantiate()
	duel.persist = false
	duel.auto_start = difficulty
	root.add_child(duel)
	for f in 5:
		await physics_frame
	_target = null
	_on_commander = 0.0
	var last := duel.elapsed
	while duel.mode != GameSession.Mode.OVER:
		await process_frame
		_drive(duel, duel.elapsed - last)
		last = duel.elapsed
	return duel


## Pushed-up troops first, then the commander while he is standing, then the rest.
func _priority(target: Node3D) -> float:
	return target.global_position.z + (6.0 if target.call("is_commander") else 0.0)


func _exposed_targets(duel: Duel) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for troop in duel.alive_troops(1):
		if troop.is_exposed():
			found.append(troop)
	if duel.enemy.is_alive() and duel.enemy.is_exposed():
		found.append(duel.enemy)
	return found


func _drive(duel: Duel, delta: float) -> void:
	var player := duel.player
	if not player.is_alive():
		return
	# Deploy whenever there is energy: mostly infantry, some defenders.
	if duel.energy[0] >= 80.0 and duel.alive_troops(0).size() < Duel.MAX_TROOPS:
		var lane := 0
		for i in 3:
			if duel.lane_count(0, i) < duel.lane_count(0, lane):
				lane = i
		duel.deploy(0, "defender" if randf() < 0.25 else "infantry", lane)
	# Leave cover that is nearly gone.
	var cover := player.current_cover()
	if cover.fraction() < 0.25 and player.state == PlayerSoldier.State.READY:
		for step: int in [-1, 1]:
			var index := player.slot_index + step
			if index >= 0 and index < player.covers.size() and player.covers[index].fraction() > cover.fraction() + 0.3:
				player.request_move(step)
				break
	# Always go for the most pressing exposed target; switching costs the
	# reaction time again.
	var options := _exposed_targets(duel)
	var best: Node3D = null
	for option in options:
		if best == null or _priority(option) > _priority(best):
			best = option
	if best != _target:
		_target = best
		_seen_for = 0.0
	var fire := false
	if _target != null:
		_seen_for += delta
		if _seen_for >= REACTION:
			_decide_left -= delta
			if _decide_left <= 0.0:
				_decide_left = 0.12
				var error := Vector3(randfn(0.0, AIM_ERROR), randfn(0.0, AIM_ERROR), 0.0)
				duel.rig.look_at_point(_target.call("aim_point") + error)
			fire = true
			if _target == duel.enemy:
				_on_commander += delta
	var w := player.current_weapon()
	if w.ammo <= 0 or (not fire and w.ammo < 8):
		player.start_reload()
	player.input_override = {&"fire": fire and not w.is_reloading()}
