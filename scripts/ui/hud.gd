class_name Hud
extends Control
## Heads-up display for every game session, drawn directly in _draw().

const WHITE := Color(1.0, 1.0, 1.0)
const DIM := Color(1.0, 1.0, 1.0, 0.6)
const SHADOW := Color(0.0, 0.0, 0.0, 0.7)
const PANEL := Color(0.05, 0.06, 0.08, 0.55)
const HEALTH := Color("e2574c")
const ARMOUR := Color("6fa8dc")
const COVER := Color("c9b98a")
const GOLD := Color("ffd45c")
const ENERGY := Color("7fd0ff")
const GREEN_BAR := Color("9bbf4a")
const BLUE_BAR := Color("5b86f0")

var session: GameSession
var using_gamepad := false

var _font: Font
var _hit_left := 0.0
var _hit_colour := WHITE
var _damage := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font


func hit_marker(killed: bool, head: bool) -> void:
	_hit_left = 0.22 if killed else 0.14
	_hit_colour = GOLD if head else (HEALTH if killed else WHITE)


func damage_flash() -> void:
	_damage = 1.0


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		using_gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_gamepad = false


func _process(delta: float) -> void:
	_hit_left = maxf(0.0, _hit_left - delta)
	_damage = maxf(0.0, _damage - delta * 1.8)
	queue_redraw()


func _draw() -> void:
	if session == null or session.player == null:
		return
	var s := get_viewport_rect().size
	var c := s * 0.5
	var p: PlayerSoldier = session.player
	var w := p.current_weapon()
	var playing := session.mode == GameSession.Mode.RUNNING or session.mode == GameSession.Mode.PAUSED
	_draw_damage(s, p)
	if p.is_zoomed() and w.data.scoped:
		_draw_scope(s, c)
	if playing:
		_draw_crosshair(s, c, p, w)
	_draw_vitals(s, p)
	_draw_cover(s, p)
	_draw_weapon(s, p, w)
	_draw_score(s)
	if session is Duel:
		_draw_duel(s, session as Duel)
	_draw_message(s)
	_draw_hint(s)
	_draw_overlay(s)


func _text(pos: Vector2, text: String, font_size: int, colour: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(_font, pos + Vector2(2.0, 2.0), text, align, width, font_size, Color(0.0, 0.0, 0.0, colour.a * 0.75))
	draw_string(_font, pos, text, align, width, font_size, colour)


func _bar(rect: Rect2, fraction: float, colour: Color) -> void:
	draw_rect(rect.grow(2.0), SHADOW)
	draw_rect(rect, Color(0.15, 0.16, 0.18, 0.9))
	var fill := rect
	fill.size.x *= clampf(fraction, 0.0, 1.0)
	draw_rect(fill, colour)


func _draw_damage(s: Vector2, p: PlayerSoldier) -> void:
	var low := 0.0
	if not p.health.is_dead() and p.health.health < 35.0:
		low = 0.25 + 0.15 * sin(Time.get_ticks_msec() * 0.008)
	var a := maxf(_damage * 0.55, low)
	if a <= 0.01:
		return
	var edge := s.y * 0.16
	var red := Color(0.85, 0.1, 0.08, a)
	var clear := Color(0.85, 0.1, 0.08, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), Vector2(s.x, edge), Vector2(0.0, edge)]), PackedColorArray([red, red, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0.0, s.y - edge), Vector2(s.x, s.y - edge), Vector2(s.x, s.y), Vector2(0.0, s.y)]), PackedColorArray([clear, clear, red, red]))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(edge, 0.0), Vector2(edge, s.y), Vector2(0.0, s.y)]), PackedColorArray([red, clear, clear, red]))
	draw_polygon(PackedVector2Array([Vector2(s.x - edge, 0.0), Vector2(s.x, 0.0), Vector2(s.x, s.y), Vector2(s.x - edge, s.y)]), PackedColorArray([clear, red, red, clear]))


