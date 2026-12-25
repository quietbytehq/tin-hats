extends Node2D
## Camera space is shared by the painted view and the original physics query.
## A plate carries its own pivot. Characters use uniform scale throughout.
const Ink = preload("ink.gd")
const ArtBook = preload("album.gd")
var album := ArtBook.new()
var match_state: Duel
var art := Ink.new()
var camera: Camera3D
var canvas := Vector2.ZERO
var layers: Array = []
var speech: Array = []
var streaks: Array = []
var breaks: Array = []
var rows_before: Dictionary = {}
var casings: Array = []
var eject := Vector2.ZERO
var recoil := 0.0
var clock := 0.0
var muzzle := Vector2.ZERO
var depth: Dictionary = {}
var feet: Dictionary = {}
var heads: Dictionary = {}
var visible_rows: Dictionary = {}
var focal := 1.0
var horizon := 0.0

# Read the same centre line as the player weapon. This query never hits,
# applies spread, or mutates the simulation.
var sight_zone := ""
var sight_cover := 0.0

func _physics_process(_delta: float) -> void:
	sight_zone = ""
	sight_cover = 0.0
	if match_state.mode!=GameSession.Mode.RUNNING:
		return
	var origin := camera.global_position
	var mask := Layers.WORLD | Layers.ENEMY_COVER | Layers.TARGET
	var ray := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*300.0,mask)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
	var box := hit.get("collider") as Hitbox
	if box==null or not is_instance_valid(box.target):
		return
	if box.target is CoverBlock:
		var cover := box.target as CoverBlock
		if cover.is_intact():
			sight_zone = "cover"
			sight_cover = cover.fraction()
	elif box.target==match_state.enemy or box.target is Troop:
		sight_zone = box.zone

func threat() -> String:
	var enemy := match_state.enemy
	if not enemy.active or enemy._target!=match_state.player:
		return ""
	match enemy.phase:
		AiCommander.Phase.AIMING:
			return "AIMING"
		AiCommander.Phase.BURST:
			return "FIRING"
	return ""

func switch_progress() -> float:
	return clampf(1.0-match_state.player._switch_left/PlayerSoldier.SWITCH_TIME,0.0,1.0)

func _ready() -> void:
	camera = match_state.rig.camera
	process_priority = 50
	match_state.player.weapon_changed.connect(_on_swap)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var field := match_state.field
	for block: CoverBlock in field.green_covers+field.blue_covers+field.green_field_covers+field.blue_field_covers:
		block.damaged.connect(_cover_hit)
	if album.ready:
		var grade := ShaderMaterial.new()
		var paint := Shader.new()
		paint.code = """
shader_type canvas_item;
void fragment() {
	vec3 rgb = COLOR.rgb;
	float lum = dot(rgb, vec3(0.24,0.63,0.13));
	rgb = mix(vec3(lum), rgb, 1.19);
	rgb = (rgb-0.46)*1.06+0.46;
	rgb += vec3(0.015,0.008,0.053)*(1.0-smoothstep(0.0,0.44,lum));
	float grain = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(0.06711056,0.00583715))));
	COLOR.rgb = clamp(rgb+0.028*(grain-0.5),0.0,1.0);
}"""
		grade.shader = paint
		material = grade

func _on_swap(_weapon: WeaponState) -> void:
	recoil=0.0

func player_shot(_data: WeaponData, origin: Vector3, target: Vector3, result: Dictionary, _normal: Vector3) -> void:
	if album.ready and canvas.y>0 and not match_state.player.is_zoomed():
		casings.append([clock,eject/canvas,sin(match_state.player.shots_fired*34.17)])
	recoil = 0.12
	trace(origin, target, 0, true, not result.is_empty())

func trace(origin: Vector3, target: Vector3, team: int, local := false, impact := true) -> void:
	streaks.append([origin, target, team, local, impact, 0.13])

