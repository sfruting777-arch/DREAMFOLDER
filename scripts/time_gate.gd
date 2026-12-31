extends Node3D
# Chapter I's monumental, four-part stone gate. All motion is purely visual;
# a single independent collider blocks the opening until the spell settles.
const STONE = preload("res://shaders/time_gate_stone.gdshader")
const WINDOW = preload("res://shaders/time_gate_window.gdshader")
const VISTA_SKY = preload("res://shaders/time_gate_sky.gdshader")
const EXPANDED_AT := 1.00
const ASSEMBLY_START := 1.63
const ASSEMBLED_AT := 4.05
const SETTLED_AT := 4.90
const OPEN_AT := 5.20
const DURATION := 8.35
const EXTRA_SPREAD := 1.5
const HOVER_HEIGHT := 0.78
const FX_SHADER = preload("res://shaders/gate_motes.gdshader")
const THREAD_SHADER = preload("res://shaders/gate_threads.gdshader")
const VISTA_STONE = preload("res://shaders/gate_vista_stone.gdshader")
const CENTER := Vector3(0,4.65,0)
const HALF_WIDTH := 3.30
const HALF_HEIGHT := 4.53
const SEAL_RADIUS := 1.91
var panels: Array[MeshInstance3D] = []
var rests: Array[Vector3] = []
var panel_directions: Array[Vector3] = [Vector3.RIGHT,Vector3.UP,Vector3.LEFT,Vector3.DOWN]
var materials: Array[ShaderMaterial] = []
var medallion: MeshInstance3D
var window: MeshInstance3D
var window_mat: ShaderMaterial
var blocker: CollisionShape3D
@export var force_static_preview := false
var static_vista := false
var preview: SubViewport
var preview_camera: Camera3D
var vista_batches: Dictionary = {}
var age := 0.0
var idle_age := 0.0
var frame_parts: Array[Node3D] = []
var frame_rests: Array[Vector3] = []
var frame_offsets: Array[Vector3] = []
var frame_tilts: Array[Vector3] = []
var frame_colliders: Array[CollisionShape3D] = []
var start_positions: Array[Vector3] = []
var start_rotations: Array[Vector3] = []
var moving_parts: Array[Node3D] = []
var moving_rests: Array[Vector3] = []
var moving_offsets: Array[Vector3] = []
var moving_tilts: Array[Vector3] = []
var motes: MultiMesh
var threads: MultiMesh
var hand_points: Array[Vector3] = []
var camera_focus := 0.0
var opening := false
var opened := false

