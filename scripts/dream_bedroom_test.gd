extends Node3D
## Independent native bedroom art/first-person prototype. No dependence on chapters.
const HERO = preload("res://assets/hero/nomad.gltf")
var cam: Camera3D
var yaw := 0.0
var pitch := -0.055
var move_id := -1
var look_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var joystick: Control
var knob: Panel
var curtains: Array[MeshInstance3D] = []
var sleeper: Node3D
var lamp: OmniLight3D
var elapsed := 0.0
var fps_label: Label
var wood: Material
var floor_wood: Material
var plaster: Material
var linen: Material
var duvet: Material
var upholstery: Material
var blue: Material
var brass: Material
var trim: Material
var white: Material
var rug: Material
var blocked: Array[Rect2] = []

const SURFACE_SHADER = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.4,0.3,0.2,1.0);
uniform int kind = 0;
uniform float rough = 0.8;
varying vec3 pos;
float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
 vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){ pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
 float n = noise3(pos*17.0);
 float detail = noise3(pos*92.0);
 float a = 1.0;
 if(kind==1){
  float grain=noise3(vec3(pos.x*31.0,pos.y*7.0,pos.z*2.1));
  float line=sin(pos.x*95.0+grain*7.0+noise3(pos*3.0)*3.0);
  a=0.83+0.22*grain+line*0.041+detail*0.10;
 }else if(kind==2){
  a=0.96+n*0.045+detail*0.025;
 }else if(kind==3){
  float weave=sin(pos.x*800.0)*sin(pos.z*800.0+pos.y*650.0);
  a=0.91+n*0.13+0.025*weave;
 }else if(kind==4){
  float e=min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
  float b=1.0-smoothstep(0.006,0.010,abs(e-0.055));
  b+=1.0-smoothstep(0.005,0.010,abs(e-0.075));
  a=0.94+n*0.055+detail*0.06+b*0.17;
 }
 ALBEDO=base_color.rgb*a; ROUGHNESS=rough;
}
"""
const SKY_SHADER = """
shader_type spatial;
render_mode unshaded, cull_disabled;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 p=UV; vec2 d=(p-vec2(0.40,0.46))*vec2(1.50,1.0);
 float r=length(d); float moon=1.0-smoothstep(0.078,0.081,r);
 vec3 c=mix(vec3(0.065,0.13,0.24),vec3(0.008,0.021,0.062),1.0-p.y);
 c+=vec3(0.08,0.16,0.33)*exp(-r*16.0);
 float crater=0.55+noise2(d*76.0)*0.30+noise2(d*180.0)*0.13;
 c=mix(c,vec3(0.76,0.84,0.96)*crater+vec3(0.17),moon);
 float clouds=smoothstep(0.58,0.80,noise2(p*vec2(7.0,18.0))+noise2(p*vec2(18.0,34.0))*0.19);
 c=mix(c,vec3(0.13,0.18,0.26),clouds*0.30*(1.0-moon));
 vec2 cell=floor(p*vec2(190,130)); float st=step(0.997,hash(cell))* (1.0-smoothstep(0.07,0.20,length(fract(p*vec2(190,130))-0.5)));
 c+=vec3(st)*0.40*(1.0-moon);
 ALBEDO=c;
}
"""
func _ready() -> void:
	name = "DreamBedroomTest"
	_make_materials()
	_make_room()
	_make_window()
	_make_bed()
	_make_furniture()
	_make_light()
	_make_player()
	_make_ui()
	if OS.has_feature("editor") and "--bedroom-smoke" in OS.get_cmdline_user_args():
		print("BEDROOM_READY ", get_child_count())

func _mat(color: Color, roughness := 0.7, metal := 0.0, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metal
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func _surface(color: Color, kind: int, roughness: float, shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("rough", roughness)
	return m

func _make_materials() -> void:
	var sh := Shader.new()
	sh.code = SURFACE_SHADER
	wood = _surface(Color("#674432"), 1, 0.48, sh)
	floor_wood = _surface(Color("#997656"), 1, 0.55, sh)
	plaster = _surface(Color("#a89c8b"), 2, 0.93, sh)
	linen = _surface(Color("#e2d8c5"), 3, 0.92, sh)
	duvet = _surface(Color("#c3b9a7"), 3, 0.88, sh)
	upholstery = _surface(Color("#8d857b"), 3, 0.9, sh)
	blue = _surface(Color("#52677c"), 3, 0.92, sh)
	rug = _surface(Color("#7a7c78"), 4, 0.98, sh)
	brass = _mat(Color("#b79259"), 0.36, 0.72)
	trim = _mat(Color("#393932"), 0.5)
	white = _mat(Color("#e0d9cb"), 0.82)

func _mesh(n: String, mesh: Mesh, p: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)
	mi.position = p
	return mi

func _box(n: String, p: Vector3, s: Vector3, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var furniture := n.begins_with("Dresser") or n.begins_with("Nightstand") or n.begins_with("DrawerPull") or n.begins_with("BedFrame") or n.begins_with("UpholsteredBed") or n.begins_with("Headboard") or n.begins_with("WallFrame")
	if furniture:
		return _mesh(n,_rounded_box(s,minf(0.023,minf(s.x,minf(s.y,s.z))*0.32)),p,m,parent)
	var b := BoxMesh.new()
	b.size = s
	return _mesh(n, b, p, m, parent)

func _rounded_box(size: Vector3,r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size*0.5
	var inner := half-Vector3.ONE*r
	var axes := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for axis in range(3):
		for side in [-1,1]:
			var n: Vector3=axes[axis]*side
			var u: Vector3=axes[(axis+1)%3]
			var v: Vector3=n.cross(u)
			var hu: float=half.dot(u.abs())
			var hv: float=half.dot(v.abs())
			var hn: float=half.dot(n.abs())
			var us: Array[float]=[-hu,-hu+r*0.18,-hu+r*0.5,-hu+r,hu-r,hu-r*0.5,hu-r*0.18,hu]
			var vs: Array[float]=[-hv,-hv+r*0.18,-hv+r*0.5,-hv+r,hv-r,hv-r*0.5,hv-r*0.18,hv]
			for i in range(7):
				for j in range(7):
					for ij in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
						var fp: Vector3=n*hn+u*us[ij.x]+v*vs[ij.y]
						var q := fp.clamp(-inner,inner)
						var normal := (fp-q).normalized()
						st.set_normal(normal)
						st.set_uv(Vector2(float(ij.x)/7.0,float(ij.y)/7.0))
						st.add_vertex(q+normal*r)
	st.index()
	return st.commit()

func _sphere(n: String, p: Vector3, s: Vector3, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radial_segments = 32
	b.rings = 16
	b.radius = 0.5
	b.height = 1.0
	var o := _mesh(n,b,p,m,parent)
	o.scale = s
	return o

func _cylinder(n: String,p: Vector3, radius: float,h: float,m: Material,top := -1.0,parent: Node3D = self) -> MeshInstance3D:
	var b := CylinderMesh.new()
	b.bottom_radius = radius
	b.top_radius = radius if top < 0.0 else top
	b.height = h
	b.radial_segments = 32
	return _mesh(n,b,p,m,parent)

func _make_room() -> void:
	_box("FloorBase",Vector3(0,-0.12,0),Vector3(6.6,0.22,7.2),trim)
	var random := RandomNumberGenerator.new()
	random.seed = 1234
	# Staggered oak planks, batched by five shades (five draw calls).
	var batches: Array = [[],[],[],[],[]]
	for j in range(23):
		var x := -3.19 + j*0.286
		var z := -3.6
		var i := 0
		while z < 3.59:
			var length := minf(3.6-z, 0.55+float((j*31+i*17)%91)*0.009)
			var tr := Transform3D(Basis.from_scale(Vector3(0.282,0.026,length-0.006)),Vector3(x,0.006,z+length/2))
			batches[random.randi_range(0,4)].append(tr)
			z += length
			i += 1
	for i in range(5):
		var m := floor_wood.duplicate() as ShaderMaterial
		var c := Color("#997656") * (0.87+0.06*i)
		c.a = 1.0
		m.set_shader_parameter("base_color",c)
		_batch_boxes("OakPlanks",batches[i],m)
	_box("Ceiling",Vector3(0,3.36,0),Vector3(6.6,0.17,7.2),white)
	_box("LeftWall",Vector3(-3.3,1.65,0),Vector3(0.20,3.3,7.2),plaster)
	_box("RightWall",Vector3(3.3,1.65,0),Vector3(0.20,3.3,7.2),plaster)
	_box("EntryWall",Vector3(0,1.65,3.6),Vector3(6.6,3.3,0.2),plaster)
	# Actual aperture in the window wall, x -2.7 through 0.85.
	_box("WindowWallLeft",Vector3(-2.99,1.65,-3.6),Vector3(0.62,3.3,0.2),plaster)
	_box("WindowWallRight",Vector3(2.075,1.65,-3.6),Vector3(2.45,3.3,0.2),plaster)
	_box("WindowLintel",Vector3(-0.925,3.16,-3.6),Vector3(3.55,0.28,0.2),plaster)
	_box("WindowApron",Vector3(-0.925,0.25,-3.6),Vector3(3.55,0.5,0.2),plaster)
	for x in [-3.17,3.17]:
		_box("Baseboard",Vector3(x,0.075,0),Vector3(0.07,0.15,7.0),white)
		_box("CeilingCove",Vector3(x,3.19,0),Vector3(0.12,0.15,7.0),white)
	_box("BaseboardEntry",Vector3(0,0.075,3.47),Vector3(6.4,0.15,0.07),white)
	_box("BaseboardWindow",Vector3(0,0.075,-3.47),Vector3(6.4,0.15,0.07),white)
	_box("EntryDoorFrame",Vector3(-0.8,1.12,3.47),Vector3(1.10,2.25,0.09),wood)
	_box("EntryDoor",Vector3(-0.8,1.09,3.40),Vector3(0.98,2.12,0.06),wood)
	for y in [0.50,1.55]:
		_box("DoorPanel",Vector3(-0.80,y,3.36),Vector3(0.73,0.80,0.028),trim)
	_sphere("DoorHandle",Vector3(-0.42,1.04,3.30),Vector3(0.08,0.08,0.12),brass)
	_box("WovenRug",Vector3(0,0.035,0.7),Vector3(3.9,0.036,4.25),rug)
	var fringes: Array[Transform3D] = []
	for i in range(48):
		var x := -1.89 + i*0.08
		for z in [-1.47,2.87]:
			var basis := Basis(Vector3.UP,sin(i*5.7)*0.17).scaled(Vector3(0.022,0.025,0.14))
			fringes.append(Transform3D(basis,Vector3(x,0.045,z)))
	_batch_boxes("RugFringe",fringes,linen)

func _batch_boxes(n: String, transforms: Array, m: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	add_child(mi)

func _make_window() -> void:
	var sky_mat := ShaderMaterial.new()
	var sky_shader := Shader.new()
	sky_shader.code = SKY_SHADER
	sky_mat.shader = sky_shader
	var backdrop := QuadMesh.new()
	backdrop.size = Vector2(15,10)
	_mesh("NightSky",backdrop,Vector3(-1.05,3.5,-11.0),sky_mat)
	# Distant silhouettes, not a flat room backdrop.
	var tree_mat := _mat(Color("#101b26"),1.0)
	tree_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(12):
		var x := -8.0+i*1.2
		var h := 1.6 + sin(i*2.29)*0.54
		_cylinder("TreeTrunk",Vector3(x,h*0.40,-8.7),0.045,h*0.94,tree_mat)
		for j in range(3):
			var cone := _cylinder("PineSilhouette",Vector3(x,0.72+h*0.29+j*0.39,-8.7),0.53-j*0.1,0.86,tree_mat,0.0)
			cone.rotation.y = i*0.4
	_box("ExteriorGround",Vector3(0,-0.5,-8.5),Vector3(18,0.3,8),tree_mat)
	var frame := _mat(Color("#343a3d"),0.47)
	for x in [-2.68,-0.925,0.83]:
		_box("WindowMullion",Vector3(x,1.76,-3.48),Vector3(0.072,2.52,0.18),frame)
	for y in [0.50,1.66,3.02]:
		_box("WindowCrossbar",Vector3(-0.925,y,-3.48),Vector3(3.58,0.07,0.18),frame)
	_box("WindowSill",Vector3(-0.925,0.50,-3.37),Vector3(3.69,0.11,0.40),white)
	var rail := _cylinder("CurtainRod",Vector3(-0.925,3.12,-3.27),0.026,4.0,brass)
	rail.rotation.z = PI/2
	for x in [-2.94,1.09]:
		_sphere("RodFinial",Vector3(x,3.12,-3.27),Vector3(0.10,0.10,0.10),brass)
	for side in [-1,1]:
		var mi := _curtain(side)
		curtains.append(mi)

func _curtain(side: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nx := 48
	var ny := 32
	for j in range(ny):
		for i in range(nx):
			var a := Vector2(float(i)/nx,float(j)/ny)
			var b := Vector2(float(i+1)/nx,float(j)/ny)
			var c := Vector2(float(i)/nx,float(j+1)/ny)
			var d := Vector2(float(i+1)/nx,float(j+1)/ny)
			for uv in [a,c,b,b,c,d]:
				var width := 0.66+0.28*pow(abs(uv.y-0.52)*2.0,1.8)
				var x: float = -0.925+side*(1.29+uv.x*width)
				var y: float = 3.08-uv.y*2.98
				var z := -3.23+0.057*sin(uv.x*TAU*4.0+uv.y*0.5)+0.036*sin(uv.y*PI)
				st.set_uv(uv)
				st.add_vertex(Vector3(x,y,z))
	st.index()
	st.generate_normals()
	return _mesh("VelvetCurtain",st.commit(),Vector3.ZERO,blue)

func _pillow(n: String,p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nu := 64
	var nv := 32
	for j in range(nv):
		for i in range(nu):
			var a:=Vector2(float(i)/nu,float(j)/nv)
			var b:=Vector2(float(i+1)/nu,float(j)/nv)
			var c:=Vector2(float(i)/nu,float(j+1)/nv)
			var d:=Vector2(float(i+1)/nu,float(j+1)/nv)
			for uv in [a,b,c,b,d,c]:
				var theta: float = uv.x*TAU
				var phi: float = uv.y*PI
				var x: float = sin(phi)*cos(theta)
				var z: float = sin(phi)*sin(theta)
				var y: float = cos(phi)
				var pp := Vector3(signf(x)*pow(absf(x),0.46)*s.x/2,signf(y)*pow(absf(y),0.72)*s.y/2,signf(z)*pow(absf(z),0.48)*s.z/2)
				pp.y += 0.0025*sin(x*11.0+z*6.0)*sin(phi)
				st.set_uv(uv)
				st.add_vertex(pp)
	st.index()
	st.generate_normals()
	return _mesh(n,st.commit(),p,m)

func _make_bed() -> void:
	var bx := 1.61
	var bz := -0.70
	# Rounded, upholstered appearance from layered shapes and soft tufting.
	for x in [bx-0.80,bx+0.80]:
		for z in [bz-1.05,bz+1.05]:
			_cylinder("BedLeg",Vector3(x,0.15,z),0.045,0.28,wood)
	_box("BedFrame",Vector3(bx,0.38,bz),Vector3(1.88,0.40,2.53),wood)
	_box("UpholsteredBed",Vector3(bx,0.53,bz),Vector3(1.83,0.35,2.48),upholstery)
	_pillow("Mattress",Vector3(bx,0.77,bz),Vector3(1.85,0.31,2.45),linen)
	_box("HeadboardFrame",Vector3(bx,1.03,-1.96),Vector3(2.03,1.56,0.16),wood)
	_box("Headboard",Vector3(bx,1.1,-1.85),Vector3(1.86,1.35,0.12),upholstery)
	for i in range(8):
		var x := bx-0.80+i*0.229
		_pillow("HeadboardChannel",Vector3(x,1.17,-1.76),Vector3(0.232,1.19,0.18),upholstery)
	for x in [bx-0.44,bx+0.44]:
		var pillow := _pillow("LinenPillow",Vector3(x,0.98,-1.48),Vector3(0.83,0.22,0.53),linen)
		pillow.rotation.y = (x-bx)*0.16
	# Existing hero model, resting under the duvet. Model forward is +Z.
	sleeper = HERO.instantiate() as Node3D
	sleeper.name = "SleepingHero"
	add_child(sleeper)
	sleeper.position = Vector3(bx+0.24,1.035,0.19)
	sleeper.rotation.x = -PI/2
	# Lie on back: rotate around X so face points upward and head goes toward headboard.
	for node in sleeper.find_children("*","AnimationPlayer",true,false):
		var ap := node as AnimationPlayer
		ap.stop()
		ap.active = false
	# Full sheet/blanket shape, covers arms and clothing. Smooth modeled folds.
	_blanket(bx,bz)
	blocked.append(Rect2(bx-1.04,bz-1.39,2.08,2.78))

func _blanket(bx: float,bz: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nx := 84
	var nz := 88
	for j in range(nz):
		for i in range(nx):
			var a:=Vector2(float(i)/nx,float(j)/nz)
			var b:=Vector2(float(i+1)/nx,float(j)/nz)
			var c:=Vector2(float(i)/nx,float(j+1)/nz)
			var d:=Vector2(float(i+1)/nx,float(j+1)/nz)
			for uv in [a,c,b,b,c,d]:
				var xx: float=(uv.x-0.5)*2.13
				# Neck edge leaves the head and pillow uncovered. One large soft body volume.
				var zz: float=-1.24+uv.y*2.08
				var edge: float=smoothstep(0.87,1.065,absf(xx))
				var foot: float=smoothstep(0.86,1.0,uv.y)
				var center: float=0.24
				var width: float=0.54-0.18*smoothstep(0.48,0.93,uv.y)
				var body: float=0.31*exp(-pow(absf(xx-center)/width,4.0))
				var taper: float=0.65+0.35*sin(uv.y*PI)
				var folds: float=0.014*sin(xx*14.0+sin(zz*4.0)*1.2)+0.007*sin(zz*12.0+xx*5.0)
				var drape: float=0.014*sin(zz*21.0)*edge
				var yy: float=0.96+body*taper+folds+drape-0.26*edge-0.22*foot
				st.set_uv(uv)
				st.add_vertex(Vector3(bx+xx,yy,zz))
	st.index()
	st.generate_normals()
	_mesh("SculptedLinenDuvet",st.commit(),Vector3.ZERO,duvet)
	# folded throw lies across the foot, rather than floating across the blanket.
	_pillow("FoldedBlueThrow",Vector3(bx,0.99,0.59),Vector3(1.87,0.07,0.28),blue)

func _make_furniture() -> void:
	var tx := 0.21
	var tz := -1.64
	# Nightstand / brass drawer pulls.
	_box("NightstandBody",Vector3(tx,0.42,tz),Vector3(0.57,0.70,0.57),wood)
	_box("NightstandTop",Vector3(tx,0.79,tz),Vector3(0.62,0.075,0.62),wood)
	for y in [0.27,0.50,0.67]:
		_box("NightstandDrawer",Vector3(tx,y,tz+0.30),Vector3(0.51,0.16,0.035),wood)
		_box("DrawerPull",Vector3(tx,y,tz+0.332),Vector3(0.13,0.026,0.045),brass)
	_cylinder("LampBase",Vector3(tx,0.844,tz-0.13),0.115,0.042,brass)
	_cylinder("LampStem",Vector3(tx,1.03,tz-0.13),0.024,0.37,brass)
	var shade := _mat(Color("#e7caa1"),0.92,0.0,0.24)
	_cylinder("LinenLampShade",Vector3(tx,1.26,tz-0.13),0.19,0.28,shade,0.125)
	_cylinder("ShadeLowerTrim",Vector3(tx,1.12,tz-0.13),0.192,0.015,brass)
	_make_book(Vector3(tx-0.10,0.844,tz+0.15))
	# Water glass, opaque tinted glass approximation avoids expensive screen refraction.
	var glass := _mat(Color("#9bb7c3"),0.16,0.15)
	_cylinder("WaterGlass",Vector3(tx+0.19,0.91,tz+0.13),0.048,0.14,glass,0.053)
	blocked.append(Rect2(tx-0.38,tz-0.38,0.76,0.76))
	# Reading chair by the window.
	var chair := Vector3(-2.18,0,-2.12)
	for x in [-0.30,0.30]:
		for z in [-0.30,0.30]:
			_cylinder("ChairLeg",chair+Vector3(x,0.17,z),0.038,0.34,wood)
	_pillow("ChairSeat",chair+Vector3(0,0.46,0),Vector3(0.77,0.25,0.77),blue)
	_pillow("ChairBack",chair+Vector3(0,0.83,-0.36),Vector3(0.77,0.90,0.21),blue)
	for x in [-0.38,0.38]:
		_pillow("ChairArm",chair+Vector3(x,0.70,0),Vector3(0.18,0.33,0.77),blue)
	_pillow("ChairCushion",chair+Vector3(0.03,0.76,-0.23),Vector3(0.39,0.42,0.15),linen)
	blocked.append(Rect2(-2.66,-2.60,0.96,0.96))
	# Round side table and a couple of books.
	_cylinder("ReadingTableFoot",Vector3(-1.25,0.07,-2.40),0.24,0.08,wood)
	_cylinder("ReadingTableStem",Vector3(-1.25,0.36,-2.40),0.055,0.57,wood)
	_cylinder("ReadingTableTop",Vector3(-1.25,0.67,-2.40),0.29,0.06,wood)
	_box("ReadingBook",Vector3(-1.25,0.73,-2.40),Vector3(0.25,0.045,0.18),blue)
	blocked.append(Rect2(-1.58,-2.73,0.66,0.66))
	# Dresser, framed art, stacked books by the door.
	_box("Dresser",Vector3(-2.92,0.54,1.26),Vector3(0.56,1.0,1.42),wood)
	_box("DresserTop",Vector3(-2.92,1.06,1.26),Vector3(0.64,0.075,1.48),wood)
	for y in [0.26,0.52,0.80]:
		_box("DresserDrawer",Vector3(-2.61,y,1.26),Vector3(0.045,0.22,1.32),wood)
		for z in [0.90,1.62]:
			_box("DresserHandle",Vector3(-2.57,y,z),Vector3(0.065,0.027,0.15),brass)
	blocked.append(Rect2(-3.26,0.47,0.76,1.56))
	for i in range(3):
		var book := _box("StackedBook",Vector3(-2.92,1.12+0.044*i,1.57),Vector3(0.28,0.04,0.20),[blue,linen,wood][i])
		book.rotation.y = 0.2*i
	var vase := _sphere("CeramicVase",Vector3(-2.92,1.24,0.92),Vector3(0.20,0.31,0.20),white)
	_cylinder("VaseNeck",vase.position+Vector3(0,0.16,0),0.047,0.12,white)
	for i in range(6):
		var stem := _cylinder("DryStem",vase.position+Vector3(cos(i*2.4)*0.045,0.31,sin(i*2.4)*0.045),0.006,0.40,wood)
		stem.rotation.z = sin(i*2.4)*0.24
		stem.rotation.x = cos(i*2.4)*0.24
	for i in range(2):
		_box("WallFrame",Vector3(3.16,2.05,0.18+i*0.96),Vector3(0.08,0.72,0.62),wood)
		_box("ArtMat",Vector3(3.105,2.05,0.18+i*0.96),Vector3(0.03,0.64,0.54),linen)
		_box("ArtInset",Vector3(3.082,2.05,0.18+i*0.96),Vector3(0.015,0.40,0.33),[blue,duvet][i])

func _make_book(p: Vector3) -> void:
	var cover := _mat(Color("#27394a"),0.68)
	var paper := _mat(Color("#e4d8b8"),0.9)
	_box("DreamfolderBottomCover",p+Vector3(0,0.007,0),Vector3(0.245,0.017,0.33),cover)
	_box("DreamfolderPages",p+Vector3(0.009,0.033,0),Vector3(0.225,0.037,0.31),paper)
	_box("DreamfolderTopCover",p+Vector3(0,0.058,0),Vector3(0.245,0.017,0.33),cover)
	_box("DreamfolderSpine",p+Vector3(-0.121,0.032,0),Vector3(0.027,0.059,0.33),cover)
	for x in [-0.105,0.105]:
		_box("BookGoldBorder",p+Vector3(x,0.068,0),Vector3(0.004,0.003,0.29),brass)
	for z in [-0.146,0.146]:
		_box("BookGoldBorder",p+Vector3(0,0.068,z),Vector3(0.21,0.003,0.004),brass)
	_box("RibbonBookmark",p+Vector3(0.035,0.045,0.179),Vector3(0.017,0.004,0.079),_mat(Color("#a24838")))
	var label := Label3D.new()
	label.name = "DreamfolderTitle"
	label.text = "DREAMFOLDER"
	label.font_size = 80
	label.pixel_size = 0.00027
	label.outline_size = 0
	label.modulate = Color("#d9ba7a")
	label.no_depth_test = false
	label.shaded = false
	add_child(label)
	label.position = p+Vector3(0,0.069,-0.02)
	label.rotation.x = -PI/2

func _make_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111a2b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#899db8")
	env.ambient_light_energy = 0.18
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	# One large cool moon key and one warm practical; limit dynamic shadow passes.
	var moon := SpotLight3D.new()
	moon.name = "MoonlightThroughWindow"
	moon.light_color = Color("#b0ccff")
	moon.light_energy = 0.72
	moon.spot_range = 11.0
	moon.spot_angle = 51.0
	moon.spot_attenuation = 1.25
	moon.shadow_enabled = true
	add_child(moon)
	moon.position = Vector3(-1.6,2.90,-4.35)
	moon.look_at(Vector3(0.75,0.2,1.55))
	lamp = OmniLight3D.new()
	lamp.name = "WarmBedsideLight"
	lamp.light_color = Color("#ffd0a0")
	lamp.light_energy = 0.57
	lamp.omni_range = 3.2
	lamp.omni_attenuation = 1.25
	lamp.shadow_enabled = false
	add_child(lamp)
	lamp.position = Vector3(0.21,1.08,-1.77)
	# Faint bounce fill, no shadow cost.
	var fill := OmniLight3D.new()
	fill.light_color = Color("#b6c8ee")
	fill.light_energy = 0.08
	fill.omni_range = 7.0
	add_child(fill)
	fill.position = Vector3(-1.4,2.0,1.1)

func _make_player() -> void:
	cam = Camera3D.new()
	cam.name = "FirstPerson"
	cam.position = Vector3(-0.80,1.64,2.92)
	cam.fov = 70.0
	cam.near = 0.035
	cam.far = 35.0
	add_child(cam)
	cam.current = true
	yaw = -0.20
	_apply_view()

func _make_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	fps_label = Label.new()
	fps_label.text = "ROOM TEST"
	fps_label.modulate = Color(1,1,1,0.65)
	fps_label.position = Vector2(14,12)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fps_label)
	var hint := Label.new()
	hint.text = "LEFT: WALK    RIGHT: LOOK"
	hint.modulate = Color(1,1,1,0.53)
	hint.add_theme_font_size_override("font_size",16)
	canvas.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position += Vector2(14,-36)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick = Control.new()
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(joystick)
	joystick.visible = false
	var circle := Panel.new()
	var circle_style := StyleBoxFlat.new()
	circle_style.bg_color = Color(0.05,0.07,0.09,0.22)
	circle_style.border_color = Color(1,1,1,0.30)
	circle_style.set_border_width_all(2)
	circle_style.set_corner_radius_all(60)
	circle.add_theme_stylebox_override("panel",circle_style)
	circle.size = Vector2(120,120)
	circle.position = -circle.size/2
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(circle)
	knob = Panel.new()
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(1,1,1,0.35)
	knob_style.set_corner_radius_all(24)
	knob.add_theme_stylebox_override("panel",knob_style)
	knob.size = Vector2(48,48)
	knob.position = -knob.size/2
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(knob)

func _apply_view() -> void:
	cam.rotation = Vector3(pitch,yaw,0)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if e.position.x < get_viewport().get_visible_rect().size.x*0.48 and move_id < 0:
				move_id=e.index
				move_origin=e.position
				joystick.position=move_origin
				knob.position=-knob.size/2
				joystick.visible=true
			elif look_id < 0:
				look_id=e.index
		else:
			if e.index==move_id:
				move_id=-1
				move_vector=Vector2.ZERO
				joystick.visible=false
			if e.index==look_id:
				look_id=-1
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		if e.index==move_id:
			move_vector=((e.position-move_origin)/60.0).limit_length()
			knob.position=move_vector*40.0-knob.size/2
		elif e.index==look_id:
			_look(e.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_look((event as InputEventMouseMotion).relative)

func _look(relative: Vector2) -> void:
	yaw -= relative.x*0.0033
	pitch = clampf(pitch-relative.y*0.0033,-1.20,1.20)
	_apply_view()

func _free(p: Vector3) -> bool:
	if p.x < -2.96 or p.x > 2.96 or p.z < -3.17 or p.z > 3.20:
		return false
	for r in blocked:
		if r.grow(0.14).has_point(Vector2(p.x,p.z)):
			return false
	return true

func _process(delta: float) -> void:
	elapsed += delta
	if fps_label != null:
		fps_label.text = "ROOM TEST  |  %d FPS" % Engine.get_frames_per_second()
	var v := move_vector
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1.0
	v=v.limit_length()
	var d := (Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw))*1.35*delta
	var px:=cam.position+Vector3(d.x,0,0)
	if _free(px): cam.position=px
	var pz:=cam.position+Vector3(0,0,d.z)
	if _free(pz): cam.position=pz
	for i in range(curtains.size()):
		curtains[i].position.z = sin(elapsed*0.64+i*1.7)*0.018