func _process(delta: float) -> void:
	clock += delta
	while not breaks.is_empty() and clock-breaks[0][1]>=0.67:
		breaks.pop_front()
	while not casings.is_empty() and clock-casings[0][0]>=0.65:
		casings.pop_front()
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
		if item.size()==3:
			var rec: Array = album.pieces[str(item[0]).substr(1)]
			draw_set_transform_matrix(item[1])
			draw_polygon(rec[1],PackedColorArray([item[2]]),rec[2],rec[0])
			continue
		var plate: Array = art.plates[item[0]]
		draw_set_transform_matrix(item[1])
		draw_texture_rect(plate[2], Rect2(Vector2.ZERO,plate[0]),false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if match_state.player.is_zoomed():
		return
	var font := ThemeDB.fallback_font
	var lane := 0
	for line in speech:
		var at: Vector2 = line[0]
		# Keep chatter away from the sight and the player's face.
		if lane>=2:
			break
		at=Vector2(canvas.x*(0.81 if line[2]==1 else 0.19),canvas.y*0.18+42*lane)
		lane+=1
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
	if album.ready:
		_pier()
	else:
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

# Mesh coordinates are relative to a hand-registered pivot, independent
# of the camera. Animation moves parts and never stretches the character.
func _print(key: String, at: Vector2, size: float, angle := 0.0, flip := 1.0, tint := Color.WHITE) -> void:
	_stamp(key,at,Vector2(size*flip,size),angle,tint)

func _stamp(key: String, at: Vector2, size: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	if not album.pieces.has(key):
		return
	layers.append(["@"+key, Transform2D(angle,size,0.0,at),tint])

func _pier() -> void:
	var w := canvas.x
	var h := canvas.y
	var k := focal/925.0
	var pan := match_state.rig.yaw*focal-camera.global_position.x*10.0*k
	var edge := horizon+96*k
	var origin := Vector2(w*0.5+pan*0.62,horizon)
	_place("sky",Vector2(0,horizon+50*k),Vector2(w,maxf(horizon+51*k,605*k)))
	for i in range(-3,4):
		var x := w*0.5+pan*0.30+(i*552.0)*k
		var at := Vector2(x-80*k,horizon-(68+posmod(i,3)*44)*k)
		var lift := 0.91+posmod(i,3)*0.17
		_part("cumulus",at,k*lift,0,1 if i%2==0 else -1)
		_part("cloud",at+Vector2(70,26)*k,k*0.64)
		_part("island",Vector2(x,horizon+42*k),k*0.49)
	_place("sea",Vector2(0,horizon+11*k),Vector2(w,92*k))
	for i in range(-7,8):
		if i==-1:
			_print("lookout",origin+Vector2(-174,15)*k,k*1.22)
		elif i>0 or i < -2:
			_print("coast",origin+Vector2(162*i+8,14)*k,k*1.44,0,1 if i%2==0 else -1)
		_part("ripple",Vector2(w*0.5+pan*0.5+i*221*k,horizon+(48+sin(clock+i)*6)*k),k)
	_print("sail",origin+Vector2(22+sin(clock*0.2)*46,29)*k,k)
	_print("sail",origin+Vector2(-330,41)*k,k*0.61,0,-1)
	_print("gull",origin+Vector2(-183+sin(clock*0.19)*120,-113+sin(clock*0.73)*14)*k,k*0.7)
	_print("gull",origin+Vector2(-80+sin(clock*0.19)*120,-143+sin(clock*0.73)*14)*k,k*0.39)
	var industrial := Vector2(w*0.5+pan*0.8,edge)
	var crane := industrial+Vector2(391,-38)*k
	_print("crane",crane,k*1.24)
	_print("magnet",crane+Vector2(-268,-411)*k,k*1.16,sin(clock*0.67)*0.053)
	_place("ground",Vector2(0,edge),Vector2(w,maxf(h-edge+8,910*k)))
	for row in 8:
		for col in range(-5,6):
			var at := Vector2(w*0.5+col*291*k+fmod(pan,k*291),edge+(row*118+60)*k)
			if at.x<-205*k or at.x>w+205*k or at.y>h+118*k:
				continue
			_stamp("sand",at,Vector2(1.30 if col%2==0 else -1.30,1.01 if row%2==0 else -1.01)*k,0,Color(1,0.96,0.88,0.53))
	for i in range(-7,8):
		if abs(i)>1:
			_stamp("yardbox",industrial+Vector2(100*i,0)*k,Vector2(1.94,1.27)*k)
			_print("grass",industrial+Vector2(100*i-36,6)*k,k*0.64)
	for side in [-1.0,1.0]:
		var pole := industrial+Vector2(side*452,0)*k
		_print("flag",pole,k*1.14,sin(clock*1.9)*0.016)
		for j in 3:
			_print("oil",pole+Vector2(44+32*j,13)*k,k*(0.71+0.08*j))
	# Behind the wrecks, a continuous line of dock panels supports the rack.
	for side: int in [-1,1]:
		for j in 6:
			var support := industrial+Vector2(side*(583+102*j),23)*k
			_stamp("yardbox",support,Vector2(2.04,2.49)*k)
	var left := Vector2(minf(industrial.x-686*k,138*k),edge+35*k)
	var right := Vector2(maxf(w-77*k,industrial.x+701*k),edge+23*k)
	_print("yard",left,1.17*k)
	_print("truck",right,1.61*k)
	_print("oil",right+Vector2(-53,12)*k,k*1.1)
	_print("oil",left+Vector2(77,12)*k,k*1.17)
	_print("leaves",right+Vector2(-94,15)*k,k*1.3)
	_print("leaves",left+Vector2(131,19)*k,k*1.46)
	_print("leaves",left+Vector2(15,13)*k,k*1.12)
	for side: int in [-1,1]:
		for i in range(5):
			var loc := industrial+Vector2(side*(650+i*74),34+sin(i*4)*12)*k
			_print("leaves",loc,1.15*k,0,side)
		for i in range(3):
			var loc := industrial+Vector2(side*(553+51*i),48+14*cos(i*6))*k
			_print("oil",loc,k*(0.91+0.25*(i%2)),0,side,Color("b4eaff") if i%2 else Color.WHITE)
			_print("grass",loc+Vector2(-15,5)*k,k)
	for i in 94:
		var pos := Vector3(float((i*83)%307)*0.1-15.0,0.0,float((i*31)%210)*0.1-11)
		var z := distance_z(pos)
		if z<1.0:
			continue
		var spot := project(pos)
		if spot.y>edge and spot.y<h+10 and spot.x>0 and spot.x<w:
			_part("dirt",spot,focal/z*(0.001+0.0006*(i%5)))
	for i in 14:
		for lane_x: float in [-12.5,-3.0,3.0,12.5]:
			var pos := Vector3(lane_x,0,-6.0+i*0.88)
			var z := distance_z(pos)
			if z<0.75:
				continue
			var at := project(pos)
			if at.x < -195 or at.x>w+195 or at.y>h+90:
				continue
			var s := focal/z
			_place("shade",at,Vector2(1.23,0.24)*s)
			var tyre: String = ["tyre_y","tyre_b","tyre_r","tyre_b","tyre_b"][posmod(i+int(lane_x),5)]
			_print(tyre,at,0.0073*s,sin(i*4.8)*0.06,signf(lane_x))
			if i%3==0:
				_print("grass",at+Vector2(-signf(lane_x)*0.36,0.1)*s,s*0.005)
	var mark := match_state._lane_marker.global_position
	if distance_z(mark)>0.5:
		_part("lane",project(mark),0.005*focal/distance_z(mark))

# Positions use the same local pixel origins as the seven head meshes.
const FEATURES := {
	"barlow":[Vector2(57,-4),Vector2(81,52),0.55,0.6],
	"marsh":[Vector2(37,-1),Vector2(80,41),0.86,0.78],
	"whitlock":[Vector2(23,-25),Vector2(65,73),0.52,0.56],
	"mo":[Vector2(26,-25),Vector2(71,20),0.78,0.6],
	"pip":[Vector2(-11,4),Vector2(29,65),0.67,1.1],
	"grumble":[Vector2(-6,-45),Vector2(44,-6),0.62,0.81],
	"vex":[Vector2(19,18),Vector2(43,87),0.8,0.64]
}

func _expression(m: SoldierModel,center: Vector2,k: float,angle: float,flip:=1.0) -> void:
	var id:=m.look.id
	var pose: Array=FEATURES[id]
	var shut:=m._blink_in<0 or m._flash>0 or m.down>0
	var axis:=Vector2(flip,1.0)
	if shut and id!="mo":
		_part("lid",center+(pose[0]*axis).rotated(angle)*k,pose[2]*k,angle,flip)
		if id=="whitlock":
			_part("lid",center+Vector2(95,-25).rotated(angle)*k,k*0.52,angle)
	var mouth: Vector2=center+(pose[1]*axis).rotated(angle)*k
	var syllable:=0.5+0.5*sin(32*clock+sin(11*clock))
	if m.is_speaking() and not shut and syllable>0.26:
		_place("speech",mouth,Vector2(52*flip,10+17*syllable)*k*float(pose[3]),angle)
	if id=="barlow":
		_print("biscuit",mouth+Vector2(10,0).rotated(angle)*k,k,angle+0.18*syllable if m.is_speaking() else angle)
	if m._flash>0:
		_part("shock",center+Vector2(-64*flip,-98)*k,k*(0.62+m._flash*2.4),angle-0.12)

func _jacket(id:String,origin:Vector2,s:float,lean:float,step:float) -> void:
	# Separate body, equipment, upper arm and collar pivots.
	var pack_angle:=lean-step*0.05
	if id!="barlow":
		_print("rear",origin+Vector2(0,148).rotated(lean)*s,s*(1.05 if id=="mo" else 0.87),lean)
	match id:
		"barlow":
			_print("rear",origin+Vector2(16,153).rotated(lean)*s,s,lean)
			_print("pack",origin+Vector2(-24,191).rotated(lean)*s,s,pack_angle)
		"marsh":
			_print("marsh_coat",origin+Vector2(8,156).rotated(lean)*s,s*1.28,lean,-1.0)
			_print("pack",origin+Vector2(-34,210).rotated(lean)*s,s*0.76,pack_angle,1,Color("adbbaa"))
		"whitlock":
			_print("whitlock_coat",origin+Vector2(-8,152).rotated(lean)*s,s*1.21,lean,-1.0)
			_print("pack",origin+Vector2(-27,207).rotated(lean)*s,s*0.8,pack_angle)
			_print("tools",origin+Vector2(-69,206).rotated(lean)*s,s*1.17,pack_angle)
		"mo":
			_print("mo_coat",origin+Vector2(23,183).rotated(lean)*s,s*1.04,lean)

func _hero(model: SoldierModel, head: Vector2, size: float, lean: float, kick: float, step: float, cheer: float) -> void:
	var w := match_state.player.current_weapon()
	var progress := w.reload_fraction()
	var reload_motion := smoothstep(0.0,0.34,progress)*(1.0-smoothstep(0.67,1.0,progress))
	var cycle := smoothstep(0.18,0.48,progress)*(1.0-smoothstep(0.52,0.79,progress))
	var rise := model.stance
	var id:=model.look.id
	var pace:float={"barlow":3.4,"mo":2.5,"marsh":3.9,"whitlock":4.5}.get(id,3.4)
	var bob := sin(clock*pace)*2.0+absf(step)*3.0+sin(PI*rise)*6.0
	var s := size*0.94
	var origin := head+Vector2(-17*step,bob-76+10*reload_motion)*s
	var shoulder := origin+Vector2(94,127).rotated(lean)*s
	var holster := 1.0-smoothstep(0.0,1.0,switch_progress())
	var travel := sin(PI*clampf(match_state.player._move_t,0,1)) if model.moving else 0.0
	var angle := lean+0.31*(1-rise)-0.035*kick+reload_motion*0.78-cheer*0.69
	angle+=0.83*holster+0.42*travel
	shoulder+=Vector2(-12,21).rotated(lean)*s*holster
	var grip := shoulder+Vector2(23-10*kick,-45).rotated(angle)*s
	grip+=Vector2(-7*cycle,5*reload_motion).rotated(angle)*s
	_jacket(id,origin,s,lean,step)
	var skin := Color("c09381") if model.look.id=="marsh" else Color.WHITE
	_print("arms",shoulder,s,angle,1.0,skin)
	eject=grip+Vector2(44,-38).rotated(angle)*s
	var axis := angle-0.33
	var tip := grip+Vector2(163,-69).rotated(angle)*s
	muzzle=tip
	if w.data.id=="rhino":
		_part("drum",grip+Vector2(51,6+64*cycle).rotated(axis)*s,s*0.88,axis-0.2*cycle)
		_part("cooler",tip-Vector2.from_angle(axis)*13*s,s*0.84,axis)
		muzzle+=Vector2.from_angle(axis)*55*s
	elif w.data.id=="eagle":
		_part("long_barrel",tip-Vector2.from_angle(axis)*6*s,s,axis)
		_part("optic",grip+Vector2(72,-43).rotated(axis)*s,s*0.89,axis)
		muzzle+=Vector2.from_angle(axis)*104*s
	if w.data.id=="eagle" or (w.data.id=="raptor" and progress>0.15 and progress<0.83):
		_part("mag",grip+Vector2(41,2+77*cycle).rotated(axis)*s,s*0.8,axis-0.2*cycle)
	_print("rifle",grip,s,angle)
	if cycle>0.05:
		var hand:=Vector2(54,19+68*cycle).rotated(axis)
		_part("glove",grip+hand*s,s*0.69,axis-0.38*cycle)
	var arm_angle:=lean+0.31*reload_motion+0.06*travel-0.04*kick
	match id:
		"barlow":
			_print("sleeve",shoulder,s,arm_angle)
			_print("scarf",origin+Vector2(-74,89).rotated(lean)*s,s,lean+sin(clock*4.5)*0.076+step*0.15)
		"marsh":
			_print("marsh_arm",shoulder+Vector2(0,8)*s,s*1.14,arm_angle,-1.0)
		"mo":
			_print("mo_arm",shoulder+Vector2(7,12)*s,s*1.09,arm_angle,-1.0)
		"whitlock":
			_print("whitlock_arm",shoulder+Vector2(0,3)*s,s*0.98,arm_angle,-1.0)
	# Each head rotates around its neck, keeping the collar planted through recoil.
	if id=="barlow":
		var angle_head := lean-0.03*kick+0.09*reload_motion
		if rise<0.35 and not model.moving:
			var center:=origin+Vector2(-7,-7)*s
			_print("barlow_side",center,s,angle_head)
			_expression(model,center,s,angle_head)
		else:
			_print("pot",origin,s,angle_head)
	else:
		var tilt := 0.14*reload_motion-0.05*kick
		var offset := Vector2(0,11)
		var k := s*0.86
		match id:
			"marsh":
				offset=Vector2(-7,4)
				tilt+=0.13*rise-0.065+0.03*sin(clock*2.8)
			"mo":
				offset=Vector2(-4,1)
				tilt+=0.08*rise+0.02*sin(clock*3.3)
				k=s*0.94
			"whitlock":
				offset=Vector2(-5,3)
				tilt+=0.12*rise+0.035*sin(clock*5.6)-0.16*kick
		var neck := Vector2(28,110)*k
		var pivot := origin+(offset*s+neck).rotated(lean)-neck.rotated(lean+tilt)
		_print(id+"_head",pivot,k,lean+tilt)
		_expression(model,pivot,k,lean+tilt)
		if id=="mo":
			_print("mo_collar",origin+Vector2(15,138).rotated(lean)*s,s*0.79,lean)
			if rise>0.3 and model._blink_in>=0 and model._flash<=0:
				_part("mo_eye",pivot+Vector2(26,-26).rotated(lean+tilt)*k,k,lean+tilt)
		elif id=="marsh":
			_part("captain",origin+Vector2(-7,119).rotated(lean)*s,s,lean)
		elif id=="whitlock":
			var glint := 1.0-absf(fmod(clock,2.7)-1.35)*6.0
			if glint>0:
				_part("lens_glint",pivot+Vector2(24,-40).rotated(lean+tilt)*k,k*glint,clock)
	if kick>0.26:
		_part("spark",muzzle,s*(0.74+kick*0.37),angle-0.35)
		for i in 6:
			var a := angle+i*1.37
			_place("tracer",muzzle+Vector2.from_angle(a)*54*s,Vector2(30*s,4*s),a)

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
	if album.ready and p.z<0:
		var upper := project(p+Vector3.UP*block.height())
		var height_px := upper.distance_to(project(p))
		_stamp("steel",upper.lerp(project(p),0.5),Vector2(span.length()/246.0,height_px/79.0),span.angle())
		return
	for row in count:
		var pieces := 2 if row%2==0 else 3
		for j in pieces:
			var a := p+Vector3.UP*(row+0.5)*block.row_height
			var start := a+half*(2.0*j/pieces-1.0)
			var end := a+half*(2.0*(j+1)/pieces-1.0)
			var line := project(end)-project(start)
			var height := project(a+Vector3.UP*block.row_height).distance_to(project(a))
			if album.ready:
				_stamp("sunbag",(project(start)+project(end))*0.5,Vector2(line.length()*1.13/247.0,height*1.19/124.0),line.angle()+(0.025 if j%2 else -0.025),Color.WHITE if row==count-1 else Color("e8c7ae"))
			else:
				_place("bag",(project(start)+project(end))*0.5,Vector2(line.length()*1.07,height*1.17),line.angle())
	if album.ready:
		return
	var top := project(p+Vector3.UP*block.height())
	var key := "blue" if block.position.z<0 else "green"
	_place(key,top-span*0.17,Vector2(span.length()*0.34,clampf(span.length()*0.042,3,10)),span.angle())

func _troop_pose(t:Troop,foot:Vector2,head:Vector2,chest:Vector2,s:float,lean:float,step:float) -> void:
	var blue:=t.team==1
	var dir:=-1.0 if blue else 1.0
	var model:=t.model
	var run:=t.state==Troop.State.ADVANCE
	var lift:=absf(step)*10 if run else 0.0
	var load_angle:=0.17*step if run else -model.stance*0.24
	var kick:=clampf((t._shot_left-t.data.burst_spacing+0.14)/0.14,0,1) if not run and t.is_alive() else 0.0
	var collar:=head+Vector2(0,104-lift).rotated(lean)*s
	var pivot:=collar+Vector2(dir*(52-22*kick),-9-lift).rotated(lean)*s
	var line:=lean+dir*(load_angle-0.19*kick)
	var tint:=Color("ffae85") if model._flash>0 else Color.WHITE
	var age:=t._run_time
	if run and age>0 and age<0.57:
		var ring:=smoothstep(0,0.57,age)
		_place("wave",foot,Vector2(365*ring,80*(1-ring))*s)
	if run and absf(step)>0.44:
		_part("dust",foot+Vector2(70*step,0)*s,0.28*s*absf(step),step*0.22)
	_part("bbody" if blue else "gbody",chest,s*0.83,lean,dir)
	_part("neck",head.lerp(collar,0.6),s*0.91,lean,dir)
	_print("bluevest" if blue else "runner",collar,2.91*s if blue else 1.67*s,lean+step*0.045,1,tint)
	if t.data.has_shield:
		_part("shield",pivot+Vector2(0,44)*s,s,lean+dir*(0.1+0.08*step))
	elif not run and t.is_alive():
		_part("raptor",pivot,0.57*s,line,dir)
		_part("glove",pivot+Vector2(38*dir,9).rotated(line)*s,0.57*s,line,dir)
	_print("bluehat" if blue else "greenhat",head,s*4.1 if blue else s*2.81,lean+0.065*step-dir*0.1*kick,1,tint)
	if not t.is_alive():
		return
	if kick>0.35:
		_part("spark",pivot+Vector2(103*dir,-7).rotated(line)*s,s*0.72,line,dir)
	var hp_span:=clampf(220*s,32,72)
	_place("blue" if blue else "green",head-Vector2(hp_span/2,110*s+5),Vector2(hp_span*t.health.health/t.health.max_health,6))
	if model.is_speaking() and model._bubble!=null:
		speech.append([head-Vector2(0,115*s+59),model._bubble.text,t.team])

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
	var lean := dir*(drop*1.48 + step*0.06 + maxf(0,m._flash)*0.9 - kick*0.08)
	if drop>0:
		chest = foot+Vector2(dir*120*drop,-210*(1-drop)-36)*s
		head = chest+Vector2(0,-147*s).rotated(lean)
	feet[actor] = foot
	heads[actor] = head
	if head.x < -400*s or head.x > canvas.x+400*s:
		return
	if local and match_state.player.is_zoomed() and match_state.player.current_weapon().data.scoped:
		muzzle=canvas*0.5
		return
	if album.ready and local:
		_hero(m,head,s,lean,kick,step,cheer)
		if m.is_speaking() and m._bubble!=null:
			speech.append([head-Vector2(0,165*s+45),m._bubble.text,team])
		return
	_place("shade",foot,Vector2(260,51)*s)
	# Crouched bodies sit in dugouts. Keep the boots below the lip.
	var dug_in := blue and not m.moving and m.stance<0.5 and drop<=0 and bool(actor.call("has_cover"))
	for side in [-1.0,1.0]:
		if dug_in:
			continue
		var hip := chest+Vector2(side*42,54-maxf(0,step*side)*21)*s
		if album.ready and actor is Troop and m.moving:
			# The planted boot stays on the baseline while the opposite knee lifts.
			var stride_angle:float=side*(0.16+step*0.48)
			var leg:=Vector2(-12*side,96).rotated(stride_angle)*1.42*s
			var knee:=foot+Vector2(side*(35+step*43),-maxf(0,step*side)*25)*s-leg
			# Join the moving lower leg to the pelvis even at full extension.
			var thigh:=knee-hip
			if thigh.length()>s:
				_place(prefix+"leg",hip,Vector2(82*s,thigh.length()*1.35),thigh.angle()-PI/2)
			hip=knee
		if drop>0:
			hip = chest+Vector2(side*42,69).rotated(lean)*s
		if album.ready and actor is Troop:
			_print("stride",hip,1.42*s,lean+side*(0.16+step*0.48),side,Color("8da3ef") if blue else Color.WHITE)
		else:
			_part(prefix+"leg",hip,s,lean+side*(0.13+step*0.59),dir)
	chest.y += breath
	if album.ready and actor is Troop:
		_troop_pose(actor,foot,head,chest,s,lean,step)
		return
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
	if album.ready and actor==match_state.enemy:
		var coat := "tunic" if id=="grumble" else id+"_coat"
		var scale_head := (1.04 if id=="grumble" else 0.82)*s
		var tilt := lean+m.aim_yaw*0.12
		_print(coat,head+Vector2(-8,127).rotated(lean)*s,0.82*s,lean,-1.0)
		_print(id+"_head",head,scale_head,tilt,-1.0)
		_expression(m,head,scale_head,tilt,-1.0)
	else:
		_part(face,head,s,lean+breath*0.006)
	if id=="barlow" and fmod(clock,3.7)>3.56:
		_part("blink",head+Vector2(68,19).rotated(lean)*s,s,lean)
	if actor is Troop:
		var troop := actor as Troop
		if troop.data.has_shield:
			_part("shield",chest+Vector2(41*dir,39)*s,s)
		if troop.is_alive():
			var width := clampf(220*s,32,86)
			_place("blue" if blue else "green",head-Vector2(width/2,116*s+7),Vector2(width*troop.health.health/troop.health.max_health,6))
	if m.is_speaking() and m._bubble != null:
		speech.append([head-Vector2(0,110*s+55),m._bubble.text,team])

# Derive effects from simulation signals. Keep all paths deterministic so
# drawing extra frames cannot affect the match's random number sequence.
func _cover_hit(block: CoverBlock) -> void:
	var left := roundi(block.height()/block.row_height)
	var old: int = rows_before.get(block,CoverBlock.ROWS)
	rows_before[block]=left
	if left<old:
		breaks.append([block.global_position+Vector3.UP*block.height(),clock,left==0])

func _fragments() -> void:
	for entry in breaks:
		var anchor: Vector3=entry[0]
		var z := distance_z(anchor)
		if z<0.6:
			continue
		var age: float=clock-entry[1]
		var size := clampf(focal/z,40,205)
		var center := project(anchor)
		var power := 1.0 if entry[2] else 0.63
		var fade := 1.0-smoothstep(0.21,0.67,age)
		# Only a final row collapse creates the blast. All effects are cosmetic.
		if entry[2]:
			if age<0.21:
				var intensity:=sin(PI*age/0.21)
				_part("flare",center+Vector2.UP*size*0.41,intensity*size*0.011,age*1.8)
			for i in 4:
				var u:=age-0.052*i
				if u<=0.0:
					continue
				var plume:=Vector2((i-1.5)*(0.23+u),-0.04-u*(1.3+0.17*i))
				_part("smoulder",center+plume*size,0.009*size*sqrt(u)*fade,i*0.23)
			for i in 6:
				var dir:=Vector2.from_angle(-0.2-0.54*i)
				var pos:=center+dir*size*(0.27+age*3.7)+Vector2.DOWN*size*4.1*age*age
				if pos.y<center.y:
					_place("hot",pos,Vector2(0.16,0.037)*size*fade,dir.angle()+age*7)
		for j in 3:
			var at := center+Vector2((j-1)*(0.48+age*0.7),-0.12-age*(0.62 if j==1 else 0.32))*size
			var radius := size*(0.47+age*1.58)*power*fade
			_place("dust",at,Vector2(radius*1.5,radius),0.13*(j-1))
		for i in 10:
			var velocity := Vector2((i-4.5)*0.78,-2.4-sin(2.8*i)*1.64)
			var path := (velocity*age+Vector2.DOWN*7.3*age*age)*power
			if path.y<0.19:
				_part("chip",center+path*size,0.0032*size*fade*power,age*(7+i*0.75)+i)
	if match_state.player.is_zoomed():
		return
	for shell in casings:
		var age: float=clock-shell[0]
		var k := canvas.y/900.0
		var speed: float=shell[2]
		var offset := Vector2((285+speed*71)*age,age*(-485+speed*125+1130*age))*k
		_part("brass",shell[1]*canvas+offset,k*0.74*(1.0-smoothstep(0.49,0.65,age)),age*16.0+speed)

func _fx() -> void:
	_fragments()
	for t in streaks:
		if distance_z(t[1]) <= 0.1:
			continue
		var end := project(t[1])
		var start := muzzle if t[3] else project(t[0])
		var d := end-start
		var life: float = t[5]
		if not t[3] and life>0.078 and distance_z(t[0])>0.3:
			_part("spark",start,0.22,d.angle())
		if life>0.065 and not (t[3] and match_state.player.is_zoomed() and match_state.player.current_weapon().data.scoped):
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
