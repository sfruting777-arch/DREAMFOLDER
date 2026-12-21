extends Control
# Original Dreamfolder interaction seal. No external art or font assets.
var available := false
var reveal := 0.0
var age := 0.0
var gravity_mode := false
var gravity_to_light := true
const GOLD := Color("#e8b96c")
const LIGHT := Color("#ffe2a2")
const DIM := Color("#a77b3b")
const CENTER := Vector2(110,110)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func set_available(value: bool) -> void:
	available = value
	if value:
		visible = true

func _process(delta: float) -> void:
	if not visible:
		return
	age += delta
	reveal = move_toward(reveal,1.0 if available else 0.0,delta*3.8)
	if reveal <= 0.0 and not available:
		visible = false
		return
	modulate.a = smoothstep(0.0,1.0,reveal)
	queue_redraw()

func path(points: Array, color: Color, width: float = 1.5, glow: bool = false) -> void:
	var line := PackedVector2Array()
	for p in points:
		line.append(p)
	if glow:
		draw_polyline(line,Color(GOLD,0.14),width+5.0,true)
	draw_polyline(line,color,width,true)

func ring(center: Vector2, radius: float, color: Color, width: float = 1.2) -> void:
	draw_arc(center,radius,0.0,TAU,96,color,width,true)

func diamond(center: Vector2, radius: float, color: Color, width: float = 1.5) -> void:
	path([center+Vector2(0,-radius),center+Vector2(radius,0),center+Vector2(0,radius),center+Vector2(-radius,0),center+Vector2(0,-radius)],color,width)

func symbol(center: Vector2, kind: int) -> void:
	draw_circle(center,17.7,Color(0.035,0.035,0.055,0.80))
	ring(center,17.0,GOLD,1.5)
	ring(center,13.9,Color(GOLD,0.47),0.75)
	if kind==0:
		diamond(center,3.1,LIGHT)
		path([center+Vector2(0,-3),center+Vector2(0,-10),center+Vector2(-3,-6.8)],LIGHT,1.5)
		path([center+Vector2(0,-10),center+Vector2(3,-6.8)],LIGHT,1.5)
		path([center+Vector2(0,3),center+Vector2(0,10),center+Vector2(-3,6.8)],LIGHT,1.5)
		path([center+Vector2(0,10),center+Vector2(3,6.8)],LIGHT,1.5)
		path([center+Vector2(-9,0),center+Vector2(-3,0)],LIGHT)
		path([center+Vector2(3,0),center+Vector2(9,0)],LIGHT)
	elif kind==1:
		path([center+Vector2(-7,-9),center+Vector2(7,-9)],LIGHT)
		path([center+Vector2(-7,9),center+Vector2(7,9)],LIGHT)
		path([center+Vector2(-5.8,-8),center+Vector2(-4.3,-4.3),center,center+Vector2(4.3,4.3),center+Vector2(5.8,8)],LIGHT,1.5)
		path([center+Vector2(5.8,-8),center+Vector2(4.3,-4.3),center,center+Vector2(-4.3,4.3),center+Vector2(-5.8,8)],LIGHT,1.5)
	elif kind==2:
		for radius in [10.0,6.3,2.8]:
			diamond(center,radius,LIGHT,1.25)
	else:
		var line: Array = []
		for i in range(57):
			var a := TAU*float(i)/56.0
			line.append(center+Vector2(10.0*sin(a),4.8*sin(a*2.0)))
		path(line,LIGHT,1.6)