func _draw_scope(s: Vector2, c: Vector2) -> void:
	var radius := s.y * 0.46
	var dark := Color(0.0, 0.0, 0.0, 0.93)
	draw_rect(Rect2(0.0, 0.0, c.x - radius, s.y), dark)
	draw_rect(Rect2(c.x + radius, 0.0, s.x - c.x - radius, s.y), dark)
	draw_rect(Rect2(c.x - radius, 0.0, radius * 2.0, c.y - radius), dark)
	draw_rect(Rect2(c.x - radius, c.y + radius, radius * 2.0, s.y - c.y - radius), dark)
	# Fill the corners between the square opening and the round lens.
	var steps := 48
	for quadrant in 4:
		var start := quadrant * PI * 0.5
		var corner := c + Vector2(signf(cos(start + PI * 0.25)), signf(sin(start + PI * 0.25))) * radius
		var points := PackedVector2Array([corner])
		for i in range(steps / 4 + 1):
			var angle := start + (PI * 0.5) * float(i) / float(steps / 4)
			points.append(c + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, dark)
	draw_arc(c, radius, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, 1.0), 4.0, true)
	var line := Color(0.0, 0.0, 0.0, 0.85)
	draw_line(Vector2(c.x - radius, c.y), Vector2(c.x - 14.0, c.y), line, 2.0)
	draw_line(Vector2(c.x + 14.0, c.y), Vector2(c.x + radius, c.y), line, 2.0)
	draw_line(Vector2(c.x, c.y - radius), Vector2(c.x, c.y - 14.0), line, 2.0)
	draw_line(Vector2(c.x, c.y + 14.0), Vector2(c.x, c.y + radius), line, 2.0)


func _draw_crosshair(s: Vector2, c: Vector2, p: PlayerSoldier, w: WeaponState) -> void:
	var fov: float = session.rig.camera.fov
	var gap := tan(deg_to_rad(p.current_spread())) / tan(deg_to_rad(fov * 0.5)) * s.y * 0.5
	gap = clampf(gap, 5.0, s.y * 0.2)
	var ready := p.stance >= 0.95 and not w.is_reloading()
	var colour := Color(1.0, 1.0, 1.0, 0.95 if ready else 0.4)
	var scoped_view := p.is_zoomed() and w.data.scoped
	if not scoped_view:
		var length := 11.0
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var a: Vector2 = c + direction * gap
			var b: Vector2 = c + direction * (gap + length)
			draw_line(a, b, Color(0.0, 0.0, 0.0, colour.a * 0.7), 4.0)
			draw_line(a, b, colour, 2.0)
	draw_circle(c, 2.6, Color(0.0, 0.0, 0.0, colour.a * 0.7))
	draw_circle(c, 1.6, HEALTH if scoped_view else colour)
	if w.is_reloading():
		draw_arc(c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * w.reload_fraction(), 48, GOLD, 4.0, true)
		_text(c + Vector2(-80.0, 58.0), "RELOADING", 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 160.0)
	elif w.ammo <= 0:
		_text(c + Vector2(-80.0, 58.0), "EMPTY", 18, HEALTH, HORIZONTAL_ALIGNMENT_CENTER, 160.0)
	if _hit_left > 0.0:
		var m := 8.0
		var n := 17.0
		var hc := Color(_hit_colour.r, _hit_colour.g, _hit_colour.b, minf(1.0, _hit_left * 9.0))
		for d: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(c + d * m, c + d * n, Color(0.0, 0.0, 0.0, hc.a * 0.6), 5.0)
			draw_line(c + d * m, c + d * n, hc, 2.5)


func _draw_vitals(s: Vector2, p: PlayerSoldier) -> void:
	var x := 36.0
	var y := s.y - 104.0
	draw_rect(Rect2(x - 14.0, y - 30.0, 330.0, 112.0), PANEL)
	_text(Vector2(x, y), "HEALTH", 16, DIM)
	_text(Vector2(x + 236.0, y), "%d" % int(ceil(p.health.health)), 16, WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 64.0)
	_bar(Rect2(x, y + 8.0, 300.0, 16.0), p.health.health / p.health.max_health, HEALTH)
	_text(Vector2(x, y + 50.0), "ARMOUR", 16, DIM)
	_text(Vector2(x + 236.0, y + 50.0), "%d" % int(ceil(p.health.armour)), 16, WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 64.0)
	_bar(Rect2(x, y + 58.0, 300.0, 10.0), p.health.armour / maxf(1.0, p.health.max_armour), ARMOUR)


func _draw_cover(s: Vector2, p: PlayerSoldier) -> void:
	var cover := p.current_cover()
	var width := 240.0
	var x := s.x * 0.5 - width * 0.5
	var y := s.y - 48.0
	if cover != null and cover.is_intact():
		_text(Vector2(x, y - 8.0), "COVER", 14, DIM, HORIZONTAL_ALIGNMENT_CENTER, width)
		_bar(Rect2(x, y, width, 8.0), cover.fraction(), COVER)
	elif int(Time.get_ticks_msec() / 300) % 2 == 0:
		var keys := "LB / RB" if using_gamepad else "A / D"
		_text(Vector2(x - 120.0, y + 4.0), "NO COVER HERE - MOVE  (%s)" % keys, 20, HEALTH, HORIZONTAL_ALIGNMENT_CENTER, width + 240.0)
	if p.is_exposed() and cover != null and cover.is_intact():
		_text(Vector2(x, y + 30.0), "EXPOSED", 14, GOLD, HORIZONTAL_ALIGNMENT_CENTER, width)


