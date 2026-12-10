class_name GameSession
extends Node3D
## Shared frame for every playable scene: the battlefield, the player's
## soldier and camera, effects, sounds, the HUD, and pause / restart / quit.
## Subclasses add the rules (training ground, commander duel).

enum Mode { SETUP, RUNNING, PAUSED, OVER }

const TITLE_SCENE := "res://scenes/main.tscn"

var field: Battlefield
var player: PlayerSoldier
var rig: CameraRig
var hud: Hud
var effects: Effects
var sfx: Sfx
var mode: Mode = Mode.RUNNING
var elapsed := 0.0
var message := ""
var message_left := 0.0
## Tests switch this off so they never touch saved data or auto-pause.
var persist := true

var _world: Node3D
var _mode_before_pause: Mode = Mode.RUNNING


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world = Node3D.new()
	_world.name = "World"
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	effects = Effects.new()
	effects.name = "Effects"
	_world.add_child(effects)
	sfx = Sfx.new()
	sfx.name = "Sfx"
	_world.add_child(sfx)
	field = Battlefield.new()
	field.name = "Battlefield"
	_world.add_child(field)
	field.build(_field_options())
	_build_player()
	_setup()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- For subclasses -------------------------------------------------------

func _field_options() -> Dictionary:
	return {}


## Builds the scene-specific content. The player and field already exist.
func _setup() -> void:
	pass


## Called every frame while the session is running.
func _tick(_delta: float) -> void:
	pass


## Called for every player shot that hit something shootable.
func _on_hit_scored(_result: Dictionary, _at: Vector3) -> void:
	pass


func _on_player_down() -> void:
	pass


## Extra key handling while the session is over. Return true if handled.
func _over_input(_event: InputEvent) -> bool:
	return false


## Extra key handling during setup. Return true if handled.
func _setup_input(_event: InputEvent) -> bool:
	return false


## Top-left HUD panel: {"label", "value", "lines": Array[String]}.
func hud_score() -> Dictionary:
	return {}


## End-of-session overlay: {"title", "colour", "lines", "keys", "pad_keys"}.
func hud_over() -> Dictionary:
	return {}


## Pre-match overlay, same shape as hud_over().
func hud_setup() -> Dictionary:
	return {}


func hud_hint(gamepad: bool) -> Array[String]:
	if gamepad:
		return [
			"Right stick  aim",
			"RT  stand up and fire",
			"LT  stand up and zoom",
			"LB / RB  change cover",
			"X  reload      Y  next weapon",
			"Start  pause",
		]
	return [
		"Mouse  aim",
		"Left button  stand up and fire",
		"Right button  stand up and zoom",
		"A / D  change cover",
		"R  reload      1 2 3 or wheel  weapon",
		"Esc  pause",
	]


# --- Shared behaviour -----------------------------------------------------

func show_message(text: String, seconds: float = 3.0) -> void:
	message = text
	message_left = seconds


func _build_player() -> void:
	player = PlayerSoldier.new()
	player.name = "Player"
	_world.add_child(player)
	player.setup(field.green_slots, field.green_covers, 1)
	rig = CameraRig.new()
	rig.name = "CameraRig"
	_world.add_child(rig)
	rig.setup(player)
	player.rig = rig
	player.shot_fired.connect(_on_shot_fired)
	player.hurt.connect(_on_player_hurt)
	player.went_down.connect(_on_player_went_down)
	player.reload_started.connect(func(_w: WeaponState) -> void: sfx.play("reload", -4.0))
	player.reload_finished.connect(func(_w: WeaponState) -> void: sfx.play("reload_done", -4.0))
	player.weapon_changed.connect(func(_w: WeaponState) -> void: sfx.play("switch", -6.0))
	player.dry_fire.connect(func() -> void: sfx.play("dry", -4.0))
	for cover in field.green_covers:
		cover.damaged.connect(_on_player_cover_damaged)
		cover.destroyed.connect(_on_player_cover_destroyed)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	hud = Hud.new()
	hud.name = "Hud"
	hud.session = self
	layer.add_child(hud)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	message_left = maxf(0.0, message_left - delta)
	if mode == Mode.RUNNING:
		elapsed += delta
		_tick(delta)


