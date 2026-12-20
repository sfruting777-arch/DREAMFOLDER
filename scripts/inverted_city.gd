extends Node3D
# Test landmark: distant city and land upside down over the bridge.
const FACADES=preload("res://shaders/inverted_city.gdshader")
var rng := RandomNumberGenerator.new()
var transforms: Array[Transform3D] = []
var colors: Array[Color] = []

func _ready() -> void:
	rng.seed=294
	build_land()
	build_district()

func surface_height(x: float,z: float) -> float:
	var edge=clampf(sqrt(pow(x/126.0,2)+pow(z/68.0,2)),0,1)
	return 0.55*sin(x*0.042)+0.6*cos(z*0.065)+5.5*pow(edge,4)*sin(z*0.12+x*0.031)

func river_x(z: float) -> float:
	return 22.0+sin(z*0.047)*19.0

func land_point(r: float,a: float) -> Vector3:
	var irregular=1.0+0.07*sin(a*5.0)+0.035*cos(a*9.0)
	var x=126.0*r*cos(a)*irregular
	var z=70.0*r*sin(a)*irregular
	return Vector3(x,surface_height(x,z),z)

func land_color(p: Vector3) -> Color:
	var field=0.5+0.5*sin(p.x*0.12+cos(p.z*0.17))*cos(p.z*0.10)
	var col=Color("#3d5345").lerp(Color("#8a8060"),field)
	if absf(p.x-river_x(p.z))<6.5:
		col=Color("#304b59")
	return col

func tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	for p in [a,b,c]:
		st.set_color(col)
		st.add_vertex(p)

func add_surface(st: SurfaceTool) -> void:
	var mesh=MeshInstance3D.new()
	mesh.mesh=st.commit()
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=material
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

func build_land() -> void:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(15):
		for segment in range(96):
			var a=TAU*float(segment)/96.0
			var b=TAU*float(segment+1)/96.0
			var r0=float(ring)/15.0
			var r1=float(ring+1)/15.0
			var p0=land_point(r0,a)
			var p1=land_point(r1,a)
			var p2=land_point(r1,b)
			var p3=land_point(r0,b)
			var col=land_color((p0+p1+p2+p3)*0.25)
			tri(st,p0,p1,p2,col)
			tri(st,p0,p2,p3,col)
	add_surface(st)
	# A coherent blue river winds through the ground, between two districts.
	var river=SurfaceTool.new()
	river.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(58):
		var z0=-58.0+i*2.0
		var z1=z0+2.0
		var x0=river_x(z0)
		var x1=river_x(z1)
		var a=Vector3(x0-4.8,surface_height(x0-4.8,z0)+0.14,z0)
		var b=Vector3(x0+4.8,surface_height(x0+4.8,z0)+0.14,z0)
		var c=Vector3(x1+4.8,surface_height(x1+4.8,z1)+0.14,z1)
		var d=Vector3(x1-4.8,surface_height(x1-4.8,z1)+0.14,z1)
		tri(river,a,b,c,Color("#476b7a"))
		tri(river,a,c,d,Color("#3c6173"))
	add_surface(river)

func block(pos: Vector3,size: Vector3,col: Color) -> void:
	transforms.append(Transform3D(Basis.IDENTITY.scaled(size),pos))
	colors.append(col)

func build_district() -> void:
	var roads=SurfaceTool.new()
	roads.begin(Mesh.PRIMITIVE_TRIANGLES)
	var road_color=Color("#ac9f82")
	for ix in range(-5,6):
		for iz in range(-3,4):
			var x=ix*17.0
			var z=iz*15.0
			if pow(x/112.0,2)+pow(z/58.0,2)>0.91: continue
			if absf(x-river_x(z))<14.0: continue
			# Paved blocks have open roads around them and grouped buildings.
			var a=Vector3(x-6.8,surface_height(x-6.8,z-6.0)+0.12,z-6.0)
			var b=Vector3(x+6.8,surface_height(x+6.8,z-6.0)+0.12,z-6.0)
			var c=Vector3(x+6.8,surface_height(x+6.8,z+6.0)+0.12,z+6.0)
			var d=Vector3(x-6.8,surface_height(x-6.8,z+6.0)+0.12,z+6.0)
			tri(roads,a,b,c,road_color)
			tri(roads,a,c,d,road_color)
			for n in range(2 if rng.randf()>0.20 else 1):
				var bx=x+(-3.5 if n==0 else 3.5)
				var bz=z+rng.randf_range(-1.8,1.8)
				var w=rng.randf_range(4.2,6.3)
				var depth=rng.randf_range(5.6,9.4)
				var h=rng.randf_range(5.5,18.0)
				if rng.randf()<0.13: h+=rng.randf_range(8,15)
				var ground=surface_height(bx,bz)
				var tint=Color("#a49b87").lerp(Color("#766d66"),rng.randf())
				block(Vector3(bx,ground+h*0.5-0.15,bz),Vector3(w,h,depth),tint)
				block(Vector3(bx,ground+h+0.45,bz),Vector3(w*0.78,1.0,depth*0.78),Color("#c4b69d"))
	add_surface(roads)
	# A single multimesh draws all the far buildings and roof caps.
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=BoxMesh.new()
	mm.instance_count=transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
		mm.set_instance_color(i,colors[i])
	var inst=MultiMeshInstance3D.new()
	inst.multimesh=mm
	var mat=ShaderMaterial.new()
	mat.shader=FACADES
	inst.material_override=mat
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