func _draw_weapon(s: Vector2, p: PlayerSoldier, w: WeaponState) -> void:
	var right := s.x - 36.0
	var y := s.y - 104.0
	draw_rect(Rect2(right - 316.0, y - 30.0, 330.0, 112.0), PANEL)
	_text(Vector2(right - 300.0, y + 2.0), w.data.display_name.to_upper(), 26, WHITE)
	_text(Vector2(right - 300.0, y + 24.0), w.data.role, 15, DIM)
	var ammo_colour := HEALTH if w.ammo <= w.data.magazine_size * 0.2 else WHITE
	_text(Vector2(right - 170.0, y + 14.0), "%d" % w.ammo, 44, ammo_colour, HORIZONTAL_ALIGNMENT_RIGHT, 110.0)
	_text(Vector2(right - 56.0, y + 14.0), "/ %d" % w.data.magazine_size, 20, DIM)
	var slot_x := right - 300.0
	for i in p.weapons.size():
		var name_text := "%d %s" % [i + 1, p.weapons[i].data.display_name]
		var active := i == p.weapon_index
		_text(Vector2(slot_x, y + 68.0), name_text, 16, GOLD if active else DIM)
		slot_x += 100.0


func _draw_score(s: Vector2) -> void:
	_text(Vector2(s.x - 136.0, 36.0), "%d FPS" % int(Engine.get_frames_per_second()), 14, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 110.0)
	var panel := session.hud_score()
	if panel.is_empty():
		return
	var lines: Array = panel.get("lines", [])
	draw_rect(Rect2(22.0, 18.0, 250.0, 82.0 + lines.size() * 20.0), PANEL)
	_text(Vector2(36.0, 50.0), str(panel.get("label", "")), 15, DIM)
	_text(Vector2(36.0, 88.0), str(panel.get("value", "")), 38, WHITE)
	var y := 112.0
	for line: String in lines:
		_text(Vector2(36.0, y), line, 15, DIM)
		y += 20.0


