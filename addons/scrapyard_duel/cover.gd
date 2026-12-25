extends Control
## Title page. Scene selection and all input stay with the existing menu.
const P = preload("paper.gd")
const Album = preload("album.gd")
var album := Album.new()
var p := P.new(self)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _draw() -> void:
	var k := minf(size.x/1600.0,size.y/900.0)
	var origin := (size-Vector2(1600,900)*k)*0.5
	draw_rect(Rect2(Vector2.ZERO,size),P.DARK)
	draw_set_transform(origin,0,Vector2.ONE*k)
	p.block(0,0,1600,900,Color("1753ce"))
	p.block(-400,0,1050,900,Color("008764"),300)
	p.burst(Vector2(289,514),806,Color("a5ee234e"))
	p.burst(Vector2(1354,507),775,Color("1eecff54"))
	p.dots(0,0,95,23,17,Color("0a103545"))
	p.block(625,0,32,900,P.DARK,300)
	p.block(636,0,8,900,P.CREAM,300)
	p.star(Vector2(274,552),456,P.DARK,23,0.72,0.09)
	p.star(Vector2(274,552),438,P.LEAF,23,0.72,0.09)
	p.star(Vector2(1335,577),455,P.DARK,22,0.76)
	p.star(Vector2(1335,577),436,P.BLUE,22,0.76)
	album.cut(self,"barlow",Vector2(242,546),844,9)
	draw_set_transform(origin+Vector2(1600*k,0),0,Vector2(-k,k))
	album.cut(self,"grumble",Vector2(225,572),843,9)
	draw_set_transform(origin,0,Vector2.ONE*k)
	p.star(Vector2(800,210),288,P.DARK,18,0.64)
	p.star(Vector2(800,210),267,Color("ed4426"),18,0.64)
	p.star(Vector2(800,210),219,P.GOLD,18,0.64)
	p.block(362,108,845,209,P.DARK,52)
	p.block(376,119,819,185,P.CREAM,48)
	p.block(384,124,802,174,P.DARK,46)
	p.word("TIN",590,269,172,P.CREAM,1,7)
	p.word("HATS",956,269,172,P.GOLD,1,7)
	p.block(577,296,426,56,Color("fc5736"),19)
	p.word("GREEN  vs  BLUE",800,337,37,P.CREAM,1,3)
	for i in 3:
		var y := 427+i*114
		var col := P.GOLD if i==0 else P.CREAM
		p.block(523,y+7,525,90,P.DARK,24)
		p.block(524,y,525,87,P.DARK,24)
		p.block(531,y+6,511,75,col,21)
		p.block(539,y+11,70,65,P.DARK,18)
		p.word(["3","2","1"][i],584,y+60,46,col,1)
		p.word(["SCRAPYARD BAY","COMMANDER DUEL","TRAINING GROUND"][i],831,y+58,38,P.DARK,1)
	p.block(0,829,1600,71,P.DARK)
	p.block(0,825,1600,5,P.GOLD)
	p.word("ESC   QUIT",46,872,22)
	p.word("QUIETBYTE",800,875,28,P.GOLD,1)
	p.word("PLAYTEST   "+str(ProjectSettings.get_setting("application/config/version")),1554,872,22,P.CREAM,2)