func _ready() -> void:
	static_vista=OS.has_feature("web") or force_static_preview
	name = "GatesOfTime"
	# Five independently hovering architectural assemblies. Mouldings and
	# engravings are attached to their parent, rather than floating as flakes.
	for side in [-1.0,1.0]:
		var x: float = side*4.03
		var base := frame_part(Vector3(x,0.65,0),Vector3(side*0.55,0.0,0.0),Vector3(0.06,side*0.08,side*0.045))
		stone_box(base,Vector3(x,0.38,0),Vector3(2.0,0.76,2.55),0)
		stone_box(base,Vector3(x,1.02,0),Vector3(1.83,0.55,2.30),0)
		var pier := frame_part(Vector3(x,5.55,0),Vector3(side*0.82,0.70,-0.08),Vector3(-0.055,side*0.12,-side*0.035))
		stone_box(pier,Vector3(x,5.10,0),Vector3(1.42,8.0,1.91),1,true)
		stone_box(pier,Vector3(x,5.14,0.99),Vector3(0.90,6.95,0.20),2)
		stone_box(pier,Vector3(x,5.14,-0.99),Vector3(0.90,6.95,0.20),2)
		stone_box(pier,Vector3(x,9.24,0),Vector3(1.85,0.57,2.24),0)
		stone_box(pier,Vector3(x,9.78,0),Vector3(2.05,0.41,2.49),0)
		stone_box(pier,Vector3(x,10.12,0),Vector3(2.17,0.28,2.61),1)
	var crown := frame_part(Vector3(0,9.65,0),Vector3(0,1.72,-0.16),Vector3(-0.11,0.06,0.035))
	stone_box(crown,Vector3(0,9.62,0),Vector3(6.70,0.92,1.98),3,true)
	stone_box(crown,Vector3(0,10.17,0),Vector3(7.23,0.24,2.23),0)
	stone_box(crown,Vector3(0,9.10,0),Vector3(6.70,0.18,2.13),0)
	for i in range(4):
		var pivot: Vector3 = panel_directions[i]*3.0
		var part := MeshInstance3D.new()
		part.mesh = panel_mesh(i,pivot)
		part.material_override = stone_material(4,pivot,CENTER+pivot)
		part.position = CENTER+pivot
		add_child(part)
		panels.append(part)
		rests.append(part.position)
		var dir := panel_directions[i]
		register_piece(part,part.position,dir*0.60+Vector3(0,0.62,0.32),Vector3(dir.y*0.13,dir.x*0.16,-dir.x*0.055))
	var disk := CylinderMesh.new()
	disk.top_radius = SEAL_RADIUS
	disk.bottom_radius = SEAL_RADIUS
	disk.height = 0.52
	disk.radial_segments = 72
	medallion = MeshInstance3D.new()
	medallion.mesh = disk
	medallion.rotation.x = PI*0.5
	medallion.position = CENTER+Vector3(0,0,0.40)
	medallion.material_override = stone_material(5,Vector3.ZERO,CENTER)
	add_child(medallion)
	register_piece(medallion,CENTER+Vector3(0,0,0.40),Vector3(0,0.68,1.05),Vector3(0.12,-0.18,0.06))
	var body := StaticBody3D.new()
	body.name = "ClosedPortalBarrier"
	add_child(body)
	body.position = CENTER
	blocker = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(9.0,HALF_HEIGHT*2.0,0.70)
	blocker.shape = shape
	body.add_child(blocker)
	build_preview()
	build_fx()
	reset()
	if static_vista:
		# Render the exact same city once while Chapter I loads. A disabled
		# SubViewport retains its render target: no CPU readback or texture upload.
		preview.render_target_update_mode=SubViewport.UPDATE_ONCE

func stone_material(style: int, offset: Vector3, gate_offset: Vector3) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = STONE
	mat.set_shader_parameter("style",style)
	mat.set_shader_parameter("rest_offset",offset)
	mat.set_shader_parameter("gate_offset",gate_offset-CENTER)
	materials.append(mat)
	return mat

func register_piece(part: Node3D, rest: Vector3, offset: Vector3, tilt: Vector3) -> void:
	moving_parts.append(part)
	moving_rests.append(rest)
	moving_offsets.append(offset)
	moving_tilts.append(tilt)

func frame_part(rest: Vector3, offset: Vector3, tilt: Vector3) -> Node3D:
	var part := Node3D.new()
	add_child(part)
	part.position = rest
	frame_parts.append(part)
	frame_rests.append(rest)
	frame_offsets.append(offset)
	frame_tilts.append(tilt)
	register_piece(part,rest,offset,tilt)
	return part

func stone_box(parent: Node3D,p: Vector3,size: Vector3,style: int,solid := false) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = bevel_box(size)
	mesh.position = p-parent.position
	mesh.material_override = stone_material(style,Vector3.ZERO,p)
	parent.add_child(mesh)
	if solid:
		# Collision belongs to the assembled structure, never the hovering art.
		var body := StaticBody3D.new()
		add_child(body)
		body.position = p
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.disabled = true
		body.add_child(collision)
		frame_colliders.append(collision)

func bevel_box(size: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size*0.5
	var cut := minf(0.065,minf(h.x,minf(h.y,h.z))*0.27)
	var inner := h-Vector3.ONE*cut
	for axis in range(3):
		var b := (axis+1)%3
		var c := (axis+2)%3
		for side in [-1.0,1.0]:
			var pts: Array[Vector3] = []
			var normal := Vector3.ZERO
			normal[axis]=side
			for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var v := Vector3.ZERO
				v[axis]=side*h[axis]
				v[b]=uv.x*inner[b]
				v[c]=uv.y*inner[c]
				pts.append(v)
			face(st,pts[0],pts[1],pts[2],pts[3],normal)
	for axis in range(3):
		var b := (axis+1)%3
		var c := (axis+2)%3
		for sa in [-1.0,1.0]:
			for sb in [-1.0,1.0]:
				var pts: Array[Vector3] = []
				for uv in [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,1)]:
					var v := Vector3.ZERO
					v[axis]=sa*(h[axis] if uv.x==0 else inner[axis])
					v[b]=sb*(inner[b] if uv.x==0 else h[b])
					v[c]=uv.y*inner[c]
					pts.append(v)
				var normal := Vector3.ZERO
				normal[axis]=sa
				normal[b]=sb
				face(st,pts[0],pts[1],pts[2],pts[3],normal.normalized())
	for sx in [-1.0,1.0]:
		for sy in [-1.0,1.0]:
			for sz in [-1.0,1.0]:
				var normal := Vector3(sx,sy,sz)
				var a := normal*Vector3(h.x,inner.y,inner.z)
				var b := normal*Vector3(inner.x,h.y,inner.z)
				var c := normal*Vector3(inner.x,inner.y,h.z)
				face(st,a,b,c,c,normal.normalized())
	return st.commit()