func curve(points: Array, color: Color, width: float = 1.8, mirrored: bool = false) -> void:
	var line := PackedVector2Array()
	# Smooth symbolic, calligraphic contours, not a traced photograph.
	for i in range(points.size()-1):
		var p0: Vector2 = points[maxi(i-1,0)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[i+1]
		var p3: Vector2 = points[mini(i+2,points.size()-1)]
		for j in range(6):
			var t := float(j)/6.0
			var p: Vector2 = 0.5*((2.0*p1)+(-p0+p2)*t+(2.0*p0-5.0*p1+4.0*p2-p3)*t*t+(-p0+3.0*p1-3.0*p2+p3)*t*t*t)
			line.append(Vector2(220-p.x,p.y) if mirrored else p)
	var end: Vector2 = points[-1]
	line.append(Vector2(220-end.x,end.y) if mirrored else end)
	draw_polyline(line,Color(GOLD,0.11),width+3.0,true)
	draw_polyline(line,color,width,true)

func hand(mirrored: bool) -> void:
	# Two open hands, supporting the levitating slab from underneath.
	var contour := [Vector2(90,167),Vector2(87,153),Vector2(76,143),Vector2(62,128),Vector2(56,115),Vector2(55,101),Vector2(58,95),Vector2(62,98),Vector2(64,111),Vector2(69,119),Vector2(73,119),Vector2(70,104),Vector2(70,92),Vector2(74,89),Vector2(78,94),Vector2(79,106),Vector2(84,115),Vector2(88,119),Vector2(93,116),Vector2(92,107),Vector2(97,104),Vector2(102,111),Vector2(104,124),Vector2(100,134),Vector2(101,150),Vector2(104,166)]
	curve(contour,LIGHT,1.85,mirrored)
	curve([Vector2(90,151),Vector2(91,140),Vector2(84,130),Vector2(76,125),Vector2(73,119)],GOLD,1.15,mirrored)
	curve([Vector2(92,124),Vector2(97,126),Vector2(100,124)],GOLD,1.0,mirrored)
	curve([Vector2(89,160),Vector2(96,158),Vector2(103,160)],LIGHT,1.3,mirrored)
	curve([Vector2(89,166),Vector2(96,165),Vector2(104,166)],GOLD,1.4,mirrored)

# Original dual-world sigil: a sun and crescent held in an orbital exchange.
# Color emphasizes the destination, and two opposed arrows show inversion.
func gravity_arrow(start: float, finish: float, tint: Color) -> void:
	var points: Array=[]
	for i in range(33):
		var a:=lerpf(start,finish,float(i)/32.0)
		points.append(CENTER+Vector2(cos(a)*67.0,sin(a)*67.0))
	path(points,Color(tint,0.20),7.0)
	path(points,tint,2.4)
	var end: Vector2=points[-1]
	var tangent: Vector2=(end-points[-2]).normalized()
	var side:=Vector2(-tangent.y,tangent.x)
	path([end-tangent*11.0+side*6.0,end,end-tangent*11.0-side*6.0],tint,2.4)

func draw_gravity_seal() -> void:
	var cyan:=Color("#62dbfa")
	var sun:=Color("#ffce78")
	var focus:=sun if gravity_to_light else cyan
	var breath:=0.78+0.22*sin(age*2.6)
	draw_circle(CENTER,100,Color(0.012,0.026,0.047,0.91))
	for r in [96.0,91.0]:
		ring(CENTER,r,Color(focus,0.20*breath),4.5)
	draw_arc(CENTER,94,-PI,0.0,70,sun,1.8,true)
	draw_arc(CENTER,94,0.0,PI,70,cyan,1.8,true)
	ring(CENTER,86,Color("#97b5c4"),0.8)
	for i in range(16):
		var a:=TAU*float(i)/16.0
		var dir:=Vector2(cos(a),sin(a))
		var c:=sun if dir.y<0 else cyan
		path([CENTER+dir*80,CENTER+dir*(84.0 if i%2==0 else 82.0)],Color(c,0.8),1.3)
	for i in range(4):
		var a:=age*0.35+TAU*float(i)/4.0
		var p:=CENTER+Vector2(cos(a),sin(a))*101.0
		diamond(p,2.8,Color(focus,0.8*breath),1.2)
	# Golden ascending sun above, cool crescent below.
	var up:=CENTER+Vector2(0,-35)
	var down:=CENTER+Vector2(0,35)
	draw_circle(up,22,Color(sun,0.07 if not gravity_to_light else 0.19))
	draw_circle(down,22,Color(cyan,0.07 if gravity_to_light else 0.19))
	ring(up,19,sun,1.8)
	ring(up,12.5,Color(sun,0.72),1.0)
	draw_circle(up,6.0,sun)
	for i in range(8):
		var a:=TAU*float(i)/8.0
		var dir:=Vector2(cos(a),sin(a))
		path([up+dir*8.5,up+dir*11.0],sun,1.25)
	ring(down,19,cyan,1.8)
	draw_arc(down,12.0,-PI*0.39,PI*1.30,48,cyan,2.0,true)
	draw_arc(down+Vector2(4.5,-3.0),9.0,PI*0.53,PI*1.62,36,cyan,1.5,true)
	diamond(down+Vector2(7,-4),2.8,cyan,1.0)
	gravity_arrow(-PI*0.40,PI*0.40,cyan if not gravity_to_light else Color(cyan,0.65))
	gravity_arrow(PI*0.60,PI*1.40,sun if gravity_to_light else Color(sun,0.65))
	diamond(CENTER,12.0,focus,2.0)
	diamond(CENTER,5.0,Color("#fff6d7"),1.4)
	path([CENTER+Vector2(-34,0),CENTER+Vector2(-13,0)],Color(focus,0.75),1.15)
	path([CENTER+Vector2(13,0),CENTER+Vector2(34,0)],Color(focus,0.75),1.15)

func _draw() -> void:
	if gravity_mode:
		draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*(minf(size.x,size.y)/220.0))
		draw_gravity_seal()
		return
	var breath := 0.88+0.12*sin(age*2.5)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*(minf(size.x,size.y)/220.0))
	# Soft isolated contrast against bright sunlight or a dark sky.
	for i in range(9):
		draw_circle(CENTER,104.0-float(i)*3.0,Color(0.024,0.032,0.044,0.045+0.009*i))
	for radius in [92.0,94.0,97.0]:
		ring(CENTER,radius,Color(GOLD,0.09*breath),3.0)
	ring(CENTER,92,GOLD,1.45)
	ring(CENTER,85,Color(GOLD,0.64),1.05)
	ring(CENTER,67,Color(DIM,0.70),1.0)
	# Three sparse orbit lines and four medallions, with star-like nodes.
	for i in range(60):
		var a := TAU*float(i)/60.0+age*0.075
		var dir := Vector2(cos(a),sin(a))
		draw_circle(CENTER+dir*100.0,1.1 if i%5 else 1.9,Color(LIGHT,0.64*breath),true)
	for i in range(8):
		var a := PI/8.0+TAU*float(i)/8.0
		var dir := Vector2(cos(a),sin(a))
		var p := CENTER+dir*78.0
		diamond(p,3.3,Color(GOLD,0.82),1.15)
	for i in range(4):
		var a := PI/4.0+i*PI/2.0
		var start := CENTER+Vector2(cos(a),sin(a))*65.0
		var end := CENTER+Vector2(cos(a),sin(a))*80.0
		path([start,end],Color(DIM,0.65),1.05)
	# A suspended folded plane, and the upward direction of the spell.
	var lift := sin(age*2.0)*2.2
	var c := Vector2(110,84+lift)
	path([c+Vector2(-26,0),c+Vector2(0,-17),c+Vector2(26,0),c+Vector2(0,15),c+Vector2(-26,0)],LIGHT,2.0,true)
	path([c+Vector2(-26,0),c+Vector2(-26,5),c+Vector2(0,20),c+Vector2(26,5),c+Vector2(26,0)],GOLD,1.6)
	path([c+Vector2(-26,0),c+Vector2(26,0)],GOLD,1.2)
	diamond(c,7.0,LIGHT,1.4)
	path([Vector2(110,61),Vector2(110,48),Vector2(105,54)],LIGHT,1.7,true)
	path([Vector2(110,48),Vector2(115,54)],LIGHT,1.7)
	hand(false)
	hand(true)
	symbol(Vector2(110,22),0)
	symbol(Vector2(198,110),1)
	symbol(Vector2(110,198),3)
	symbol(Vector2(22,110),2)
