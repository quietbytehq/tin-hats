extends Hud
## Keep existing crosshair, scope, input hints and session overlays.
const Roster = preload("roster.gd")
const EDGE := Color("211e2b")
const PAPER := Color("fff0ca")
const PANEL_INK := Color("242330f5")

func _icon(key: String, middle: Vector2, box: float, tint := Color.WHITE) -> void:
	var plate: Array = session.get_node("World/Illustration").art.plates[key]
	var native: Vector2 = plate[0]
	var size := native * box / maxf(native.x,native.y)
	draw_texture_rect(plate[2],Rect2(middle-size*0.5,size),false,tint)

func _badge(bounds: Rect2, fill: Color) -> void:
	var a := bounds.position
	var b := bounds.end
	var outline := PackedVector2Array([a+Vector2(7,0),Vector2(b.x,a.y),b-Vector2(7,0),Vector2(a.x,b.y)])
	draw_colored_polygon(outline,fill)
	outline.append(outline[0])
	draw_polyline(outline,EDGE,4,true)

func _commander(x: float, width: float, fighter: Node3D, blue: bool) -> void:
	var look: CharacterLook = fighter.get("model").look
	var hp: Health = fighter.get("health")
	var colour := Color("4397ed") if blue else Color("aacf3a")
	var mid := Vector2(x+width-40 if blue else x+40,59)
	var bar_x := x+20 if blue else x+85
	var span := width-105
	_badge(Rect2(x,19,width,78),PANEL_INK)
	draw_circle(mid,40,EDGE)
	draw_circle(mid,36,colour)
	_icon(look.id,mid,77)
	var label := str(Roster.portrait(look.id).name).to_upper()
	if blue and session.get("difficulty") != null:
		label += "   /   "+str(session.get("difficulty").display_name).to_upper()
	_text(Vector2(bar_x,45),label,18,PAPER)
	_text(Vector2(bar_x,45),"%d HP   +%d" % [ceili(hp.health),ceili(hp.armour)],16,WHITE,HORIZONTAL_ALIGNMENT_RIGHT,span)
	_bar(Rect2(bar_x,53,span,17),hp.health/hp.max_health,colour)
	_bar(Rect2(bar_x,76,span,7),hp.armour/maxf(1,hp.max_armour),ARMOUR)

func _draw_duel(s: Vector2, duel: Duel) -> void:
	var width := minf(520,s.x*0.33)
	_commander(25,width,duel.player,false)
	_commander(s.x-25-width,width,duel.enemy,true)
	var seconds := ceili(duel.time_left)
	var center := s.x*0.5
	_badge(Rect2(center-77,14,154,62),PANEL_INK)
	_text(Vector2(center-75,58),"%d:%02d" % [seconds/60,seconds%60],36,HEALTH if seconds<21 else PAPER,HORIZONTAL_ALIGNMENT_CENTER,150)
	var x := center-228
	var y := s.y-206
	_badge(Rect2(x,y,456,119),PANEL_INK)
	var lane: String = ["LEFT","CENTRE","RIGHT"][duel.selected_lane]
	_text(Vector2(x+18,y+24),"%s LANE    %d / %d" % [lane,duel.alive_troops(0).size(),Duel.MAX_TROOPS],16,PAPER)
	_text(Vector2(x+18,y+24),"ENERGY    %d / %d" % [int(duel.energy[0]),Duel.ENERGY_MAX],16,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,420)
	_bar(Rect2(x+18,y+32,420,10),duel.energy[0]/Duel.ENERGY_MAX,GOLD)
	for i in duel.troop_types.size():
		var data := duel.troop_types[i]
		var can := duel.deploy_block_reason(0,data,duel.selected_lane)==""
		var key := Duel.DEPLOY_PAD[i] if using_gamepad else Duel.DEPLOY_KEYS[i]
		var edge := x+16+216*i
		_badge(Rect2(edge,y+50,208,58),Color("506634") if can else Color("43404a"))
		_icon("shield" if data.has_shield else "tin",Vector2(edge+33,y+78),50,WHITE if can else DIM)
		_text(Vector2(edge+65,y+74),data.display_name.to_upper(),17,WHITE if can else DIM)
		_text(Vector2(edge+65,y+96),key,15,PAPER)
		_text(Vector2(edge+145,y+96),str(data.cost),18,GOLD if can else DIM,HORIZONTAL_ALIGNMENT_RIGHT,48)

func _draw_vitals(_s: Vector2,_p: PlayerSoldier) -> void:
	# Both health and armour are above the sight line.
	pass

func _draw_weapon(s: Vector2,p: PlayerSoldier,w: WeaponState) -> void:
	var y := s.y-99
	_badge(Rect2(22,y,375,77),PANEL_INK)
	_icon(w.data.id,Vector2(96,y+38),119)
	_text(Vector2(165,y+32),w.data.display_name.to_upper(),21,PAPER)
	_text(Vector2(165,y+57),"1   2   3     /     "+str(p.weapon_index+1),14,DIM)
	_text(Vector2(248,y+50),"%d / %d" % [w.ammo,w.data.magazine_size],26,HEALTH if w.ammo<1 else WHITE,HORIZONTAL_ALIGNMENT_RIGHT,126)

func _draw_score(_s: Vector2) -> void:
	pass
