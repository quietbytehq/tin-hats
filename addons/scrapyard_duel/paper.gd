extends RefCounted
## Shared hand-lettering, rosettes and screen-print patterns. All measurements
## are on a 1600 x 900 page and scale together with the game canvas.
const DARK := Color("121533")
const CREAM := Color("fffae2")
const GOLD := Color("ffcf35")
const LEAF := Color("b9ed24")
const BLUE := Color("39e1ff")
var ink: CanvasItem
var title := FontVariation.new()
var body := FontVariation.new()

func _init(target: CanvasItem) -> void:
	ink = target
	for f: FontVariation in [title,body]:
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 1.4 if f==title else 0.65
		f.variation_transform = Transform2D(Vector2(0.83,0),Vector2(-0.17,1),Vector2.ZERO) if f==title else Transform2D.IDENTITY
	title.spacing_glyph = -1

func block(x: float,y: float,w: float,h: float,c: Color,skew := 0.0) -> void:
	# Subpixel remnants of an exhausted bar can round to identical vertices.
	if w<0.1 or h<0.1:
		return
	ink.draw_colored_polygon(PackedVector2Array([Vector2(x+skew,y),Vector2(x+w+skew,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)

func word(txt: String, x: float, y: float, size: int, color := CREAM, align := 0, stroke := 0, heavy := true) -> void:
	var f := title if heavy else body
	var p := Vector2(x,y)
	p.x -= f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5*align
	if stroke>0:
		ink.draw_string_outline(f,p+Vector2(0,stroke*0.7),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,DARK)
		ink.draw_string_outline(f,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,DARK)
	ink.draw_string(f,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func star(center: Vector2, radius: float, color: Color, points := 16, inner := 0.7, angle := 0.0) -> void:
	var outline := PackedVector2Array()
	for i in 2*points:
		var dir := Vector2.from_angle(i*PI/points+angle)
		outline.append(center+dir*radius*(inner if i%2 else 1.0))
	ink.draw_colored_polygon(outline,color)

func burst(center: Vector2, radius: float, color: Color) -> void:
	for i in 26:
		var a := i*TAU/26.0
		ink.draw_colored_polygon(PackedVector2Array([center,center+Vector2.from_angle(a)*radius,center+Vector2.from_angle(a+0.105)*radius]),color)

func dots(x: int,y: int,n: int,rows: int,pitch: int,color: Color) -> void:
	for j in rows:
		for i in n:
			var point := Vector2(x+(i+(j%2)*0.5)*pitch,y+j*pitch)
			ink.draw_circle(point,pitch*0.36*(1.0-float(j)/rows),color)

func stripes(x: int,y: int,n: int,h: int,col: Color) -> void:
	for i in n:
		block(x+i*26,y,14,h,col,h*0.62)
