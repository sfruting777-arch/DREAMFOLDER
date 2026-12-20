extends Node3D
# Chapter I's monumental, four-part stone gate. All motion is purely visual;
# a single independent collider blocks the opening until the spell settles.
const STONE = preload("res://shaders/time_gate_stone.gdshader")
const WINDOW = preload("res://shaders/time_gate_window.gdshader")
const VISTA_SKY = preload("res://shaders/time_gate_sky.gdshader")
const DURATION := 4.25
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
var preview: SubViewport
var preview_camera: Camera3D
var vista_batches: Dictionary = {}
var age := 0.0
var opening := false
var opened := false

func _ready() -> void:
	name = "GatesOfTime"
	# Stone frame, inset relief, carved gold and massive stepped plinths.
	for side in [-1.0,1.0]:
		var x: float = side*4.03
		stone_box(Vector3(x,0.38,0),Vector3(2.0,0.76,2.55),0)
		stone_box(Vector3(x,1.02,0),Vector3(1.83,0.55,2.30),0)
		stone_box(Vector3(x,5.10,0),Vector3(1.42,8.0,1.91),1,true)
		stone_box(Vector3(x,5.14,0.99),Vector3(0.90,6.95,0.20),2)
		stone_box(Vector3(x,5.14,-0.99),Vector3(0.90,6.95,0.20),2)
		stone_box(Vector3(x,9.24,0),Vector3(1.85,0.57,2.24),0)
		stone_box(Vector3(x,9.78,0),Vector3(2.05,0.41,2.49),0)
		stone_box(Vector3(x,10.12,0),Vector3(2.17,0.28,2.61),1)
	stone_box(Vector3(0,9.62,0),Vector3(6.70,0.92,1.98),3,true)
	stone_box(Vector3(0,10.17,0),Vector3(7.23,0.24,2.23),0)
	stone_box(Vector3(0,9.10,0),Vector3(6.70,0.18,2.13),0)
	for i in range(4):
		var pivot: Vector3 = panel_directions[i]*3.0
		var part := MeshInstance3D.new()
		part.mesh = panel_mesh(i,pivot)
		part.material_override = stone_material(4,pivot)
		part.position = CENTER+pivot
		add_child(part)
		panels.append(part)
		rests.append(part.position)
	var disk := CylinderMesh.new()
	disk.top_radius = SEAL_RADIUS
	disk.bottom_radius = SEAL_RADIUS
	disk.height = 0.52
	disk.radial_segments = 72
	medallion = MeshInstance3D.new()
	medallion.mesh = disk
	medallion.rotation.x = PI*0.5
	medallion.position = CENTER+Vector3(0,0,0.40)
	medallion.material_override = stone_material(5,Vector3.ZERO)
	add_child(medallion)
	var body := StaticBody3D.new()
	body.name = "ClosedPortalBarrier"
	add_child(body)
	body.position = CENTER
	blocker = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF_WIDTH*2.0,HALF_HEIGHT*2.0,0.70)
	blocker.shape = shape
	body.add_child(blocker)
	build_preview()
	reset()

func stone_material(style: int, offset: Vector3) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = STONE
	mat.set_shader_parameter("style",style)
	mat.set_shader_parameter("rest_offset",offset)
	materials.append(mat)
	return mat

func stone_box(p: Vector3, size: Vector3, style: int, solid := false) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = p
	mesh.material_override = stone_material(style,Vector3.ZERO)
	add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)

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

func preview_box(parent: Node3D,p: Vector3,s: Vector3,mat: Material) -> void:
	if not vista_batches.has(mat):
		vista_batches[mat] = []
	vista_batches[mat].append(parent.transform*Transform3D(Basis.from_scale(s),p))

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
	preview.size = Vector2i(420,560)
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
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color("#6c7195")
	env.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = env
	scene.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-45,0)
	sun.light_color = Color("#ffd3a0")
	sun.light_energy = 1.30
	scene.add_child(sun)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#887a71")
	stone.roughness = 0.9
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#ba9150")
	trim.emission_enabled = true
	trim.emission = Color("#e3a34e")
	trim.emission_energy_multiplier = 0.32
	var road := StandardMaterial3D.new()
	road.albedo_color = Color("#9a8e7d")
	road.roughness = 0.95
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

func reset() -> void:
	age = 0.0
	opening = false
	opened = false
	for i in range(panels.size()):
		panels[i].position = rests[i]
		panels[i].rotation = Vector3.ZERO
	medallion.position = CENTER+Vector3(0,0,0.40)
	medallion.rotation = Vector3(PI*0.5,0,0)
	blocker.set_deferred("disabled",false)
	window.hide()
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	window_mat.set_shader_parameter("reveal",0.0)
	for mat in materials:
		mat.set_shader_parameter("charge",0.0)

func begin() -> void:
	if opening or opened: return
	opening = true
	age = 0.0

func advance(delta: float, viewer_x: float) -> void:
	if opening:
		age = minf(age+delta,DURATION)
		var charge := smoothstep(0.0,0.7,age)
		var extract := smoothstep(0.45,1.45,age)
		var separate := smoothstep(1.10,3.65,age)
		var lift := smoothstep(1.20,3.60,age)
		for i in range(panels.size()):
			var dir := panel_directions[i]
			var spread := 2.5 if i%2==0 else (2.8 if i==1 else 3.35)
			panels[i].position = rests[i]+dir*spread*separate+Vector3(0,0,0.65*extract)
			if i%2==0:
				panels[i].rotation.y = -dir.x*0.56*separate
			elif i==1:
				panels[i].rotation.x = -0.40*separate
			else:
				panels[i].rotation.x = 0.52*separate
		medallion.position = CENTER+Vector3(0,8.0*lift,0.40+1.6*extract-1.4*lift)
		medallion.rotation = Vector3(PI*0.5,0,0.34*sin(lift*PI))
		for mat in materials:
			mat.set_shader_parameter("charge",charge*(1.0-0.65*smoothstep(3.2,DURATION,age)))
		if age>=1.05 and not window.visible:
			window.show()
			preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		window_mat.set_shader_parameter("reveal",smoothstep(1.05,3.85,age))
		if age>=DURATION:
			opening = false
			opened = true
			blocker.set_deferred("disabled",true)
	if opened or opening:
		preview_camera.position.x = lerpf(preview_camera.position.x,clampf(viewer_x,-2.0,2.0)*0.28,minf(1.0,delta*4.0))
		if opened:
			medallion.position.y = CENTER.y+8.0+0.10*sin(Time.get_ticks_msec()*0.0012)