func face(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3) -> void:
	var points := [a,b,c,d]
	var flip := (b-a).cross(c-a).dot(n)>0.0
	for i in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
		st.set_normal(n)
		st.add_vertex(points[i])

func outer_point(angle: float) -> Vector2:
	var r := Vector2(cos(angle),sin(angle))
	return r*minf(HALF_WIDTH/maxf(absf(r.x),0.0001),HALF_HEIGHT/maxf(absf(r.y),0.0001))

func panel_mesh(index: int,pivot: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Four trapezoidal stone sectors with a circular cavity. Radial division
	# passes through the corners of the rectangle, leaving a narrow real seam.
	var theta := atan2(HALF_HEIGHT,HALF_WIDTH)
	var angles := [-theta,theta,PI-theta,PI+theta,TAU-theta]
	var start: float = angles[index]+0.006
	var end: float = angles[index+1]-0.006
	var front := 0.29
	for i in range(30):
		var a := lerpf(start,end,float(i)/30.0)
		var b := lerpf(start,end,float(i+1)/30.0)
		var ia := Vector2(cos(a),sin(a))*(SEAL_RADIUS+0.018)
		var ib := Vector2(cos(b),sin(b))*(SEAL_RADIUS+0.018)
		var oa := outer_point(a)*0.997
		var ob := outer_point(b)*0.997
		var iaf := Vector3(ia.x,ia.y,front)-pivot
		var ibf := Vector3(ib.x,ib.y,front)-pivot
		var oaf := Vector3(oa.x,oa.y,front)-pivot
		var obf := Vector3(ob.x,ob.y,front)-pivot
		var delta := Vector3(0,0,-front*2.0)
		face(st,iaf,oaf,obf,ibf,Vector3.BACK)
		face(st,iaf+delta,ibf+delta,obf+delta,oaf+delta,Vector3.FORWARD)
		var inner_normal := Vector3(-cos((a+b)*0.5),-sin((a+b)*0.5),0)
		face(st,iaf,ibf,ibf+delta,iaf+delta,inner_normal)
		var outer_normal: Vector3 = panel_directions[index]
		face(st,oaf,oaf+delta,obf+delta,obf,outer_normal)
		if i==0:
			face(st,iaf,iaf+delta,oaf+delta,oaf,Vector3(sin(a),-cos(a),0))
		if i==29:
			face(st,ibf,obf,obf+delta,ibf+delta,Vector3(-sin(b),cos(b),0))
	return st.commit()

func preview_box(parent: Node3D,p: Vector3,s: Vector3,mat: Material,rotation := Basis.IDENTITY) -> void:
	if not vista_batches.has(mat):
		vista_batches[mat] = []
	vista_batches[mat].append(parent.transform*Transform3D(rotation.scaled_local(s),p))

func flush_vista(parent: Node3D) -> void:
	# Hundreds of decorative blocks, only three static instanced draws.
	for mat in vista_batches:
		var transforms: Array = vista_batches[mat]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		mm.mesh = box
		mm.instance_count = transforms.size()
		for i in range(transforms.size()):
			mm.set_instance_transform(i,transforms[i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = mat
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
	vista_batches.clear()

func preview_temple(parent: Node3D,p: Vector3,scale_factor: float,inverted: bool,stone: Material,trim: Material) -> void:
	var temple := Node3D.new()
	parent.add_child(temple)
	temple.position = p
	temple.scale = Vector3.ONE*scale_factor
	if inverted: temple.rotation.z = PI
	preview_box(temple,Vector3(0,-0.6,0),Vector3(8,1.2,7),stone)
	preview_box(temple,Vector3(0,0.15,0),Vector3(7.6,0.3,6.7),trim)
	for x in [-3.0,0.0,3.0]:
		for z in [-2.5,2.5]:
			preview_box(temple,Vector3(x,3,z),Vector3(0.85,5.8,0.85),stone)
			preview_box(temple,Vector3(x,5.6,z),Vector3(1.15,0.45,1.15),trim)
	preview_box(temple,Vector3(0,6.15,0),Vector3(8,0.8,7),stone)
	preview_box(temple,Vector3(0,6.65,0),Vector3(8.5,0.20,7.5),trim)
	for i in range(3):
		preview_box(temple,Vector3(0,7.1+float(i)*0.5,0),Vector3(7-float(i)*1.7,0.65,5-float(i)*1.1),stone)
	# Inverted hanging foundations form a distinct silhouette.
	for i in range(3):
		preview_box(temple,Vector3(0,-1.7-float(i)*1.15,0),Vector3(6-float(i)*1.55,1.15,5-float(i)*1.2),stone)

func build_preview() -> void:
	# Actual independent 3D vista, rendered at modest resolution only while open.
	# No additional game simulation, player, collisions, or shadow maps.
	preview = SubViewport.new()
	preview.name = "InvertedCityVista"
	preview.size = Vector2i(280,374) if static_vista else Vector2i(420,560)
	preview.own_world_3d = true
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(preview)
	var scene := Node3D.new()
	preview.add_child(scene)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = VISTA_SKY
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a0b4e4")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("#343c66")
	env.fog_density = 0.009
	var world := WorldEnvironment.new()
	world.environment = env
	scene.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-45,0)
	sun.light_color = Color("#ffd3a0")
	sun.light_energy = 0.95
	scene.add_child(sun)
	var stone := ShaderMaterial.new()
	stone.shader=VISTA_STONE
	stone.set_shader_parameter("tint",Color("#907c76"))
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#ba9150")
	trim.emission_enabled = true
	trim.emission = Color("#e3a34e")
	trim.emission_energy_multiplier = 0.32
	var road := ShaderMaterial.new()
	road.shader=VISTA_STONE
	road.set_shader_parameter("tint",Color("#a18b80"))
	for i in range(15):
		var z := -float(i)*5.0-2.0
		preview_box(scene,Vector3(0,-0.45,z),Vector3(6.6,0.85,4.93),road)
		for side in [-1.0,1.0]:
			preview_box(scene,Vector3(side*3.35,0.45,z),Vector3(0.55,0.85,4.85),stone)
			preview_box(scene,Vector3(side*3.35,0.92,z),Vector3(0.58,0.10,4.85),trim)
	# Towers and temples above and below the same impossible horizon.
	for i in range(7):
		var z := -13.0-float(i)*10.0
		for side in [-1.0,1.0]:
			preview_temple(scene,Vector3(side*(8.5+float(i%3)*3.0),-2.0,z),0.8+float(i%3)*0.23,false,stone,trim)
			preview_temple(scene,Vector3(side*(7.0+float(i%2)*5.2),19.0+float(i%3)*2.0,z-5.0),0.95+float(i%2)*0.3,true,stone,trim)
	preview_temple(scene,Vector3(0,23,-42),1.55,true,stone,trim)
	preview_temple(scene,Vector3(0,-1,-78),1.5,false,stone,trim)
	for side in [-1.0,1.0]:
		for k in range(3):
			var c := Vector3(side*15.0,5.0,-18.0-float(k)*22.0)
			for j in range(17):
				var a := PI*float(j)/16.0
				preview_box(scene,c+Vector3(cos(a)*5.2,sin(a)*5.2,0),Vector3(1.10,1.3,2.6),stone,Basis(Vector3.BACK,a-PI*0.5))
				if j%3==0:
					preview_box(scene,c+Vector3(cos(a)*5.2,sin(a)*5.2,1.32),Vector3(0.84,0.14,0.12),trim,Basis(Vector3.BACK,a-PI*0.5))
	var ring_center := Vector3(0,12,-57)
	for i in range(40):
		var a := TAU*float(i)/40.0
		preview_box(scene,ring_center+Vector3(cos(a)*9.4,sin(a)*9.4,0),Vector3(1.50,1.35,1.8),stone,Basis(Vector3.BACK,a-PI*0.5))
		if i%2==0:
			preview_box(scene,ring_center+Vector3(cos(a)*9.4,sin(a)*9.4,0.94),Vector3(0.96,0.15,0.12),trim,Basis(Vector3.BACK,a-PI*0.5))
	flush_vista(scene)
	preview_camera = Camera3D.new()
	scene.add_child(preview_camera)
	preview_camera.position = Vector3(0,2.6,5.0)
	preview_camera.rotation_degrees.x = 6.0
	preview_camera.fov = 64
	preview_camera.current = true
	var quad := QuadMesh.new()
	quad.size = Vector2(HALF_WIDTH*2.0,HALF_HEIGHT*2.0)
	window = MeshInstance3D.new()
	window.mesh = quad
	window.position = CENTER+Vector3(0,0,-0.41)
	window_mat = ShaderMaterial.new()
	window_mat.shader = WINDOW
	window_mat.set_shader_parameter("vista",preview.get_texture())
	window.material_override = window_mat
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(window)

func build_fx() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = FX_SHADER
	motes = MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.use_colors = true
	motes.mesh = quad
	motes.instance_count = 120
	motes.visible_instance_count = 0
	motes.custom_aabb = AABB(Vector3(-12,-4,-5),Vector3(24,24,24))
	var node := MultiMeshInstance3D.new()
	node.name = "GateGoldAndStoneDust"
	node.multimesh = motes
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var tube := CylinderMesh.new()
	tube.height = 1.0
	tube.top_radius = 0.5
	tube.bottom_radius = 0.5
	tube.radial_segments = 5
	tube.rings = 0
	var filament_material := ShaderMaterial.new()
	filament_material.shader = THREAD_SHADER
	threads = MultiMesh.new()
	threads.transform_format = MultiMesh.TRANSFORM_3D
	threads.use_colors = true
	threads.mesh = tube
	threads.instance_count = 72
	threads.visible_instance_count = 0
	threads.custom_aabb = AABB(Vector3(-12,-4,-5),Vector3(24,24,24))
	var line_node := MultiMeshInstance3D.new()
	line_node.name = "GoldenBindingThreads"
	line_node.multimesh = threads
	line_node.material_override = filament_material
	line_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line_node)

func mote(i: int,p: Vector3,size: float,col: Color) -> void:
	motes.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(size,size,1)),p))
	motes.set_instance_color(i,col)