func _draw_duel(s: Vector2, duel: Duel) -> void:
	# Commander health, fighting-game style, either side of the clock.
	var bar_width := minf(460.0, s.x * 0.3)
	var y := 30.0
	var p := duel.player
	var e := duel.enemy
	var seconds := int(ceil(duel.time_left))
	var clock_colour := HEALTH if duel.time_left <= 20.0 else WHITE
	_text(Vector2(s.x * 0.5 - 60.0, y + 26.0), "%d:%02d" % [seconds / 60, seconds % 60], 34, clock_colour, HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	var left := Rect2(s.x * 0.5 - 80.0 - bar_width, y, bar_width, 20.0)
	var right := Rect2(s.x * 0.5 + 80.0, y, bar_width, 20.0)
	_bar(left, p.health.health / p.health.max_health, GREEN_BAR)
	_bar(Rect2(left.position + Vector2(0.0, 24.0), Vector2(bar_width, 7.0)), p.health.armour / maxf(1.0, p.health.max_armour), ARMOUR)
	_text(left.position + Vector2(0.0, -8.0), "GREEN COMMANDER (YOU)", 14, DIM)
	_bar(right, e.health.health / e.health.max_health, BLUE_BAR)
	_bar(Rect2(right.position + Vector2(0.0, 24.0), Vector2(bar_width, 7.0)), e.health.armour / maxf(1.0, e.health.max_armour), ARMOUR)
	var enemy_label := "BLUE COMMANDER"
	if duel.difficulty != null:
		enemy_label = "BLUE COMMANDER (%s)" % duel.difficulty.display_name.to_upper()
	_text(right.position + Vector2(0.0, -8.0), enemy_label, 14, DIM, HORIZONTAL_ALIGNMENT_RIGHT, bar_width)

	# Command Energy and the troop cards, above the cover bar.
	var width := 420.0
	var x := s.x * 0.5 - width * 0.5
	var base_y := s.y - 150.0
	draw_rect(Rect2(x - 14.0, base_y - 26.0, width + 28.0, 84.0), PANEL)
	_text(Vector2(x, base_y - 6.0), "COMMAND ENERGY", 14, DIM)
	_text(Vector2(x + width - 90.0, base_y - 6.0), "%d / %d" % [int(duel.energy[0]), int(Duel.ENERGY_MAX)], 14, WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 90.0)
	_bar(Rect2(x, base_y, width, 10.0), duel.energy[0] / Duel.ENERGY_MAX, ENERGY)
	var card_width := (width - 12.0) / float(duel.troop_types.size())
	for i in duel.troop_types.size():
		var data := duel.troop_types[i]
		var can := duel.deploy_block_reason(0, data, duel.selected_lane) == ""
		var card := Rect2(x + i * (card_width + 12.0), base_y + 20.0, card_width, 30.0)
		draw_rect(card, Color(0.2, 0.3, 0.12, 0.85) if can else Color(0.14, 0.14, 0.15, 0.85))
		var key := Duel.DEPLOY_PAD[i] if using_gamepad else Duel.DEPLOY_KEYS[i]
		var colour := WHITE if can else Color(1.0, 1.0, 1.0, 0.4)
		_text(card.position + Vector2(10.0, 21.0), "%s  %s" % [key, data.display_name], 16, colour)
		_text(card.position + Vector2(card_width - 70.0, 21.0), "%d" % data.cost, 16, ENERGY if can else colour, HORIZONTAL_ALIGNMENT_RIGHT, 60.0)
	var lane_names: Array[String] = ["LEFT LANE", "CENTRE LANE", "RIGHT LANE"]
	_text(Vector2(x, base_y - 34.0), "Deploying to: %s     Troops %d / %d" % [lane_names[duel.selected_lane], duel.alive_troops(0).size(), Duel.MAX_TROOPS], 14, DIM, HORIZONTAL_ALIGNMENT_CENTER, width)


func _draw_message(s: Vector2) -> void:
	if session.message_left <= 0.0 or session.message == "":
		return
	var alpha := clampf(session.message_left * 2.0, 0.0, 1.0)
	_text(Vector2(0.0, s.y * 0.2), session.message, 26, Color(1.0, 1.0, 1.0, alpha), HORIZONTAL_ALIGNMENT_CENTER, s.x)


func _draw_hint(s: Vector2) -> void:
	var paused := session.mode == GameSession.Mode.PAUSED
	var early := session.mode == GameSession.Mode.RUNNING and session.elapsed < 14.0
	if not paused and not early:
		return
	var alpha := 1.0 if paused else clampf((14.0 - session.elapsed) * 0.7, 0.0, 1.0)
	var lines := session.hud_hint(using_gamepad)
	var x := s.x - 430.0
	var y := 124.0
	draw_rect(Rect2(x - 16.0, y - 30.0, 424.0, 30.0 + lines.size() * 26.0), Color(PANEL.r, PANEL.g, PANEL.b, PANEL.a * alpha))
	for line in lines:
		_text(Vector2(x, y), line, 17, Color(1.0, 1.0, 1.0, 0.9 * alpha))
		y += 26.0


func _draw_overlay(s: Vector2) -> void:
	if session.mode == GameSession.Mode.RUNNING:
		return
	var y := s.y * 0.34
	if session.mode == GameSession.Mode.PAUSED:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.0, 0.0, 0.0, 0.5))
		_text(Vector2(0.0, y), "PAUSED", 64, WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		var keys := "Start  resume        X  restart        B  title screen" if using_gamepad else "Esc  resume        R  restart        Q  title screen"
		_text(Vector2(0.0, y + 60.0), keys, 22, DIM, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		return
	var panel := session.hud_setup() if session.mode == GameSession.Mode.SETUP else session.hud_over()
	if panel.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.0, 0.0, 0.0, 0.5))
	var title_colour: Color = panel.get("colour", WHITE)
	_text(Vector2(0.0, y), str(panel.get("title", "")), 64, title_colour, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	var line_y := y + 56.0
	var first := true
	var lines: Array = panel.get("lines", [])
	for line: String in lines:
		_text(Vector2(0.0, line_y), line, 28 if first else 20, WHITE if first else DIM, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		line_y += 40.0 if first else 32.0
		first = false
	var key_text: String = panel.get("pad_keys", "") if using_gamepad else panel.get("keys", "")
	if key_text != "":
		_text(Vector2(0.0, line_y + 24.0), key_text, 22, DIM, HORIZONTAL_ALIGNMENT_CENTER, s.x)
