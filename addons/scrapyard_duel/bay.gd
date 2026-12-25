extends Node2D
## Camera space is shared by the painted view and the original physics query.
## A plate carries its own pivot. Characters use uniform scale throughout.
const Ink = preload("ink.gd")
var match_state: Duel
var art := Ink.new()
var camera: Camera3D
var canvas := Vector2.ZERO
var layers: Array = []
var speech: Array = []
var streaks: Array = []
var recoil := 0.0
var clock := 0.0
var muzzle := Vector2.ZERO
var depth: Dictionary = {}
var feet: Dictionary = {}
var heads: Dictionary = {}
var visible_rows: Dictionary = {}
var focal := 1.0
var horizon := 0.0

func _ready() -> void:
	camera = match_state.rig.camera
	process_priority = 50
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func player_shot(_data: WeaponData, origin: Vector3, target: Vector3, result: Dictionary, _normal: Vector3) -> void:
	recoil = 0.12
	trace(origin, target, 0, true, not result.is_empty())

func trace(origin: Vector3, target: Vector3, team: int, local := false, impact := true) -> void:
	streaks.append([origin, target, team, local, impact, 0.13])

func _process(delta: float) -> void:
	clock += delta
	recoil = maxf(0.0, recoil - delta)
	for i in range(streaks.size()-1,-1,-1):
		streaks[i][5] -= delta
		if streaks[i][5] <= 0.0:
			streaks.remove_at(i)
	compose()
	queue_redraw()

func _place(key: String, point: Vector2, size: Vector2, angle := 0.0) -> void:
	var plate: Array = art.plates[key]
	var basis := Transform2D(angle, size / Vector2(plate[0]), 0.0, point)
	basis.origin -= basis.basis_xform(plate[1])
	layers.append([key,basis])

func _part(key: String, point: Vector2, factor: float, angle := 0.0, flip := 1.0) -> void:
	var native: Vector2 = art.plates[key][0]
	_place(key,point,native * Vector2(flip,1.0) * factor,angle)