func thread_segment(i: int,a: Vector3,b: Vector3,alpha: float) -> void:
	var d := b-a
	if d.length_squared()<0.00001: d=Vector3.UP*0.003
	var up := d.normalized()
	var right := Vector3.BACK.cross(up).normalized()
	if right.length_squared()<0.1: right=Vector3.RIGHT.cross(up).normalized()
	var basis := Basis(right,up,right.cross(up).normalized()).scaled_local(Vector3(0.035,d.length(),0.035))
	threads.set_instance_transform(i,Transform3D(basis,(a+b)*0.5))
	threads.set_instance_color(i,Color(1.0,0.70,0.20,alpha))

func curve_point(a: Vector3,b: Vector3,t: float,phase: float) -> Vector3:
	return a.lerp(b,t)+Vector3(sin(t*TAU+phase)*0.18,sin(t*PI)*0.65,cos(t*TAU+phase)*0.13)*sin(t*PI)

func fx_update() -> void:
	if not opening and not opened:
		motes.visible_instance_count=0
		threads.visible_instance_count=0
		return
	var count := 0
	var line_count := 0
	if opening:
		var beam := smoothstep(0.16,0.58,age)*(1.0-smoothstep(2.60,3.20,age))
		for h in range(hand_points.size()):
			for j in range(18):
				var t := fposmod(age*0.84+float(j)/18.0,1.0)
				var pos := curve_point(hand_points[h],medallion.position+Vector3(0,0,0.48),t,float(h)*PI)
				mote(count,pos,0.075+0.065*sin(t*PI),Color(1,0.78,0.29,beam*sin(t*PI)))
				count+=1
		var binding := smoothstep(0.65,1.15,age)*(1.0-smoothstep(SETTLED_AT-0.15,OPEN_AT-0.18,age))
		if binding>0.005:
			for k in range(moving_parts.size()-1):
				var a := medallion.position+Vector3(0,0,0.45)
				var b := moving_parts[k].position+Vector3(0,0,0.38)
				for j in range(6):
					var t := float(j)/6.0
					thread_segment(line_count,curve_point(a,b,t,float(k)),curve_point(a,b,t+1.0/6.0,float(k)),binding*0.43)
					line_count+=1
		var dust_age := age-SETTLED_AT
		if dust_age>=0.0 and dust_age<1.1:
			for j in range(38):
				var side := -1.0 if j%2==0 else 1.0
				var seed := float(j)*2.399963
				var r := 0.30+dust_age*0.95
				var pos := Vector3(side*3.86+cos(seed)*r,0.06+maxf(0.0,sin(dust_age*PI)*0.40),sin(seed)*r)
				mote(count,pos,0.24+dust_age*0.24,Color(0.55,0.43,0.29,(1.0-dust_age/1.1)*0.32))
				count+=1
	if window.visible:
		var ready := smoothstep(OPEN_AT,DURATION-0.45,age)
		for j in range(42):
			var t := fposmod(float(j)/42.0+idle_age*0.055,1.0)*4.0
			var side := int(t)
			var v := (t-floorf(t))*2.0-1.0
			var p := Vector3.ZERO
			match side:
				0: p=Vector3(-HALF_WIDTH,v*HALF_HEIGHT,0.30)
				1: p=Vector3(v*HALF_WIDTH,HALF_HEIGHT,0.30)
				2: p=Vector3(HALF_WIDTH,-v*HALF_HEIGHT,0.30)
				3: p=Vector3(-v*HALF_WIDTH,-HALF_HEIGHT,0.30)
			p+=CENTER+Vector3(sin(float(j)*3.5+idle_age*2)*0.09,0,0.10)
			mote(count,p,0.08+0.06*(0.5+0.5*sin(float(j)+idle_age*4)),Color(1.0,0.68,0.27,ready*0.67))
			count+=1
	motes.visible_instance_count=count
	threads.visible_instance_count=line_count

