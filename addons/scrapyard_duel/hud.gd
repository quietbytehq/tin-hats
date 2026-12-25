extends Hud
const BattleView = preload("bay.gd")
const Roster = preload("roster.gd")
const P = preload("paper.gd")
const ArtBook = preload("album.gd")
var album := ArtBook.new()
var p := P.new(self)
var gallery := preload("gallery.gd").new()

func _draw() -> void:
	if session == null or session.player == null:
		return
	var d := session as Duel
	var s := get_viewport_rect().size
	var scale_ui := minf(s.x/1600.0,s.y/900.0)
	var offset := (s-Vector2(1600,900)*scale_ui)*0.5
	draw_set_transform(offset,0,Vector2.ONE*scale_ui)
	if d.mode == GameSession.Mode.SETUP and album.ready:
		if gallery.page>=0:
			gallery.draw(self,p,album,using_gamepad)
		else:
			_choice(d)
		return
	if album.ready and d.mode==GameSession.Mode.OVER:
		_report(d)
		return
	if album.ready and d.mode==GameSession.Mode.PAUSED and d.difficulty!=null:
		_pause(d)
		return
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_damage(s,d.player)
	var w := d.player.current_weapon()
	if d.player.is_zoomed() and w.data.scoped:
		_draw_scope(s,s*0.5)
	if d.mode==GameSession.Mode.RUNNING:
		_draw_crosshair(s,s*0.5,d.player,w)
		_target(d,s,w)
	draw_set_transform(offset,0,Vector2.ONE*scale_ui)
	_match(d,w)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if d.mode==GameSession.Mode.PAUSED:
		_draw_hint(s)
	_draw_overlay(s)

func _target(d: Duel, s: Vector2, w: WeaponState) -> void:
	var view := d.get_node("World/Illustration") as BattleView
	var k := minf(s.x/1600.0,s.y/900.0)
	var mid := s*0.5
	var scoped := d.player.is_zoomed() and w.data.scoped
	if d.enemy.is_alive() and view.heads.has(d.enemy) and not scoped:
		var head: Vector2 = view.heads[d.enemy]
		var alert := view.threat()
		var hue := P.BLUE if alert=="" else (P.GOLD if alert=="AIMING" else Color("ff674c"))
		var pin := head-Vector2(0,maxf(49*k,view.focal*0.57/maxf(0.45,view.distance_z(d.enemy.global_position))))
		# Slide the marker up when the reticle crosses it.
		if absf(pin.x-mid.x)<85*k:
			pin.y=minf(pin.y,mid.y-52*k)
		if Rect2(Vector2(60,196)*k,s-Vector2(120,250)*k).has_point(pin):
			draw_set_transform(pin,0,Vector2.ONE*k)
			var tag := alert if alert!="" else str(Roster.portrait(d.enemy.model.look.id).name).to_upper()
			p.block(-62,-34,116,31,P.DARK,8)
			p.block(-58,-30,108,23,hue,6)
			p.word(tag,0,-12,17,P.DARK,1)
			draw_colored_polygon(PackedVector2Array([Vector2(-17,-4),Vector2(17,-4),Vector2(0,13)]),P.DARK)
			draw_colored_polygon(PackedVector2Array([Vector2(-10,-4),Vector2(10,-4),Vector2(0,6)]),hue)
			draw_set_transform_matrix(Transform2D.IDENTITY)
	if view.sight_zone=="" or w.is_reloading() or w.ammo<=0 or d.player.state!=PlayerSoldier.State.READY or view.switch_progress()<1:
		return
	var wall := view.sight_zone=="cover"
	var hue := P.GOLD if wall else Color("ff6543")
	draw_circle(mid,4*k,P.DARK)
	draw_circle(mid,2.6*k,hue)
	if wall:
		var pos := mid+Vector2(0,49*k)
		draw_set_transform(pos,0,Vector2.ONE*k)
		p.block(-43,-4,84,11,P.DARK,3)
		p.block(-40,-1,78*view.sight_cover,5,hue,1)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	elif view.sight_zone=="head":
		draw_arc(mid,8*k,0,TAU,28,P.DARK,4*k,true)
		draw_arc(mid,8*k,0,TAU,28,hue,2*k,true)

