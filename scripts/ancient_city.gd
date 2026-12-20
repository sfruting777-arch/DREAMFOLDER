extends Node3D
# Distant decorative architecture. All pieces are batched by geometry type;
# no collisions; shared stone mesh, sunset shadows and a few moving relics.
const CITY_SHADER = preload("res://shaders/ancient_city.gdshader")
const BOX := 0
const OCTAGON := 1
const TAPER := 2
const PYRAMID := 3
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

func float_group(center: Vector3, amplitude: float = 0.48, spin: float = 0.045) -> int:
	motion_groups.append([group * center, amplitude, spin, float(motion_groups.size()) * 1.73])
	return motion_groups.size()

func _process(delta: float) -> void:
	elapsed += delta
	var poses: Array = []
	for data in motion_groups:
		var phase: float = data[3]
		var r := Basis(Vector3.UP, elapsed * float(data[2]))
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
	site(Vector3(88,-20,-227), 26, 1.15, 3, 2)
	site(Vector3(27,-21,-242), -10, 1.00, 1, 2)
	site(Vector3(-33,-16,-106), 24, 0.80, 2, 1)
	site(Vector3(-68,-17,-139), -14, 1.04, 0, 0)
	site(Vector3(-110,-19,-105), 8, 0.85, 3, 2)
	site(Vector3(-118,-20,-182), 17, 1.10, 1, 2)
	site(Vector3(-62,-21,-224), -20, 1.20, 4, 1)
	site(Vector3(-18,-22,-278), 5, 0.91, 4, 2)
	flush_batches()

func site(pos: Vector3, heading: float, scale_factor: float, style: int, tint: int) -> void:
	group = Transform3D(Basis(Vector3.UP, deg_to_rad(heading)).scaled(Vector3.ONE * scale_factor), pos)
	shade = [Color.WHITE, Color("#e9d9bb"), Color("#dfc6a8")][tint]
	match style:
		0: temple()
		1: orbit_sanctuary()
		2: gravity_archive()
		3: suspended_temple()
		4: twin_arches()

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
	box(p+Vector3(0,h*0.5+0.8,0),Vector3(width*1.20,h,width*1.20),STONE)
	box(p+Vector3(0,h+0.8,0),Vector3(width*1.65,0.9,width*1.65),SAND)
	box(p+Vector3(0,h+1.45,0),Vector3(width*1.32,0.48,width*1.32),IVORY)
	box(p+Vector3(0,h*0.5+0.8,width*0.61),Vector3(width*0.50,h*0.72,0.19),DARK,0.5)
	gold(p+Vector3(0,h*0.5+0.8,width*0.73),Vector3(width*0.10,h*0.61,0.12))

func portico(y: float, w: float, d: float, height: float) -> void:
	# A colonnaded open sanctuary, with sky and cloud visible between the columns.
	for x in [-w*0.4,0.0,w*0.4]:
		for z in [-d*0.41,d*0.41]:
			column(Vector3(x,y,z),height,1.65)
	slab(y+height+0.65,w+0.8,d+0.8,1.45)
	slab(y+height+2.0,w*0.80,d*0.80,1.1)
	piece(PYRAMID,Vector3(0,y+height+4.1,0),Vector3(w*0.69,3.2,d*0.69),SAND)
	box(Vector3(0,y+height+5.85,0),Vector3(w*0.35,0.55,d*0.35),IVORY)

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
		box(Vector3(x,17,0),Vector3(5.5,19.5,12.5),STONE)
		box(Vector3(x,9.0,0),Vector3(7.0,2.2,14.0),SAND)
		box(Vector3(x,25.6,0),Vector3(7.1,1.7,14.1),IVORY)
		for z in [-1.0,1.0]:
			box(Vector3(x,17,z*6.4),Vector3(3.5,14.0,0.75),SAND)
			box(Vector3(x,17,z*6.84),Vector3(1.8,9.5,0.18),DARK,0.5)
			for y in [13.2,17.0,20.8]:
				piece(BOX,Vector3(x,y,z*6.99),Vector3(1.12,1.12,0.16),GOLD,1.0,Basis(Vector3.BACK,PI/4.0))
	# Weathered layered lintel and detached broad stone crown.
	slab(28.0,24.5,16.8,3.3)
	slab(30.1,21.0,14.5,1.2)
	var crown := Vector3(0,35.7,0)
	var cm := float_group(crown,0.40,0.0)
	piece(BOX,crown,Vector3(18.5,3.0,12.0),SAND,0.0,Basis.IDENTITY,cm)
	piece(BOX,crown+Vector3(0,1.5,0),Vector3(16.2,0.9,10.0),IVORY,0.0,Basis.IDENTITY,cm)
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
	piece(PYRAMID,Vector3(0,36.2,0),Vector3(9.4,8.0,8.0),SAND,0.0,Basis(Vector3.RIGHT,PI))
	gold(Vector3(0,40.25,0),Vector3(7.0,0.20,6.0))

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
