extends Control
const Town = preload("res://scripts/town.gd")
const BODY = preload("res://art/town.ttf")
const BRUSH = preload("res://art/brush.ttf")
const GLOW = preload("res://art/glow.png")
const SHADE = preload("res://art/shade.png")
const FULL = Rect2(0,0,1600,900)
const CREAM = Color("fff1cd")
const HONEY = Color("ffcf7f")
const GOLD = Color("d8a46b")
const MINT = Color("8aedd4")
const RED = Color("fc845d")
const CLOUD = Color("b1c6c7")
const INK = Color("0a1926")
const NIGHT = Color("091926f4")
const STAMP = Color("c83e2c")
const ROLES = [RED,MINT,HONEY]
var game
var buttons = []
var over = ""
var t = 0.0
var boxes = {}

static func V(x: float,y: float) -> Vector2:
	return Vector2(x,y)

static func C(value,alpha=null) -> Color:
	return Color(value) if alpha==null else Color(value,alpha)

static func R(x,y,w=null,h=null) -> Rect2:
	return Rect2(x,y) if w==null else Rect2(x,y,w,h)

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(1600,900)

func button_at(pos: Vector2) -> String:
	for i in range(buttons.size()-1,-1,-1):
		var b = buttons[i]
		if b[0].has_point(pos):return b[1]
	return ""

func label(s: String,x: float,y: float,px: int,col=CREAM,align=0,font=BODY,shadow=0):
	var width = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x if align else 0.0
	var at = V(round(x-width*align*.5),round(y+(font.get_ascent(px)-font.get_descent(px))*.5))
	if shadow:
		draw_string_outline(font,at+V(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,shadow,Color("050f1dbe"))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func panel(r: Rect2,fill: Color,edge=Color.TRANSPARENT,radius=12,thick=1):
	var key = [fill.to_rgba32(),edge.to_rgba32(),radius,thick]
	if not boxes.has(key):
		var sb = StyleBoxFlat.new()
		sb.bg_color=fill
		sb.set_corner_radius_all(radius)
		if edge.a>0:
			sb.border_color=edge
			sb.set_border_width_all(thick)
		if boxes.size()>420:boxes.clear()
		boxes[key]=sb
	draw_style_box(boxes[key],r)

func glow(p: Vector2,r: float,c: Color):
	draw_texture_rect(GLOW,R(p-V(r,r),V(2*r,2*r)),false,c)

func line(a: Vector2,b: Vector2,col: Color,w=1.0):
	draw_line(a,b,col,w,true)

func poly(points: Array,col: Color):
	draw_colored_polygon(PackedVector2Array(points),col)

func diamond(p: Vector2,r: float,col: Color,scale_y=1.0):
	var a=V(r,0.)
	var b=V(0.,r*scale_y)
	poly([p-a,p-b,p+a,p+b],col)

func rule(y: float,x: float,width: float,col=GOLD):
	line(V(x,y),V(x+width,y),C(col,.66),1.25)
	diamond(V(x,y),3,col)
	diamond(V(x+width,y),3,col)

func bar(r: Rect2,portion: float,color: Color):
	panel(r,C("f3ecce27"),Color.TRANSPARENT,int(r.size.y*.5))
	var width = clampf(portion,0.,1.)*r.size.x
	if width>1.:
		panel(R(r.position,V(width,r.size.y)),color,Color.TRANSPARENT,int(minf(width,r.size.y)*.5))

func action(r: Rect2,id: String,text: String,style=0,px=23):
	var hot = over==id
	var fill = [C("122e3d"),C("bb422a"),C("eec182"),C("10524e"),C("111f2d")][style]
	var edge = [C("668283"),C("ffa879"),C("ffe4ab"),C("77c5ad"),C("43515b")][style]
	if hot:
		fill=fill.lightened(.145)
		edge=CREAM
	panel(r,fill,edge,10,2 if hot or style==1 else 1)
	if style in [1,2]:
		panel(r.grow(-5),Color.TRANSPARENT,C(edge,.44),6)
		for k in [-1,1]:
			diamond(r.get_center()+V(k*(r.size.x*.5-20),0),3.3,edge,1.5)
	label(text,r.get_center().x,r.get_center().y,px,INK if style==2 else (CLOUD if style==4 else CREAM),1)
	buttons.append([r,id])

func icon(p: Vector2,role: int,r: float,col: Color):
	draw_set_transform(p,0,Vector2.ONE*r/20.)
	if role==0:
		line(V(0,-22),V(0,-14),col,2.3)
		for y in [-14,14]:
			line(V(-8,y),V(8,y),col,3.)
		for k in [1.,.52]:
			var ring=PackedVector2Array()
			for j in 33:
				ring.append(V(cos(j*PI/16.)*15*k,sin(j*PI/16.)*13))
			draw_polyline(ring,col,1.9,true)
		line(V(-14,0),V(14,0),col,1.6)
		line(V(0,14),V(0,20),col,2)
		diamond(V(0,21),2.4,col,1.25)
	elif role==1:
		line(V(-2,-18),V(-2,10),col,2.)
		poly([V(1,-17),V(11,-9),V(15,2),V(1,5)],col)
		poly([V(-5,-12),V(-15,4),V(-5,4)],C(col,.8))
		poly([V(-21,7),V(20,7),V(13,13),V(-12,13)],col)
		for i in 3:
			draw_arc(V(-14+14*i,13),8,.6,2.54,10,col,1.6,true)
	elif role==2:
		for i in 9:
			var a = -.99+i*.2475
			var v = Vector2.UP.rotated(a)
			var k = v.orthogonal()*2.85
			var tip = V(0,12)+v*28
			poly([V(0,13)+v*4,tip-k,tip+v*1.7,tip+k],col)
		draw_circle(V(0,12),2.4,col)
		line(V(0,13),V(4,19),col,2)
	elif role==3:
		for i in 10:
			var d = Vector2.UP.rotated(i*TAU/10.)
			line(d*5,d*(14 if i%2 else 19),col,2)
			draw_circle(d*(18 if i%2 else 22),1.6,col)
		diamond(Vector2.ZERO,4,col)
	elif role==4:
		for k in 3:
			var d = V(k*10-10,-5+sin(k*2.)*6)
			draw_circle(d,4,col)
			if k!=0: line(d,V(k*10-20,-5+sin((k-1)*2.)*6),col,1.8)
		draw_arc(V(0,-1),19,.33,2.84,22,col,2,true)
	else:
		for i in [-1,0,1]:line(V(-12,9*i),V(12,9*i),col,2.8)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func seal(p: Vector2,s: String,r=18):
	var rect=R(p-V(r,1.36*r),V(r*2,r*2.72))
	panel(rect,STAMP,Color("fd9670"),4)
	panel(rect.grow(-3),Color.TRANSPARENT,C("ef9a78"),2)
	label(s.left(1),p.x,p.y-.54*r,int(1.16*r),CREAM,1,BRUSH)
	label(s.right(1),p.x,p.y+.51*r,int(1.16*r),CREAM,1,BRUSH)

func mist(p: Vector2,side: Vector2,from: Color,to: Color):
	var vertical = side.y!=0
	var dx = V(1600 if vertical else side.x,0)
	var dy = V(0,side.y if vertical else 900)
	draw_polygon(PackedVector2Array([p,p+dx,p+dx+dy,p+dy]),PackedColorArray([from,from if vertical else to,to,to if vertical else from]))