func _cover_slots(player: PlayerSoldier) -> void:
	var n := player.covers.size()
	if n==0:
		return
	var pitch := 280.0/n
	var moving := player.state==PlayerSoldier.State.MOVING
	var current := player.current_cover()
	var label := "EXPOSED" if player.is_exposed() else "IN COVER"
	if current==null or not current.is_intact():
		label="MOVE TO COVER"
	if moving:
		label="MOVING"
	p.block(1219,791,325,84,P.DARK,14)
	p.word(label,1248,823,23,P.CREAM if label=="IN COVER" else Color("ff9768"))
	p.word("LB / RB" if using_gamepad else "A / D",1529,821,18,P.GOLD,2,0,false)
	for i in n:
		var x := 1246.0+i*pitch
		var selected := i==player.slot_index
		var amount := player.covers[i].fraction()
		p.block(x,835,pitch-8,23,P.GOLD if selected else Color("566282"),4)
		p.block(x+3,838,pitch-14,17,P.DARK,3)
		if amount>0:
			p.block(x+6,841,(pitch-20)*amount,11,P.LEAF if amount>0.33 else Color("ff7854"),2)
		else:
			p.word("×",x+pitch*0.5-2,854,18,Color("ff7854"),1)

func _report(d: Duel) -> void:
	var win := d.result=="victory"
	var draw_game := d.result=="draw"
	var accent := P.GOLD if win else (P.CREAM if draw_game else Color("ff7654"))
	var hero := d.player.model.look.id
	var foe := d.enemy.model.look.id
	var elapsed := int(d.elapsed)
	var ending := "TIME LIMIT" if d.enemy.is_alive() and d.player.is_alive() else "KNOCKOUT"
	p.block(-1600,-900,4800,2700,Color("0a1136cf"))
	p.block(0,82,1600,685,P.DARK)
	p.block(0,90,720,663,Color("007a5c"),60)
	p.block(820,90,780,663,Color("164fcc"),-60)
	for i in 2:
		var mid := Vector2(291 if i==0 else 1309,433)
		var id: String = hero if i==0 else foe
		var col := P.LEAF if i==0 else P.BLUE
		var health: Health = d.player.health if i==0 else d.enemy.health
		p.burst(mid,537,Color("ffffff14"))
		p.star(mid,352,P.DARK,23,0.8)
		p.star(mid,335,col,23,0.8)
		draw_circle(mid,248,P.CREAM)
		album.cut(self,id,mid,494,7)
		p.block(mid.x-202,596,385,75,P.DARK,20)
		p.word(str(Roster.portrait(id).name).to_upper(),mid.x,650,48,P.CREAM,1)
		p.block(mid.x-124,670,239,46,col,12)
		p.word("%d HP" % ceili(health.health),mid.x,703,30,P.DARK,1)
	p.block(0,0,1600,96,P.DARK)
	p.block(0,91,1600,5,accent)
	p.word("SCRAPYARD BAY",62,61,31,P.CREAM)
	p.word("MATCH REPORT",800,63,42,accent,1)
	p.word(d.difficulty.display_name.to_upper(),1538,61,31,P.CREAM,2)
	p.block(511,130,546,588,P.CREAM,26)
	p.block(517,136,534,576,P.DARK,26)
	p.block(489,174,601,112,accent,21)
	p.word(d.result.to_upper(),800,260,87,P.DARK,1)
	p.word("%s   /   %02d:%02d" % [ending,elapsed/60,elapsed%60],800,337,29,accent,1)
	var values := ["%d%%" % roundi(d.player.accuracy()*100.0),"%d / %d" % [d.player.shots_hit,d.player.shots_fired],str(d.deployed[0]),str(d.lost[0]),str(d.lost[1])]
	var captions := ["ACCURACY","HITS / SHOTS","DEPLOYED","TROOPS LOST","ENEMIES DOWN"]
	for i in 5:
		var y := 368+i*63
		p.block(565,y,466,2,Color("444d70"))
		p.word(captions[i],581,y+41,23,P.CREAM)
		p.word(values[i],1014,y+43,30,P.GOLD,2)
	p.block(0,753,1600,147,P.DARK)
	p.block(0,753,1600,6,accent)
	p.word("B   TITLE SCREEN" if using_gamepad else "Q   TITLE SCREEN",66,839,26)
	p.word("X   CHANGE MATCH" if using_gamepad else "R   CHANGE MATCH",1534,839,26,P.CREAM,2)
	p.block(562,785,452,83,P.GOLD,23)
	p.word("A   REMATCH" if using_gamepad else "ENTER   REMATCH",800,841,38,P.DARK,1)

