extends RefCounted
## Read-only collection. Navigating the book never changes the active duel.
const Roster = preload("roster.gd")
const P = preload("paper.gd")
const Album = preload("album.gd")
const ROW_Y := [[49,519],[54,529],[54,537],[53,527]]
const CENTER_X := [
	[247,758,1275,257,771,1270],
	[255,759,1271,250,749,1274],
	[251,748,1260,249,756,1253],
	[259,769,1282,245,744,1282]
]
var page := -1

func handle(event: InputEvent) -> bool:
	if page<0:
		if not event.is_action_pressed(&"reload"):
			return false
		page=0
	elif event.is_action_pressed(&"cover_left"):
		page=posmod(page-1,4)
	elif event.is_action_pressed(&"cover_right"):
		page=(page+1)%4
	elif event.is_action_pressed(&"reload") or event.is_action_pressed(&"back") or event.is_action_pressed(&"pause") or event.is_action_pressed(&"confirm"):
		page=-1
	return true

func portrait_index(slot: int) -> int:
	return 12*(page%2)+6*int(page/2)+slot

func region(slot: int) -> Rect2:
	return Rect2(CENTER_X[page][slot]-218,ROW_Y[page][int(slot/3)],436,307)

func draw(node: CanvasItem,p: P,book: Album,pad: bool) -> void:
	var blue := page%2==1
	var accent := P.BLUE if blue else P.LEAF
	p.block(-1600,-900,4800,2700,P.DARK)
	p.block(0,98,1600,721,Color("1349ae") if blue else Color("00835a"))
	p.burst(Vector2(800,456),948,Color("ffffff11"))
	p.dots(0,110,100,32,16,Color("16163545"))
	p.block(0,0,1600,98,P.DARK)
	p.block(0,94,1600,5,accent)
	p.word("BLUE FORCE" if blue else "GREEN FORCE",76,65,36,accent)
	p.word("THE ROSTER",800,71,62,P.CREAM,1)
	p.word("PAGE   %02d  /  04" % (page+1),1520,64,28,P.GOLD,2)
	for i in 6:
		var x := 79+(i%3)*494
		var y := 124+int(i/3)*346
		var idx := portrait_index(i)
		var info := Roster.portrait((Roster.GREEN+Roster.BLUE)[idx])
		var tex: Texture2D = book.sheets[Album.PAGE_TEXTURE[info.sheet-1]]
		p.block(x-7,y-6,450,329,P.DARK)
		node.draw_texture_rect_region(tex,Rect2(x,y,436,307),region(i))
		p.block(x-12,y+264,449,56,P.DARK,20)
		p.block(x-12,y+264,69,56,accent,20)
		p.word("%02d" % (idx+1),x+32,y+304,30,P.DARK,1)
		p.word(Roster.NAMES[idx].to_upper(),x+238,y+305,37,P.CREAM,1)
		if idx<4 or (idx>=12 and idx<15):
			p.block(x+299,y+6,123,29,P.GOLD,8)
			p.word("OPPONENT" if blue else "PLAYABLE",x+364,y+27,16,P.DARK,1)
	p.block(0,818,1600,82,P.DARK)
	p.block(0,818,1600,5,accent)
	p.word("B   BACK" if pad else "Q   BACK",76,870,24)
	for i in 4:
		p.block(691+i*57,853,45,10,P.GOLD if page==i else Color("475579"),5)
	p.word("LB / RB    TURN PAGE" if pad else "A / D    TURN PAGE",1520,870,24,P.GOLD,2)
