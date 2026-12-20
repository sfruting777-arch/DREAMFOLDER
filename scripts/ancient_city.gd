extends Node3D
# Distant decorative architecture. All pieces are batched by geometry type;
# no collisions; shared stone mesh, sunset shadows and a few moving relics.
const CITY_SHADER = preload("res://shaders/ancient_city.gdshader")
const BOX := 0
const OCTAGON := 1
const TAPER := 2
const PYRAMID := 3
const RING := 4
const ORB := 5
const ENERGY_SHADER = preload("res://shaders/ancient_energy.gdshader")
const STONE := Color("#906644")
const IVORY := Color("#b19372")
const SAND := Color("#76563d")
const DARK := Color("#422e24")
const GOLD := Color("#b68642")
var batches: Dictionary = {}
var group := Transform3D.IDENTITY
var shade := Color.WHITE
var motion_groups: Array = []
var moving: Array = []
var elapsed := 0.0
var energy_paths: Array = []

func float_group(center: Vector3, amplitude: float = 0.48, spin: float = 0.045, axis := Vector3.UP) -> int:
	motion_groups.append([group * center, amplitude, spin, float(motion_groups.size()) * 1.73, (group.basis * axis).normalized()])
	return motion_groups.size()

func _process(delta: float) -> void:
	elapsed += delta
	var poses: Array = []
	for data in motion_groups:
		var phase: float = data[3]
		var r := Basis(data[4], elapsed * float(data[2]))
		var lift := Vector3.UP * float(data[1]) * (sin(elapsed * 0.40 + phase) - sin(phase))
		var pivot: Vector3 = data[0]
		poses.append(Transform3D(r, pivot + lift - r * pivot))
	for item in moving:
		var mm: MultiMesh = item[0]
		mm.set_instance_transform(item[1], poses[item[3]-1] * item[2])


func _ready() -> void:
	# Deliberate skyline: the central path and future gate remain clear.
	site(Vector3(39,-15,-82), -12, 0.90, 0, 0)
	site(Vector3(77,-15,-105), 12, 1.15, 1, 1)
	site(Vector3(112,-18,-82), -23, 0.82, 2, 0)
	site(Vector3(26,-16,-143), 9, 0.80, 3, 2)
	site(Vector3(63,-20,-163), -14, 1.15, 2, 2)
	site(Vector3(117,-19,-155), 22, 1.15, 4, 1)
	site(Vector3(154,-20,-190), -13, 0.95, 0, 2)
	site(Vector3(88,-20,-252), -15, 1.0, 5, 0)
	site(Vector3(8,-21,-254), -10, 0.82, 1, 2)
	site(Vector3(-33,-16,-106), 24, 0.80, 2, 1)
	site(Vector3(-68,-17,-139), -14, 1.04, 0, 0)
	site(Vector3(-110,-19,-105), 8, 0.85, 3, 2)
	site(Vector3(-118,-20,-182), 17, 1.10, 1, 2)
	site(Vector3(-62,-21,-224), -20, 1.20, 4, 1)
	site(Vector3(-18,-22,-278), 5, 0.91, 4, 2)
	flush_batches()
	build_energy()

func site(pos: Vector3, heading: float, scale_factor: float, style: int, tint: int) -> void:
	group = Transform3D(Basis(Vector3.UP, deg_to_rad(heading)).scaled(Vector3.ONE * scale_factor), pos)
	shade = [Color.WHITE, Color("#e9d9bb"), Color("#dfc6a8")][tint]
	match style:
		0: temple()
		1: orbit_sanctuary()
		2: gravity_archive()
		3: suspended_temple()
		4: twin_arches()
		5: chronosphere()

func piece(kind: int, p: Vector3, size: Vector3, color: Color, finish := 0.0, rotation := Basis.IDENTITY, motion := 0) -> void:
	if not batches.has(kind):
		batches[kind] = []
	var tint := color if finish > 0.75 else Color(color.r * shade.r, color.g * shade.g, color.b * shade.b)
	batches[kind].append([group * Transform3D(rotation.scaled_local(size), p), tint, finish, motion])

func box(p: Vector3, size: Vector3, color: Color = STONE, finish := 0.0) -> void:
	piece(BOX, p, size, color, finish)

