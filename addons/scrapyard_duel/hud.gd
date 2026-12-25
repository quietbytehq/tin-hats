extends Hud
const Roster = preload("roster.gd")
const P = preload("paper.gd")
const ArtBook = preload("album.gd")
var album := ArtBook.new()
var p := P.new(self)

func _draw() -> void:
	if session == null or session.player == null:
		return
	var d := session as Duel
	var s := get_viewport_rect().size
	var scale_ui := minf(s.x/1600.0,s.y/900.0)
	var offset := (s-Vector2(1600,900)*scale_ui)*0.5
	draw_set_transform(offset,0,Vector2.ONE*scale_ui)
	if d.mode == GameSession.Mode.SETUP and album.ready:
		_choice(d)
		return
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_damage(s,d.player)
	var w := d.player.current_weapon()
	if d.player.is_zoomed() and w.data.scoped:
		_draw_scope(s,s*0.5)
	if d.mode==GameSession.Mode.RUNNING:
		_draw_crosshair(s,s*0.5,d.player,w)
	draw_set_transform(offset,0,Vector2.ONE*scale_ui)
	_match(d,w)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if d.mode==GameSession.Mode.PAUSED:
		_draw_hint(s)
	_draw_overlay(s)

func _icon(key: String, middle: Vector2, box: float, tint := Color.WHITE) -> void:
	var plate: Array = session.get_node("World/Illustration").art.plates[key]
	var native: Vector2 = plate[0]
	var size := native * box / maxf(native.x,native.y)
	draw_texture_rect(plate[2],Rect2(middle-size*0.5,size),false,tint)

func _commander(actor: Node3D,blue: bool) -> void:
	var model: SoldierModel=actor.get("model")
	var vital: Health=actor.get("health")
	var id:=model.look.id
	var name_text:=str(Roster.portrait(id).name).to_upper()
	var col := P.BLUE if blue else P.LEAF
	var sign_x := -1.0 if blue else 1.0
	var base := 1600.0 if blue else 0.0
	var mid := Vector2(base+sign_x*86,76)
	var start := 1050 if blue else 82
	p.block(start,39,468,62,P.CREAM,13)
	p.block(start+4,43,460,54,P.DARK,13)
	p.block(start+120 if blue else start+10,11,338,40,P.DARK,11)
	p.word(name_text,1442 if blue else 158,43,31,P.CREAM,2 if blue else 0)
	p.word("%d HP" % ceili(vital.health),1198 if blue else 405,39,17,col,0 if blue else 2,0,false)
	var x := 1069 if blue else 143
	var pct := vital.health/vital.max_health
	var armour := vital.armour/maxf(vital.max_armour,1)
	p.block(x,53,389,24,Color("413b55"),5)
	if pct>0:
		var bx := x+389*(1-pct) if blue else float(x)
		p.block(bx,53,389*pct,24,Color("037ffc") if blue else Color("62ba0a"),5)
		p.block(bx+2,54,389*pct,12,col,3)
		p.block(bx+4,54,389*pct,3,Color("ffffff8d"))
	if armour>0:
		p.block(x+389*(1-armour) if blue else float(x),83,389*armour,7,Color("94dafe"),2)
	draw_circle(mid,67,P.DARK)
	draw_circle(mid,62,col)
	if album.ready:
		album.badge(self,id,mid,56)
	else:
		_icon(id,mid,110)

func _match(d: Duel,w: WeaponState) -> void:
	_commander(d.player,false)
	_commander(d.enemy,true)
	var seconds:=ceili(d.time_left)
	p.block(705,14,181,70,P.CREAM,12)
	p.block(710,18,171,62,P.DARK,12)
	p.word("%02d:%02d" % [seconds/60,seconds%60],800,68,49,Color("ff5944") if seconds<21 else P.CREAM,1)
	var cover:=d.player.current_cover()
	p.block(39,812,397,64,P.CREAM,14)
	p.block(43,816,389,56,P.DARK,14)
	_icon(w.data.id,Vector2(112,844),108)
	p.word(w.data.display_name.to_upper(),179,854,30,P.CREAM)
	p.word("%d/%d" % [w.ammo,w.data.magazine_size],413,855,35,P.GOLD if w.ammo>0 else HEALTH,2)
	p.block(1224,818,316,56,P.DARK,14)
	var exposed:=d.player.is_exposed()
	var intact:=cover!=null and cover.is_intact()
	p.word(("EXPOSED" if exposed else "IN COVER") if intact else "MOVE TO COVER",1250,848,23,Color("ff7960") if exposed else P.CREAM)
	p.word("LB / RB" if using_gamepad else "A / D",1522,846,18,P.GOLD,2,0,false)
	if intact:
		p.block(1246,856,273*cover.fraction(),8,P.GOLD,2)
	for i in 2:
		var x := 607+i*200
		var data := d.troop_types[i]
		var can := d.deploy_block_reason(0,data,d.selected_lane)==""
		var col := P.GOLD if can else Color("9198af")
		p.block(x,751,184,71,P.DARK,10)
		p.block(x+4,755,176,63,col,10)
		p.block(x+8,759,168,55,Color("243659"),10)
		_icon("shield" if data.has_shield else "tin",Vector2(x+44,784),49,WHITE if can else DIM)
		p.word(data.display_name.to_upper(),x+76,782,20,P.CREAM if can else DIM)
		p.word(Duel.DEPLOY_PAD[i] if using_gamepad else Duel.DEPLOY_KEYS[i],x+76,803,13,P.CREAM,0,0,false)
		p.word(str(data.cost),x+166,806,21,col,2)
	p.block(582,826,425,49,P.DARK,10)
	var charge := d.energy[0]/Duel.ENERGY_MAX
	for i in 15:
		p.block(651+i*18,839,15,22,Color("53455b"),5)
		var fill:=clampf(charge*15-i,0,1)
		if fill>0:
			p.block(651+i*18,839,15*fill,22,P.GOLD,5)
	p.star(Vector2(614,850),34,P.GOLD,10,0.83)
	p.word("CE",614,858,23,P.DARK,1)
	p.word(str(int(d.energy[0])),990,861,29,P.GOLD,2)
	p.word("%s LANE    •    %d / %d" % [["LEFT","CENTRE","RIGHT"][d.selected_lane],d.alive_troops(0).size(),Duel.MAX_TROOPS],800,739,20,P.CREAM,1,4)
	if d.message_left>0 and d.message!="":
		p.word(d.message,800,139,25,P.CREAM,1,4)