func _draw() -> void:
	for item in layers:
		var plate: Array = art.plates[item[0]]
		draw_set_transform_matrix(item[1])
		draw_texture_rect(plate[2], Rect2(Vector2.ZERO,plate[0]),false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var font := ThemeDB.fallback_font
	for line in speech:
		var at: Vector2 = line[0]
		var width := font.get_string_size(line[1],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+28.0
		at.x = clampf(at.x-width*0.5,8.0,canvas.x-width-8.0)
		at.y = clampf(at.y,100.0,canvas.y-100.0)
		var box := Rect2(at,Vector2(width,34))
		draw_rect(box.grow(3),Color("241c27"))
		draw_rect(box,Color("fff1ca"))
		draw_string(font,at+Vector2(14,24),line[1],HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("241c27"))

func project(p: Vector3) -> Vector2:
	return camera.unproject_position(p)

func distance_z(p: Vector3) -> float:
	return (camera.global_position-p).dot(camera.global_basis.z)

func compose() -> void:
	canvas = get_viewport_rect().size
	focal = canvas.y * 0.5 / tan(deg_to_rad(camera.fov)*0.5)
	var forward := -camera.global_basis.z
	horizon = canvas.y * 0.5 + focal * forward.y / maxf(0.1,Vector2(forward.x,forward.z).length())
	layers.clear()
	feet.clear()
	heads.clear()
	speech.clear()
	depth.clear()
	visible_rows.clear()
	_landscape()
	var field := match_state.field
	var actors: Array = [match_state.player,match_state.enemy]
	actors.append_array(field.green_covers)
	actors.append_array(field.blue_covers)
	actors.append_array(field.green_field_covers)
	actors.append_array(field.blue_field_covers)
	for child in field.get_children():
		if child is Troop:
			actors.append(child)
	for actor: Node3D in actors:
		depth[actor] = distance_z(actor.global_position)
	actors.sort_custom(_farther)
	for actor: Node3D in actors:
		var z: float = depth[actor]
		if z <= 0.45:
			continue
		if actor is CoverBlock:
			_wall(actor)
		else:
			_soldier(actor,focal/z)
	_fx()

func _farther(a: Node3D,b: Node3D) -> bool:
	if depth[a] == depth[b]:
		return a.get_instance_id() < b.get_instance_id()
	return depth[a] > depth[b]

func _landscape() -> void:
	var w := canvas.x
	var h := canvas.y
	var k := focal/925.0
	var pan := match_state.rig.yaw*focal - camera.global_position.x*9.0*k
	var edge := horizon+96.0*k
	_place("sky", Vector2(0,horizon+45*k), Vector2(w,maxf(horizon+46*k,680*k)))
	for i in range(-4,5):
		var x := w*0.5+pan*0.45+(i*560.0)*k
		_part("cloud",Vector2(x,horizon-(80+65*posmod(i,3))*k),k*(0.65+0.15*posmod(i,4)))
		_part("island",Vector2(x,horizon+22*k),k)
	_place("sea", Vector2(0,horizon+18*k), Vector2(w,84*k))
	for i in range(-6,7):
		var point := Vector2(w*0.5+pan*0.6+i*220*k,horizon+63*k)
		_part("ripple",point,k*0.96)
	_part("ship",Vector2(w*0.5+pan*0.65-200*k,horizon+53*k),0.82*k)
	_part("crane",Vector2(w*0.5+pan*0.8+494*k,edge),k*0.9)
	_place("ground",Vector2(0,edge),Vector2(w,maxf(h-edge+3,850*k)))
	for i in range(-4,5):
		if abs(i)<2:
			continue
		var x := w*0.5+pan*0.88+i*288*k
		_part("container",Vector2(x,edge+22*k),k)
		if i%2 == 0:
			_part("container",Vector2(x+38*k,edge-97*k),k*0.96)
	for i in range(-5,6):
		var loc := Vector2(w*0.5+pan*0.9+i*384*k,edge+4*k)
		_part("dust",loc,k)
	for i in 360:
		var p := Vector3(float((i*83)%307)*0.1-15.0,0.0,float((i*31)%245)*0.1-14)
		var z := distance_z(p)
		if z < 1.0:
			continue
		var spot := project(p)
		if spot.y > edge and spot.y < h+20 and spot.x > -90 and spot.x < w+90:
			_part("dirt",spot,focal/z*(0.001+0.0012*(i%5)))
	for i in 12:
		for x in [-12.5,-3.0,3.0,12.5]:
			var p := Vector3(x,0,-5.85+i*1.04)
			var z := distance_z(p)
			if z > 1.0:
				var point := project(p)
				if point.x > -200 and point.x < w+200 and point.y < h+80:
					_part("tyre",point,0.007*focal/z)
	var mark := match_state._lane_marker.global_position
	if distance_z(mark)>0.5:
		_part("lane",project(mark),0.009*focal/distance_z(mark))

func _wall(block: CoverBlock) -> void:
	var p := block.global_position
	var count := roundi(block.height()/block.row_height)
	visible_rows[block] = count
	var half := Vector3.RIGHT*CoverBlock.WIDTH*0.5
	var left := project(p-half)
	var right := project(p+half)
	if maxf(left.x,right.x)<-80 or minf(left.x,right.x)>canvas.x+80:
		return
	var span := right-left
	_place("shade",project(p),Vector2(span.length()*1.18,span.length()*0.23),span.angle())
	if count == 0:
		_place("bag",project(p),Vector2(span.length()*0.94,span.length()*0.085),span.angle())
		return
	for row in count:
		var pieces := 2 if row%2==0 else 3
		for j in pieces:
			var a := p+Vector3.UP*(row+0.5)*block.row_height
			var start := a+half*(2.0*j/pieces-1.0)
			var end := a+half*(2.0*(j+1)/pieces-1.0)
			var line := project(end)-project(start)
			var height := project(a+Vector3.UP*block.row_height).distance_to(project(a))
			_place("bag",(project(start)+project(end))*0.5,Vector2(line.length()*1.07,height*1.17),line.angle())
	var top := project(p+Vector3.UP*block.height())
	var key := "blue" if block.position.z<0 else "green"
	_place(key,top-span*0.17,Vector2(span.length()*0.34,clampf(span.length()*0.042,3,10)),span.angle())

func _soldier(actor: Node3D, unit: float) -> void:
	var m: SoldierModel = actor.get("model")
	var team: int = actor.get("team")
	var local := actor == match_state.player
	var blue := team == 1
	var dir := -1.0 if blue else 1.0
	var prefix := "b" if blue else "g"
	var foot := project(actor.global_position)
	var head := project(m.head_position())
	var chest := project(m.chest_position())
	var s := unit*m.total_size()/300.0
	# Keep the near shoulder on screen even when the real camera pitches up.
	# It is never a player target. All shootable heads retain collider anchors.
	if local:
		s = canvas.y/687.0
		var travel := clampf(actor.position.x-match_state.rig.global_position.x,-2.0,2.0)
		head = Vector2(canvas.x*0.173+s*travel*43,canvas.y*(0.79-0.184*m.stance))
		head.y += canvas.y*match_state.rig.zoom_amount*0.16
		head.x -= canvas.x*match_state.rig.zoom_amount*0.09
		foot = head+Vector2(-10,332)*s
		chest = head+Vector2(-14,143)*s
	else:
		chest = head.lerp(chest,0.75)+Vector2(0.0,36*s)
	var step := 0.0
	if m.moving:
		step = sin((actor.position.x+actor.position.z)*4.6)
	var breath := sin(clock*3.5+actor.position.x)*s*1.6
	var kick := recoil/0.12 if local else 0.0
	if m.moving and local:
		var lift := absf(step)*s*11.0
		chest.y -= lift
		head.y -= lift
	var cheer := 0.0
	if match_state.mode == GameSession.Mode.OVER and match_state.result != "draw":
		if blue == (match_state.result=="defeat"):
			cheer = (1.0-cos(clock*8.0))*0.5
			chest.y -= cheer*s*14.0
			head.y -= cheer*s*14.0
		else:
			head.y += 12.0*s
	var drop := m.down
	var lean := dir*(drop*1.48 + step*0.06 + m._flash*0.9 - kick*0.08)
	if drop>0:
		chest = foot+Vector2(dir*120*drop,-210*(1-drop)-36)*s
		head = chest+Vector2(0,-147*s).rotated(lean)
	feet[actor] = foot
	heads[actor] = head
	if head.x < -400*s or head.x > canvas.x+400*s:
		return
	_place("shade",foot,Vector2(260,51)*s)
	# Crouched bodies sit in dugouts. Keep the boots below the lip.
	var dug_in := blue and not m.moving and m.stance<0.5 and drop<=0 and bool(actor.call("has_cover"))
	for side in [-1.0,1.0]:
		if dug_in:
			continue
		var hip := chest+Vector2(side*42,54-maxf(0,step*side)*21)*s
		if drop>0:
			hip = chest+Vector2(side*42,69).rotated(lean)*s
		_part(prefix+"leg",hip,s,lean+side*(0.13+step*0.59),dir)
	chest.y += breath
	_part(prefix+"body",chest,s,lean,dir)
	_part("neck",head.lerp(chest,0.56),s,lean,dir)
	var id := m.look.id
	var face := "cap" if blue else "tin"
	if art.plates.has(id):
		face = id
	var weapon := "raptor"
	var swap := 0.0
	if local:
		var w := match_state.player.current_weapon()
		weapon = w.data.id
		swap = sin(PI*w.reload_fraction())
	var aim := dir*(0.52*(1.0-m.stance)-0.14-0.23*kick+0.91*swap)+lean
	var grip := chest+Vector2(dir*(62-20*kick),-9+32*swap)*s
	if local:
		grip += Vector2(39,-35)*s
		aim = (canvas*0.5-grip).angle()*m.stance + 0.42*(1.0-m.stance) - kick*0.04+swap*0.87
	aim -= dir*cheer*0.88
	grip.y -= cheer*48*s
	var mag := grip+Vector2(dir*32,11+swap*56).rotated(aim)*s
	var reach := grip+Vector2(dir*85,10).rotated(aim)*s
	reach = reach.lerp(mag+Vector2(0,26*s),smoothstep(0.12,0.78,swap))
	var shoulder := chest+Vector2(36*dir,-16)*s
	var elbow := shoulder.lerp(reach,0.45)+Vector2(0,39)*s
	var angle := (elbow-shoulder).angle() if not blue else (shoulder-elbow).angle()
	_part(prefix+"arm",shoulder,s,angle,dir)
	var bent := (reach-elbow).angle() if not blue else (elbow-reach).angle()
	_part(prefix+"arm",reach-Vector2(90*dir,0).rotated(bent)*s,s,bent,dir)
	_part(weapon,grip,s,aim,dir)
	if weapon != "rhino":
		_part("mag",mag,s,aim+dir*swap*0.3,dir)
	_part("glove",reach,s,aim,dir)
	_part(prefix+"arm",grip-Vector2(dir*88,-5).rotated(aim*0.32)*s,s,aim*0.32,dir)
	if local:
		var native: Vector2 = art.plates[weapon][0]
		muzzle = grip+Vector2(native.x-70,-6).rotated(aim)*s
		if kick>0.61:
			_part("spark",muzzle,s*(0.6+kick*0.4),aim)
	if not blue:
		_part("pack",chest+Vector2(-53,16)*s,s*0.94,lean)
	if id=="barlow":
		_part("scarf",chest+Vector2(5,-55)*s,s,lean+0.09*sin(clock*5)+step*0.17)
	_part(face,head,s,lean+breath*0.006)
	if id=="barlow" and fmod(clock,3.7)>3.56:
		_part("blink",head+Vector2(68,19).rotated(lean)*s,s,lean)
	if actor==match_state.enemy and match_state.enemy.is_alive():
		var flag := project(actor.global_position+Vector3.UP*2.26)
		_part("focus",flag,clampf(s*1.6,0.48,1.2))
	if actor is Troop:
		var troop := actor as Troop
		if troop.data.has_shield:
			_part("shield",chest+Vector2(41*dir,39)*s,s)
		if troop.is_alive():
			var width := clampf(220*s,32,86)
			_place("blue" if blue else "green",head-Vector2(width/2,116*s+7),Vector2(width*troop.health.health/troop.health.max_health,6))
	if m.is_speaking() and m._bubble != null:
		speech.append([head-Vector2(0,110*s+55),m._bubble.text])

func _fx() -> void:
	for t in streaks:
		if distance_z(t[1]) <= 0.1:
			continue
		var end := project(t[1])
		var start := muzzle if t[3] else project(t[0])
		var d := end-start
		var life: float = t[5]
		if not t[3] and life>0.078 and distance_z(t[0])>0.3:
			_part("spark",start,0.22,d.angle())
		if life>0.065:
			var length := minf(d.length(),canvas.x*0.14)
			var progress := clampf((0.13-life)/0.065,0.0,1.0)
			var lead := start+d.normalized()*(d.length()-length)*progress
			_place("tracer" if t[2]==0 else "hot",lead,Vector2(length,3.5),d.angle())
		if t[4]:
			_part("spark",end,life*2.1,-0.7)
			for i in 4:
				var delta := 0.13-life
				var fly := Vector2(-100+70*i,-160+24*i)*delta + Vector2.DOWN*620*delta*delta
				_part("dirt",end+fly,life*0.46,i*1.6+delta*5)