func gold(p: Vector3, size: Vector3) -> void:
	box(p, size, GOLD, 1.0)

func slab(y: float, width: float, depth: float, thickness: float) -> void:
	box(Vector3(0,y,0),Vector3(width,thickness,depth),STONE)
	box(Vector3(0,y+thickness*0.43,0),Vector3(width+0.65,0.32,depth+0.65),IVORY)
	gold(Vector3(0,y+thickness*0.28,depth*0.5+0.1),Vector3(width*0.95,0.17,0.14))
	gold(Vector3(0,y+thickness*0.28,-depth*0.5-0.1),Vector3(width*0.95,0.17,0.14))

func column(p: Vector3, height: float, width: float) -> void:
	box(p+Vector3(0,0.4,0),Vector3(width*1.55,0.8,width*1.55),SAND)
	piece(OCTAGON,p+Vector3(0,height*0.5,0),Vector3(width,height,width),IVORY)
	box(p+Vector3(0,height-0.3,0),Vector3(width*1.38,0.65,width*1.38),SAND)
	piece(OCTAGON,p+Vector3(0,height-0.83,0),Vector3(width*1.12,0.21,width*1.12),GOLD,1.0)

func obelisk(p: Vector3, height: float, width: float) -> void:
	# Blunt stepped stone pylons, no pointed launch-like silhouettes.
	var h := height * 0.68
	box(p+Vector3(0,0.7,0),Vector3(width*1.75,1.4,width*1.75),SAND)
	box(p+Vector3(0,h*0.5+0.8,0),Vector3(width*1.20,h,width*1.20),STONE,0.35)
	box(p+Vector3(0,h+0.8,0),Vector3(width*1.65,0.9,width*1.65),SAND)
	box(p+Vector3(0,h+1.45,0),Vector3(width*1.32,0.48,width*1.32),IVORY)
	box(p+Vector3(0,h*0.5+0.8,width*0.61),Vector3(width*0.50,h*0.72,0.19),DARK,0.5)
	piece(BOX,p+Vector3(0,h*0.5+0.8,width*0.73),Vector3(width*0.44,h*0.67,0.10),STONE,0.66)

func portico(y: float, w: float, d: float, height: float) -> void:
	# A colonnaded open sanctuary, with sky and cloud visible between the columns.
	for x in [-w*0.4,0.0,w*0.4]:
		for z in [-d*0.41,d*0.41]:
			column(Vector3(x,y,z),height,1.65)
	slab(y+height+0.65,w+0.8,d+0.8,1.45)
	slab(y+height+2.0,w*0.80,d*0.80,1.1)
	piece(PYRAMID,Vector3(0,y+height+4.1,0),Vector3(w*0.69,3.2,d*0.69),SAND)
	box(Vector3(0,y+height+5.55,0),Vector3(w*0.22,0.45,d*0.22),IVORY,0.35)

func temple() -> void:
	# Broad stepped sanctuary rising out of the clouds, distinct from a tower.
	for i in range(4):
		slab(2.0+float(i)*2.9,24.0-float(i)*4.3,19.0-float(i)*3.0,2.8)
	portico(12.5,12.0,10.0,10.5)
	obelisk(Vector3(-10.2,3.5,6.8),22.0,2.4)
	obelisk(Vector3(10.2,3.5,6.8),22.0,2.4)
	for i in range(6):
		box(Vector3(0,1.4+float(i)*0.68,11.4-float(i)*0.68),Vector3(5.8,0.7,1.3),IVORY)

func ring_segment(center: Vector3, radius: float, angle: float, width: float, length_factor: float, color: Color, finish := 0.0) -> void:
	var radial := Vector3(cos(angle),sin(angle),0)
	var rot := Basis(Vector3.BACK, angle - PI*0.5)
	piece(BOX,center+radial*radius,Vector3(length_factor,width,2.3 if finish < 0.75 else 0.18),color,finish,rot)