func idle_pose() -> void:
	for i in range(moving_parts.size()):
		var phase := float(i)*1.71
		var base_rot := Vector3(PI*0.5,0,0) if moving_parts[i]==medallion else Vector3.ZERO
		var bob := Vector3(0.035*sin(idle_age*0.56+phase),0.11*sin(idle_age*0.75+phase),0.065*cos(idle_age*0.56+phase))
		moving_parts[i].position=moving_rests[i]+Vector3.UP*HOVER_HEIGHT+moving_offsets[i]+bob
		moving_parts[i].rotation=base_rot+moving_tilts[i]+Vector3(0.015*sin(idle_age*0.6+phase),0.025*cos(idle_age*0.53+phase),0.012*sin(idle_age*0.64+phase))

func reset() -> void:
	age=0.0
	idle_age=0.0
	opening=false
	opened=false
	camera_focus=0.0
	hand_points.clear()
	idle_pose()
	blocker.set_deferred("disabled",false)
	for collision in frame_colliders:
		collision.set_deferred("disabled",true)
	window.hide()
	if not static_vista:
		preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	window_mat.set_shader_parameter("reveal",0.0)
	for mat in materials:
		mat.set_shader_parameter("charge",0.0)
		mat.set_shader_parameter("charge_front",-1.0)
	fx_update()

