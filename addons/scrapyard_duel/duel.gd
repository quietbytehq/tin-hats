extends Duel
## Opt-in 2D presentation. The same match handles all input, AI and hits.
const Bay = preload("res://addons/scrapyard_duel/bay.gd")
const BayHud = preload("hud.gd")
var bay: Bay

func _unhandled_input(event: InputEvent) -> void:
	if mode==Mode.SETUP and difficulty==null:
		var panel := hud as BayHud
		if panel.album.collection and panel.gallery.handle(event):
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _field_options() -> Dictionary:
	var options := super._field_options()
	options.illustrated=true
	return options

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	hud = BayHud.new()
	hud.name = "Hud"
	hud.session = self
	layer.add_child(hud)

func hud_setup() -> Dictionary:
	var panel := super.hud_setup()
	if difficulty == null:
		panel.title = "SCRAPYARD BAY"
	return panel

func _ready() -> void:
	super._ready()
	rig.camera.cull_mask = 0
	bay = Bay.new()
	bay.name = "Illustration"
	bay.match_state = self
	_world.add_child(bay)
	player.shot_fired.connect(bay.player_shot)

func _show_shot(origin: Vector3, target: Vector3, team: int, volume_db: float) -> void:
	super._show_shot(origin, target, team, volume_db)
	bay.trace(origin, target, team)

func _on_player_hurt(amount: float) -> void:
	super._on_player_hurt(amount)
	# Duel overrides GameSession's damage feedback with dialogue.
	if hud != null:
		hud.damage_flash()