func orbit_sanctuary() -> void:
	# Broken stone orbit: deliberately floating ring blocks, not a portal.
	slab(4,24,15,5)
	for x in [-8.0,8.0]:
		column(Vector3(x,7,0),13.0,4.0)
	var center := Vector3(0,25,0)
	var radius := 11.3
	for i in range(28):
		if i in [5,6,20]:
			continue
		var a := TAU*float(i)/28.0
		ring_segment(center,radius,a,2.2,2.50,IVORY)
		ring_segment(center+Vector3(0,0,1.20),radius,a,0.21,1.8,GOLD,1.0)
		if i%4 == 0:
			piece(BOX,center+Vector3(cos(a)*radius,sin(a)*radius,1.40),Vector3(0.95,0.95,0.25),GOLD,1.0,Basis(Vector3.BACK,PI/4.0))
	# Independent precision-carved ring, turning inside the heavy broken outer orbit.
	var inner := float_group(center,0.17,0.075,Vector3.BACK)
	piece(RING,center,Vector3(16.5,16.5,12.0),STONE,0.56,Basis.IDENTITY,inner)
	for side in [-1.0,1.0]:
		stream(center+Vector3(side*4.2,0,0),center+Vector3(side*7.2,0,0),0.6,0.075,side)
	# A massive rotating stone seal, separate from its broken orbit.
	var m := float_group(center, 0.40, 0.060)
	var rot := Basis(Vector3.RIGHT, PI*0.5)
	piece(OCTAGON,center,Vector3(8.0,3.2,8.0),SAND,0.0,rot,m)
	for side in [-1.0,1.0]:
		piece(OCTAGON,center+Vector3(0,0,side*1.63),Vector3(6.3,0.50,6.3),IVORY,0.0,rot,m)
		piece(BOX,center+Vector3(0,0,side*1.94),Vector3(2.65,2.65,0.25),DARK,0.5,Basis(Vector3.BACK,PI/4.0),m)
		for y in [-1.0,1.0]:
			piece(BOX,center+Vector3(0,y*1.28,side*2.10),Vector3(1.85,0.18,0.15),GOLD,1.0,Basis.IDENTITY,m)
	# Individually suspended fragments, moving slowly under their own weight.
	for p in [Vector3(14,34,0),Vector3(-13.5,18.5,-0.5)]:
		piece(BOX,p,Vector3(2.6,4.4,3.0),SAND,0.0,Basis(Vector3.BACK,-0.35),float_group(p,0.55,-0.031))

func gravity_archive() -> void:
	# Monumental hollow archive, with a levitating sacred stone inside.
	slab(3.0,24,18,5.0)
	slab(6.5,20,15,2.3)
	for side in [-1.0,1.0]:
		var x: float = side*8.25
		box(Vector3(x,17,0),Vector3(5.5,19.5,12.5),STONE,0.35)
		box(Vector3(x,9.0,0),Vector3(7.0,2.2,14.0),SAND)
		box(Vector3(x,25.6,0),Vector3(7.1,1.7,14.1),IVORY)
		for z in [-1.0,1.0]:
			box(Vector3(x,17,z*6.4),Vector3(3.5,14.0,0.75),SAND,0.35)
			box(Vector3(x,17,z*6.84),Vector3(1.8,9.5,0.18),DARK,0.5)
			for y in [13.2,17.0,20.8]:
				piece(BOX,Vector3(x,y,z*6.99),Vector3(1.12,1.12,0.16),GOLD,1.0,Basis(Vector3.BACK,PI/4.0))
	# An elevated annular crown, not a loose rectangular roof block.
	slab(28.0,24.5,16.8,3.3)
	slab(30.1,21.0,14.5,1.2)
	var crown := Vector3(0,35.7,0)
	var cm := float_group(crown,0.40,0.045)
	var horizontal := Basis(Vector3.RIGHT,PI*0.5)
	piece(RING,crown,Vector3(19,19,22),SAND,0.56,horizontal,cm)
	piece(RING,crown,Vector3(13.5,13.5,9),IVORY,0.56,horizontal,cm)
	for side in [-1.0,1.0]:
		stream(Vector3(side*7.4,30.9,0),Vector3(side*8.2,34.9,0),0.85,0.10,float(side))
	var core := Vector3(0,17.4,0)
	var m := float_group(core,0.60,-0.043)
	piece(BOX,core,Vector3(7.1,7.1,7.1),SAND,0.0,Basis.IDENTITY,m)
	for side in [-1.0,1.0]:
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var r := Basis(Vector3.UP,PI/2.0) if axis == Vector3.RIGHT else Basis.IDENTITY
			piece(BOX,core+axis*side*3.60,Vector3(5.1,5.1,0.25),IVORY,0.0,r,m)
			piece(BOX,core+axis*side*3.76,Vector3(3.0,3.0,0.18),DARK,0.5,r*Basis(Vector3.BACK,PI/4.0),m)
			piece(BOX,core+axis*side*3.88,Vector3(1.45,1.45,0.13),GOLD,1.0,r*Basis(Vector3.BACK,PI/4.0),m)