func _on_shot_fired(weapon: WeaponData, from: Vector3, to: Vector3, result: Dictionary, normal: Vector3) -> void:
	effects.tracer(from, to, Effects.TRACER_PLAYER, 0.06 if weapon.scoped else 0.035)
	effects.muzzle_flash(from, 1.6 if weapon.scoped else 1.0)
	sfx.play(weapon.sound, -3.0)
	if result.is_empty():
		effects.impact(to, normal, Build.GROUND.darkened(0.1), 5)
		return
	if result.get("cover", false):
		effects.impact(to, normal, Build.SANDBAG, 8)
		sfx.play("cover_hit", -12.0, 0.15)
		if result.get("killed", false):
			sfx.play("cover_break", -4.0)
			show_message("Enemy cover destroyed.", 2.5)
		return
	if not result.get("hit", false):
		return
	var killed: bool = result.get("killed", false)
	var head: bool = result.get("head", false)
	hud.hit_marker(killed, head)
	effects.impact(to, normal, Color.WHITE, 6)
	if result.get("gong", false):
		sfx.play("gong", -2.0, 0.02)
	elif killed and not result.get("supply", false):
		sfx.play("kill", -4.0)
	else:
		sfx.play("hit", -8.0, 0.1)
	_on_hit_scored(result, to)


func _on_player_hurt(_amount: float) -> void:
	hud.damage_flash()
	rig.shake(0.7)
	sfx.play("hurt", -3.0)


func _on_player_cover_damaged(cover: CoverBlock) -> void:
	if cover == player.current_cover():
		sfx.play("cover_hit", -8.0, 0.15)
		effects.impact(cover.global_position + Vector3(randf_range(-0.8, 0.8), cover.height(), 0.0), Vector3.UP, Build.SANDBAG, 4)


func _on_player_cover_destroyed(cover: CoverBlock) -> void:
	sfx.play("cover_break", -2.0)
	if cover == player.current_cover():
		show_message("Your cover is gone. Move!", 3.0)


func _on_player_went_down() -> void:
	sfx.play("down", -2.0, 0.0)
	_on_player_down()


## Ends the session and frees the mouse. Subclasses call this.
func finish() -> void:
	mode = Mode.OVER
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if rig != null:
		rig.set_zoom(false, CameraRig.BASE_FOV)


# --- Pause, restart, quit -------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.RUNNING and elapsed > 0.5 and persist:
		_set_paused(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		match mode:
			Mode.RUNNING, Mode.SETUP:
				if mode == Mode.SETUP and not _can_pause_in_setup():
					quit_to_title()
				else:
					_set_paused(true)
			Mode.PAUSED:
				_set_paused(false)
			Mode.OVER:
				quit_to_title()
		get_viewport().set_input_as_handled()
	elif mode == Mode.PAUSED:
		if event.is_action_pressed(&"reload"):
			restart()
		elif event.is_action_pressed(&"back"):
			quit_to_title()
		elif event.is_action_pressed(&"confirm"):
			_set_paused(false)
	elif mode == Mode.OVER:
		if _over_input(event):
			return
		if event.is_action_pressed(&"confirm"):
			restart()
		elif event.is_action_pressed(&"back"):
			quit_to_title()
	elif mode == Mode.SETUP:
		if _setup_input(event):
			return
		if event.is_action_pressed(&"back"):
			quit_to_title()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _can_pause_in_setup() -> bool:
	return false


func _set_paused(paused: bool) -> void:
	if paused:
		_mode_before_pause = mode
		mode = Mode.PAUSED
	else:
		mode = _mode_before_pause
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func quit_to_title() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(TITLE_SCENE)
