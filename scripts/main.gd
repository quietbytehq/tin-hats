extends Control
## Phase 0 title screen. Replaced by the headquarters menu in phase 4.

const GREEN := Color("7f9442")
const BLUE := Color("3f66d9")
const BACKGROUND := Color("1d2126")
const MUTED := Color("9aa3ad")


func _ready() -> void:
	var cover := preload("res://addons/scrapyard_duel/cover.gd").new()
	if cover.album.ready:
		add_child(cover)
		return
	cover.free()
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	centre.add_child(column)

	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", 28)
	title.add_child(_label("TIN", 140, GREEN))
	title.add_child(_label("HATS", 140, BLUE))
	column.add_child(title)

	column.add_child(_label("Green Force against Blue Force. No internet required.", 30, MUTED))
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	column.add_child(_label("1  Training ground        2  Commander Duel        3  Scrapyard Bay (2D preview)        Esc  Quit", 26, Color.WHITE))
	column.add_child(_label("Version %s" % version, 18, MUTED))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
	elif event.is_action_pressed(&"weapon_1"):
		get_tree().change_scene_to_file("res://scenes/training_ground.tscn")
	elif event.is_action_pressed(&"weapon_3"):
		Duel.rematch = false
		get_tree().change_scene_to_file("res://scenes/scrapyard.tscn")
	elif event.is_action_pressed(&"weapon_2") or event.is_action_pressed(&"confirm"):
		Duel.rematch = false
		get_tree().change_scene_to_file("res://scenes/duel.tscn")


func _label(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	return label