func suspended_temple() -> void:
	# Upper platform with inverted rock layers beneath it, hanging in midair.
	slab(3,15.0,12.0,5.0)
	for x in [-5.0,5.0]:
		column(Vector3(x,5.5,0),13.5,3.0)
	slab(20.2,25,15,2.3)
	piece(PYRAMID,Vector3(0,15.6,0),Vector3(12,7.6,10),SAND,0.0,Basis(Vector3.RIGHT,PI))
	# Its top deliberately offsets from the lower foundation.
	portico(21.3,17.0,11.0,9.2)
	for side in [-1.0,1.0]:
		obelisk(Vector3(side*10.0,21.4,0),12.0,1.9)
	# Detached stair to nowhere.
	for i in range(6):
		box(Vector3(14.3+float(i)*1.65,18.5+float(i)*0.95,0),Vector3(1.5,0.72,5.0),IVORY)
		gold(Vector3(14.3+float(i)*1.65,18.88+float(i)*0.95,2.2),Vector3(1.35,0.10,0.17))

func arch(center: Vector3, radius: float, wide: float) -> void:
	for i in range(15):
		var angle := PI*float(i)/14.0
		ring_segment(center,radius,angle,wide,radius*PI/14.0*1.06,IVORY)
		if i%2 == 0:
			ring_segment(center+Vector3(0,0,1.2),radius,angle,0.18,radius*PI/14.0*0.84,GOLD,1.0)

func twin_arches() -> void:
	slab(2.5,30,12,4.6)
	for x in [-12.0,0.0,12.0]:
		column(Vector3(x,5,0),16.0,3.0)
		box(Vector3(x,21.5,0),Vector3(4.6,1.2,4.0),SAND)
	arch(Vector3(-6,22,0),6,2.0)
	arch(Vector3(6,22,0),6,2.0)
	slab(30.3,29,10,2.1)
	# Bridges between impossible islands, ending abruptly in open sky.
	obelisk(Vector3(-10,31.5,0),10.0,2.2)
	obelisk(Vector3(10,31.5,0),10.0,2.2)
	var center := Vector3(0,37.4,0)
	var m := float_group(center,0.30,0.06,Vector3.BACK)
	piece(RING,center,Vector3(12,12,10),STONE,0.56,Basis(Vector3.UP,0.28),m)
	piece(ORB,center,Vector3(4.5,4.5,4.5),GOLD,0.92)