func _choice(d: Duel) -> void:
	var selected := Duel.commander_index
	var id: String = Roster.GREEN[selected]
	var name_text: String = Roster.NAMES[selected]
	var ranks := ["SERGEANT","CAPTAIN","PROFESSOR","GREEN FORCE"]
	var opposite := "grumble" if d.difficulty==null else d.enemy.model.look.id
	var idx := Roster.BLUE.find(opposite)
	var foes := ["CADET","MAJOR","COLONEL"]
	var left := Vector2(379,389)
	var right := Vector2(1221,389)
	p.block(-1200,-300,4000,1800,Color("112042"))
	p.block(-520,0,1200,900,Color("009b70"),240)
	p.block(700,0,1550,900,Color("1560e2"),240)
	p.burst(left,655,Color("aeff263e"))
	p.burst(right,655,Color("01dafa51"))
	p.dots(0,100,52,20,16,Color("04383841"))
	p.dots(920,100,46,20,16,Color("11125250"))
	p.block(674,0,6,900,P.CREAM,240)
	p.block(699,0,6,900,P.CREAM,240)
	for i in 2:
		var mid := left if i==0 else right
		var accent := P.LEAF if i==0 else P.BLUE
		p.star(mid,317,P.DARK,36,0.81)
		p.star(mid,308,accent,36,0.8)
		draw_circle(mid,241,P.CREAM)
		album.cut(self,id if i==0 else opposite,mid+Vector2(0,14),531.0,8.0)
		p.block(mid.x-214,516,418,84,P.DARK,17)
		p.block(mid.x-231,509,425,6,accent,3)
		p.block(mid.x-191,487,178,36,accent,8)
		p.word(ranks[selected] if i==0 else foes[idx],mid.x-101,513,23,P.DARK,1)
		p.word(name_text.to_upper() if i==0 else Roster.NAMES[idx+12].to_upper(),mid.x,583,66,P.CREAM,1,3)
	p.block(0,0,1600,101,P.DARK)
	p.block(0,100,1600,5,P.GOLD)
	p.stripes(0,92,12,9,P.GOLD)
	p.stripes(1304,92,12,9,P.GOLD)
	p.word("GREEN FORCE",44,65,33,P.LEAF)
	p.word("BLUE FORCE",1552,65,33,P.BLUE,2)
	p.word("SCRAPYARD BAY",800,70,61,P.CREAM,1)
	p.star(Vector2(800,348),132,P.DARK,15,0.65,0.12)
	p.star(Vector2(800,348),116,Color("fe5125"),15,0.64,0.12)
	p.star(Vector2(800,348),97,P.GOLD,15,0.59,0.12)
	p.word("VS",799,379,84,P.CREAM,1,8)
	p.block(0,620,1600,280,P.DARK)
	p.block(0,620,1600,5,P.LEAF)
	p.block(775,620,825,5,P.BLUE)
	p.word("CHOOSE YOUR COMMANDER",62,675,31,P.CREAM)
	p.word("LB  /  RB" if using_gamepad else "A  /  D",685,674,23,P.LEAF,2)
	for i in 4:
		var x := 63+i*159
		var active := i==selected
		var col := P.GOLD if active else Color("3e506b")
		p.block(x,700,137,114,col,9)
		p.block(x+5,705,127,104,Color("10745a") if active else Color("273656"),8)
		album.badge(self,Roster.GREEN[i],Vector2(x+73,747),41.0)
		p.block(x+4,781,129,29,col,2)
		p.word(Roster.NAMES[i].to_upper(),x+68,804,21,P.DARK if active else P.CREAM,1)
	p.block(764,651,2,171,Color("49526a"),41)
	p.word("CHOOSE YOUR OPPONENT",868,675,31)
	for i in 3:
		var x := 867+i*226
		var col := P.GOLD if idx==i else Color("405277")
		p.block(x,700,204,114,col,10)
		p.block(x+5,705,194,104,Color("184eb5"),9)
		album.badge(self,Roster.BLUE[i],Vector2(x+52,756),42.0)
		p.word(Roster.NAMES[i+12].to_upper(),x+96,752,20)
		p.word(["1  RECRUIT","2  NORMAL","3  VETERAN"][i],x+96,780,16,P.GOLD if i==idx else P.BLUE)
	p.block(0,841,1600,59,Color("080f23"))
	p.word("B   BACK" if using_gamepad else "Q   BACK",60,878,22,P.CREAM)
	if d.difficulty==null:
		p.word("A    PLAY NORMAL" if using_gamepad else "ENTER    PLAY NORMAL",1540,878,25,P.GOLD,2)
		p.word("3 MINUTES    /    MOST HEALTH WINS AT TIME",800,878,20,Color("bed6ee"),1)
	else:
		p.word("GET READY    "+str(ceili(d.countdown)),800,883,32,P.GOLD,1)