func _pause(d: Duel) -> void:
	p.block(-1600,-900,4800,2700,Color("090f30ac"))
	p.block(337,123,886,644,P.CREAM,42)
	p.block(344,130,872,630,P.DARK,42)
	p.block(301,166,964,91,P.GOLD,28)
	p.word("PAUSED",800,236,66,P.DARK,1)
	p.word("SCRAPYARD BAY   /   "+d.difficulty.display_name.to_upper(),800,309,26,P.BLUE,1)
	var lines := d.hud_hint(using_gamepad)
	for i in lines.size()-1:
		var y := 337+i*49
		var parts := lines[i].split("  ",true,1)
		p.block(428,y,740,2,Color("3b4667"))
		p.word(parts[0],449,y+35,23,P.GOLD)
		p.word(parts[1].strip_edges(),730,y+34,21,P.CREAM,0,0,false)
	p.block(344,656,879,78,Color("25305d"),6)
	p.word("B   TITLE" if using_gamepad else "Q   TITLE",395,706,23)
	p.word("X   RESTART" if using_gamepad else "R   RESTART",1171,706,23,P.CREAM,2)
	p.word("START   RESUME" if using_gamepad else "ESC   RESUME",800,709,32,P.LEAF,1)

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
	p.block(39,812,397,64,P.CREAM,14)
	p.block(43,816,389,56,P.DARK,14)
	_icon(w.data.id,Vector2(112,844),108)
	p.word(w.data.display_name.to_upper(),179,854,30,P.CREAM)
	p.word("%d/%d" % [w.ammo,w.data.magazine_size],413,855,35,P.GOLD if w.ammo>0 else HEALTH,2)
	if w.is_reloading():
		p.block(56,762,382,49,P.DARK,12)
		p.word("RELOADING",79,795,23,P.GOLD)
		p.block(224,779,197,14,Color("48495e"),3)
		var fill := w.reload_fraction()
		if fill>0:
			p.block(224,779,197*fill,14,P.LEAF,3)
	elif d.player._switch_left>0:
		p.block(56,762,382,49,P.DARK,12)
		p.word("SWITCHING",79,795,23,P.GOLD)
		p.block(224,779,197,14,Color("48495e"),3)
		var progress := (d.get_node("World/Illustration") as BattleView).switch_progress()
		if progress>0:
			p.block(224,779,197*progress,14,P.BLUE,3)
	_cover_slots(d.player)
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
		p.word(Roster.NAMES[i+12].to_upper(),x+102,752,20)
		p.word(["1  RECRUIT","2  NORMAL","3  VETERAN"][i],x+102,780,16,P.GOLD if i==idx else P.BLUE)
	p.block(0,841,1600,59,Color("080f23"))
	p.word("B   BACK" if using_gamepad else "Q   BACK",60,878,22,P.CREAM)
	if d.difficulty==null:
		p.word("A    PLAY NORMAL" if using_gamepad else "ENTER    PLAY NORMAL",1540,878,25,P.GOLD,2)
		if album.collection:
			p.word("X    ROSTER   •   24" if using_gamepad else "R    ROSTER   •   24",353,878,22,P.LEAF,1)
		p.word("3 MINUTES    /    KNOCKOUT OR MOST HEALTH",840,878,19,Color("bed6ee"),1)
	else:
		p.word("GET READY    "+str(ceili(d.countdown)),800,883,32,P.GOLD,1)