func chronosphere() -> void:
	# Unique silhouette on the horizon: monumental celestial clock.
	for i in range(4):
		var w := 54.0-float(i)*6.0
		piece(OCTAGON,Vector3(0,3.5+float(i)*4.1,0),Vector3(w,4.2,w*0.78),SAND,0.35)
		piece(OCTAGON,Vector3(0,5.65+float(i)*4.1,0),Vector3(w+0.5,0.25,w*0.78+0.5),GOLD,0.96)
	# Four enormous angled stone supports; a hollow temple beneath the mechanism.
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			var low := Vector3(sx*19,15,sz*12)
			var high := Vector3(sx*25,35,sz*7)
			var axis := (high-low).normalized()
			var basis := Basis.looking_at(Vector3.BACK.cross(axis).cross(axis).normalized(),axis)
			piece(BOX,(low+high)*0.5,Vector3(8.3,low.distance_to(high)+2.4,8),STONE,0.35,basis)
			piece(BOX,high,Vector3(10,3.2,10),SAND,0.35)
			piece(BOX,low,Vector3(10,3.2,10),IVORY,0.35)
	var center := Vector3(0,59,0)
	# Outer ceremonial band and counter-rotating, oblique inner circles.
	piece(RING,center,Vector3(66,66,46),SAND,0.56)
	for i in range(4):
		var a := float(i)*PI*0.5
		var plate := center+Vector3(cos(a)*29.65,sin(a)*29.65,2.25)
		piece(OCTAGON,plate,Vector3(6.4,1.0,6.4),DARK,0.35,Basis(Vector3.RIGHT,PI*0.5))
		piece(OCTAGON,plate+Vector3(0,0,0.52),Vector3(5.6,0.22,5.6),GOLD,0.96,Basis(Vector3.RIGHT,PI*0.5))
		piece(BOX,plate+Vector3(0,0,0.71),Vector3(3.8,3.8,0.17),STONE,0.66 if i%2==0 else 0.70)

	var mid_rot := Basis(Vector3.UP,deg_to_rad(38))*Basis(Vector3.RIGHT,deg_to_rad(-17))
	var mid := float_group(center,0.0,-0.032,mid_rot*Vector3.BACK)
	piece(RING,center,Vector3(50,50,33),STONE,0.56,mid_rot,mid)
	var inner_rot := Basis(Vector3.UP,deg_to_rad(-32))*Basis(Vector3.RIGHT,deg_to_rad(24))
	var inner := float_group(center,0.0,0.052,inner_rot*Vector3.BACK)
	piece(RING,center,Vector3(34,34,22),IVORY,0.56,inner_rot,inner)
	# Central blackened stone sphere and an orbiting circular hourglass seal.
	piece(ORB,center,Vector3(13,13,13),DARK,0.47)
	var halo := float_group(center,0.0,0.073,Vector3.UP)
	var horizontal := Basis(Vector3.RIGHT,PI/2.0)
	piece(RING,center,Vector3(18.0,18.0,8.0),GOLD,0.56,horizontal,halo)
	# A carved hourglass on the front of the sphere, framed in a stone medallion.
	piece(OCTAGON,center+Vector3(0,0,5.7),Vector3(10.8,1.8,10.8),SAND,0.35,horizontal)
	piece(BOX,center+Vector3(0,0,6.68),Vector3(6.2,7.2,0.45),STONE,0.66)
	for i in range(6):
		var a := TAU*float(i)/6.0
		var radial := Vector3(cos(a),sin(a),0)
		var start := center+radial*7.1+Vector3(0,0,1.6)
		var end := center+radial*14.0+Vector3(0,0,1.6)
		stream(start,end,1.1,0.13,a)
	for side in [-1.0,1.0]:
		stream(Vector3(side*25,35,7),center+Vector3(side*25,-16,2),1.8,0.16,side)

func stream(start: Vector3, end: Vector3, bend: float, width: float, phase: float) -> void:
	# World-space curves baked once; only the shader's current travels along them.
	energy_paths.append([group*start,group*end,bend*group.basis.x.length(),width*group.basis.x.length(),phase])

func build_energy() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for data in energy_paths:
		var start: Vector3 = data[0]
		var end: Vector3 = data[1]
		var axis := (end-start).normalized()
		var sideways := axis.cross(Vector3.BACK).normalized()
		if sideways.length_squared() < 0.1:
			sideways = axis.cross(Vector3.UP).normalized()
		var depth := sideways.cross(axis).normalized()
		for j in range(24):
			for face in range(4):
				# Four-sided tube, thin enough to read as flowing filaments.
				for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					var t: float = (float(j)+corner.x)/24.0
					var a: float = (float(face)+corner.y)*TAU/4.0
					var envelope := sin(t*PI)
					var wave := sin(t*TAU*1.4+float(data[4]))*envelope
					var p := start.lerp(end,t)+sideways*wave*float(data[2])+depth*sin(t*TAU)*envelope*float(data[2])*0.35
					p += (cos(a)*sideways+sin(a)*depth)*float(data[3])
					st.set_uv(Vector2(t,float(data[4])*0.1))
					st.add_vertex(p)
	var node := MeshInstance3D.new()
	node.name = "AncientGoldenCurrents"
	node.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = ENERGY_SHADER
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Machined-looking but weathered, broad annular stone with bevelled edges.
	var profile := [Vector2(0.411,0.041),Vector2(0.489,0.041),Vector2(0.5,0.026),Vector2(0.5,-0.026),Vector2(0.489,-0.041),Vector2(0.411,-0.041),Vector2(0.4,-0.026),Vector2(0.4,0.026)]
	for i in range(80):
		var a := TAU*float(i)/80.0
		var b := TAU*float(i+1)/80.0
		for k in range(profile.size()):
			var p: Vector2 = profile[k]
			var q: Vector2 = profile[(k+1)%profile.size()]
			var pts := [Vector3(cos(a)*p.x,sin(a)*p.x,p.y),Vector3(cos(b)*p.x,sin(b)*p.x,p.y),Vector3(cos(b)*q.x,sin(b)*q.x,q.y),Vector3(cos(a)*q.x,sin(a)*q.x,q.y)]
			var angle := (a+b)*0.5
			var normal := Vector3(cos(angle)*(p.y-q.y),sin(angle)*(p.y-q.y),q.x-p.x).normalized()
			emit_face(st,pts,normal)
	return st.commit()