func begin() -> void:
	if opening or opened: return
	start_positions.clear()
	start_rotations.clear()
	for part in moving_parts:
		start_positions.append(part.position)
		start_rotations.append(part.rotation)
	opening=true
	age=0.0

func burst_direction(i: int) -> Vector3:
	# Every assembly has a distinct escape trajectory. Bases and side piers
	# separate in depth; upper and lower sectors cannot cross the bridge deck.
	var directions: Array[Vector3] = [
		Vector3(-1.32,0.20,0.72),Vector3(-1.24,0.47,-0.70),
		Vector3(1.32,0.20,0.72),Vector3(1.24,0.47,-0.70),
		Vector3(0.0,1.42,-0.47),
		Vector3(1.07,0.08,1.05),Vector3(0.0,1.11,1.0),
		Vector3(-1.07,0.08,1.05),Vector3(0.0,0.18,1.49),
		Vector3(0.0,0.26,1.47)
	]
	return directions[i].normalized()

func advance(delta: float,viewer_x: float) -> void:
	idle_age+=delta
	if not opening and not opened:
		idle_pose()
		return
	if opening:
		age=minf(age+delta,DURATION)
		camera_focus=smoothstep(0.0,0.8,age)*(1.0-smoothstep(DURATION-0.60,DURATION,age))
		var settle := smoothstep(ASSEMBLED_AT+0.10,SETTLED_AT,age)
		for i in range(moving_parts.size()):
			var part := moving_parts[i]
			var base_rot := Vector3(PI*0.5,0,0) if part==medallion else Vector3.ZERO
			# Stone pieces first break farther apart, in distinct three-dimensional
			# directions. The bottom sector travels forward rather than underground.
			var spread_dir := burst_direction(i)
			var out := smoothstep(0.04,EXPANDED_AT,age)
			var t := smoothstep(ASSEMBLY_START+float(i%3)*0.10,ASSEMBLED_AT,age)
			var turn := sin(t*PI)
			var separation := moving_offsets[i]
			var arc := Vector3(separation.x*0.23,0.28,0.40)*turn
			var expanded := start_positions[i]+spread_dir*EXTRA_SPREAD*out
			# Readable from the cinematic wide shot: small, concentrated
			# vertical vibrations rather than large multi-axis rocking.
			# Offset phases suggest a resonance travelling through solid stone.
			var local_age := age-float(i%3)*0.035
			var stress := smoothstep(0.69,1.00,local_age)*(1.0-smoothstep(1.53,1.95,local_age))
			var pulse := TAU*8.5*(local_age-0.69)+float(i)*0.16
			var resonance := sin(pulse+0.22*sin(local_age*TAU*1.6))
			var shiver := (Vector3.UP*resonance*0.041+spread_dir*sin(pulse+0.65)*0.013)*stress
			var release_turn := moving_tilts[i]*0.80*out*(1.0-t)
			part.position=expanded.lerp(moving_rests[i]+Vector3.UP*HOVER_HEIGHT,t)+arc+shiver-Vector3.UP*HOVER_HEIGHT*settle
			part.rotation=start_rotations[i].lerp(base_rot,t)+moving_tilts[i]*turn*1.65+release_turn
			if part==medallion:
				part.position.z+=0.68*turn
				part.rotation.y+=0.63*turn
		# Once folded together and seated on the bridge, only then open the door.
		if age>=SETTLED_AT:
			for collision in frame_colliders:
				if collision.disabled: collision.set_deferred("disabled",false)
		if age>=OPEN_AT:
			var extract := smoothstep(OPEN_AT,OPEN_AT+0.85,age)
			var separate := smoothstep(OPEN_AT+0.40,DURATION-0.45,age)
			var lift := smoothstep(OPEN_AT+0.30,DURATION-0.45,age)
			for i in range(panels.size()):
				var dir := panel_directions[i]
				var spread := 2.5 if i%2==0 else (2.8 if i==1 else 3.35)
				panels[i].position=rests[i]+dir*spread*separate+Vector3(0,0,0.65*extract)
				panels[i].rotation=Vector3.ZERO
				if i%2==0: panels[i].rotation.y=-dir.x*0.56*separate
				elif i==1: panels[i].rotation.x=-0.40*separate
				else: panels[i].rotation.x=0.52*separate
			medallion.position=CENTER+Vector3(0,8.0*lift,0.40+1.6*extract-1.4*lift)
			medallion.rotation=Vector3(PI*0.5,0,0.34*sin(lift*PI))
			if not window.visible and age>=OPEN_AT+0.5:
				window.show()
				if not static_vista:
					preview.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
			window_mat.set_shader_parameter("reveal",smoothstep(OPEN_AT+0.5,DURATION-0.41,age))
		var charge := smoothstep(0.35,0.80,age)*(1.0-0.67*smoothstep(DURATION-1.00,DURATION,age))
		for mat in materials:
			mat.set_shader_parameter("charge",charge)
			mat.set_shader_parameter("charge_front",(age-0.48)*3.1)
		if age>=DURATION:
			opening=false
			opened=true
			blocker.set_deferred("disabled",true)
	if opened:
		camera_focus=0.0
		medallion.position.y=CENTER.y+8.0+0.10*sin(Time.get_ticks_msec()*0.0012)
	if window.visible and not static_vista:
		preview_camera.position.x=lerpf(preview_camera.position.x,clampf(viewer_x,-2.0,2.0)*0.38,minf(1.0,delta*4.0))
	fx_update()