func emit_face(st: SurfaceTool, points: Array, normal: Vector3) -> void:
	var reverse: bool = (points[1]-points[0]).cross(points[2]-points[0]).dot(normal) > 0.0
	for i in range(1,points.size()-1):
		for j in ([0,i+1,i] if reverse else [0,i,i+1]):
			st.set_normal(normal)
			st.add_vertex(points[j])

func beveled_box() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Broad planar faces and small physical bevels catch the sunset.
	var cut := 0.475
	for a in range(3):
		var b := (a+1)%3
		var c := (a+2)%3
		for sign_value in [-1.0,1.0]:
			var pts: Array = []
			var n := Vector3.ZERO
			n[a] = sign_value
			for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var v := Vector3.ZERO
				v[a] = sign_value*0.5
				v[b] = uv.x*cut
				v[c] = uv.y*cut
				pts.append(v)
			emit_face(st,pts,n)
	for a in range(3):
		var b := (a+1)%3
		var c := (a+2)%3
		for sa in [-1.0,1.0]:
			for sb in [-1.0,1.0]:
				var pts: Array = []
				for uv in [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,1)]:
					var v := Vector3.ZERO
					v[a] = sa*(0.5 if uv.x==0 else cut)
					v[b] = sb*(cut if uv.x==0 else 0.5)
					v[c] = uv.y*cut
					pts.append(v)
				var n := Vector3.ZERO
				n[a]=sa
				n[b]=sb
				emit_face(st,pts,n.normalized())
	for sx in [-1.0,1.0]:
		for sy in [-1.0,1.0]:
			for sz in [-1.0,1.0]:
				var n := Vector3(sx,sy,sz)
				emit_face(st,[n*Vector3(0.5,cut,cut),n*Vector3(cut,0.5,cut),n*Vector3(cut,cut,0.5)],n.normalized())
	return st.commit()

func mesh_for(kind: int) -> Mesh:
	if kind == BOX:
		return beveled_box()
	if kind == RING:
		return ring_mesh()
	if kind == ORB:
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 24
		sphere.rings = 12
		return sphere
	var cylinder := CylinderMesh.new()
	cylinder.height = 1.0
	cylinder.bottom_radius = 0.5
	cylinder.top_radius = 0.5 if kind == OCTAGON else (0.28 if kind == TAPER else 0.015)
	cylinder.radial_segments = 8 if kind == OCTAGON else 4
	cylinder.rings = 0
	return cylinder

func flush_batches() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = CITY_SHADER
	for kind in batches:
		var entries: Array = batches[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh_for(kind)
		mm.instance_count = entries.size()
		for i in range(entries.size()):
			mm.set_instance_transform(i,entries[i][0])
			mm.set_instance_color(i,entries[i][1])
			mm.set_instance_custom_data(i,Color(entries[i][2],0,0,1))
			if entries[i][3] > 0:
				moving.append([mm,i,entries[i][0],entries[i][3]])
		var node := MultiMeshInstance3D.new()
		node.name = "AncientStoneBatch_%s" % kind
		node.multimesh = mm
		node.extra_cull_margin = 4.0
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)
