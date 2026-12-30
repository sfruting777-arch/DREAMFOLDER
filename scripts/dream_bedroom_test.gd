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
var book_root: Node3D
var turning_leaf: Node3D
var opening_cover: Node3D
var left_print: Node3D
var open_pose: Transform3D
var turn_waiting := false
var turn_started := false
var turn_button: Button
var interact: Button
var ending_active := false
var ending_clock := 0.0
var ending_from: Transform3D
var ending_near: Transform3D
var ending_page: Transform3D
var controls_hint: Label
var sleeper_base_y := 0.0
var serif: SystemFont
const ENDING_QUOTE := "We never truly know where dreams end… and reality begins."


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
void vertex(){
 if(kind==5){
  float chest=exp(-pow((UV.x-0.39)*5.2,2.0)-pow((UV.y-0.17)*5.3,2.0));
  VERTEX.y+=0.0045*sin(TIME*1.65)*chest;
 }
 pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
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
 }else if(kind==3 || kind==5){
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
	duvet = _surface(Color("#c3b9a7"), 5, 0.88, sh)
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
	var first := get_child_count()
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","Times New Roman","Noto Serif"])
	serif.font_weight = 400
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
		var pillow := _pillow("LinenPillow",Vector3(x,0.945,-1.48),Vector3(0.83,0.19,0.53),linen)
		pillow.rotation.y = (x-bx)*0.16
	# Existing hero model, resting under the duvet. Model forward is +Z.
	sleeper = HERO.instantiate() as Node3D
	sleeper.name = "SleepingHero"
	add_child(sleeper)
	sleeper.position = Vector3(bx+0.24,1.075,0.19)
	sleeper.rotation = Vector3(-PI/2,0,0)
	sleeper.rotate_object_local(Vector3.UP,0.12)
	# Lie on back: rotate around X so face points upward and head goes toward headboard.
	for node in sleeper.find_children("*","AnimationPlayer",true,false):
		var ap := node as AnimationPlayer
		ap.stop()
		ap.active = false
	_relax_sleep_pose()
	_make_sleeping_bust(bx)
	_blanket(bx,bz)
	_make_book(Vector3(bx-0.65,0.985,-0.34))
	var bed_nodes := get_children().slice(first)
	var bed_group := Node3D.new()
	bed_group.name = "BedAgainstRightWall"
	add_child(bed_group)
	bed_group.position = Vector3(bx,0,bz)
	for child in bed_nodes:
		if child is Node3D:
			child.reparent(bed_group,true)
	bed_group.position = Vector3(2.12,0,-2.11)
	bed_group.rotation.y = 0.0
	sleeper_base_y = sleeper.position.y
	blocked.append(Rect2(1.05,-3.50,2.14,2.78))

func _aim_bone(sk: Skeleton3D, bone: String, child: String, target: Vector3) -> void:
	var i := sk.find_bone("mixamorig_"+bone)
	var j := sk.find_bone("mixamorig_"+child)
	if i < 0 or j < 0: return
	var t := sk.get_bone_global_pose(i)
	var d := (sk.get_bone_global_pose(j).origin-t.origin).normalized()
	if d.length_squared() < 0.001: return
	t.basis = Basis(Quaternion(d,target.normalized()))*t.basis
	sk.set_bone_global_pose(i,t)
	sk.force_update_all_bone_transforms()

func _relax_sleep_pose() -> void:
	for n in sleeper.find_children("*","Skeleton3D",true,false):
		var sk := n as Skeleton3D
		# Elbows and wrists rest alongside the body, rather than through the duvet.
		for side in ["Left","Right"]:
			var sign_x := 1.0 if side == "Left" else -1.0
			_aim_bone(sk,side+"Arm",side+"ForeArm",Vector3(sign_x*0.13,-1.0,-0.12))
			_aim_bone(sk,side+"ForeArm",side+"Hand",Vector3(-sign_x*0.38,-0.91,0.03))
		var h := sk.find_bone("mixamorig_Head")
		if h >= 0:
			var t := sk.get_bone_global_pose(h)
			t.basis = Basis(Vector3.UP,0.18)*t.basis
			sk.set_bone_global_pose(h,t)
			sk.force_update_all_bone_transforms()

func _make_sleeping_bust(bx: float) -> void:
	# Keep the original skinned face, hair and upper neck only. The body is
	# covered by the duvet; replace the visible costume with a clean cotton top.
	for n in sleeper.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		var src := mi.mesh
		if src == null: continue
		var out := ArrayMesh.new()
		for surface in range(src.get_surface_count()):
			var arrays := src.surface_get_arrays(surface)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var old: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0,old.size(),3):
				var a := v[old[i]]
				var b := v[old[i+1]]
				var c := v[old[i+2]]
				var center := (a+b+c)/3.0
				if center.y>=1.535 and absf(center.x)<0.103:
					keep.append(old[i])
					keep.append(old[i+1])
					keep.append(old[i+2])
			if keep.is_empty(): continue
			arrays[Mesh.ARRAY_INDEX]=keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var original := src.surface_get_material(surface) as StandardMaterial3D
			if original != null:
				var face := ShaderMaterial.new()
				var shader := Shader.new()
				shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin_tex: source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D detail_tex: hint_normal,filter_linear_mipmap,repeat_disable;
vec4 lid(vec2 p,vec2 center,vec2 axis,vec2 rad,vec2 sample_at){
 vec2 d=p-center; vec2 q=vec2(dot(d,axis),dot(d,vec2(-axis.y,axis.x)));
 float mask=1.0-smoothstep(0.76,1.05,length(q/rad));
 vec3 skin=texture(skin_tex,(sample_at+q*0.10)/2048.0).rgb;
 float crease=(1.0-smoothstep(0.6,1.9,abs(q.y-1.3*(1.0-pow(clamp(q.x/rad.x,-1.0,1.0),2.0)))))*(1.0-smoothstep(rad.x*0.65,rad.x*0.95,abs(q.x)));
 return vec4(mix(skin,skin*0.47,crease*0.84),mask);
}
void fragment(){
 vec2 p=UV*2048.0; vec3 color=texture(skin_tex,UV).rgb;
 vec4 l=lid(p,vec2(1331.6,243.6),normalize(vec2(0.18,1.0)),vec2(16.9,10.6),vec2(1347.0,245.0));
 vec4 r=lid(p,vec2(1723.0,1951.0),normalize(vec2(1.0,-0.12)),vec2(15.7,9.9),vec2(1725.0,1938.0));
 ALBEDO=mix(mix(color,l.rgb,l.a),r.rgb,r.a);
 ROUGHNESS=0.76; SPECULAR=0.25;
 NORMAL_MAP=texture(detail_tex,UV).rgb;
 NORMAL_MAP_DEPTH=0.55*(1.0-max(l.a,r.a));
}
"""
				face.shader=shader
				face.set_shader_parameter("skin_tex",original.albedo_texture)
				face.set_shader_parameter("detail_tex",original.normal_texture)
				out.surface_set_material(out.get_surface_count()-1,face)
		if out.get_surface_count()>0:
			mi.mesh=out
			mi.material_override=null
	# Small neck and a white cotton shirt resting above the mattress.
	var cotton := _mat(Color("#eeeae2"),0.94)
	var skin := _mat(Color("#ae826d"),0.88)
	_pillow("SleepingNeck",Vector3(bx+0.24,1.10,-1.285),Vector3(0.118,0.13,0.24),skin)
	_pillow("WhiteCottonTshirt",Vector3(bx+0.24,1.025,-0.98),Vector3(0.47,0.25,0.65),cotton)
	var collar := TorusMesh.new()
	collar.inner_radius=0.057
	collar.outer_radius=0.069
	collar.rings=24
	collar.ring_segments=12
	var neckline := _mesh("CottonCrewNeck",collar,Vector3(bx+0.24,1.10,-1.245),cotton)
	neckline.rotation.x=PI/2
	for side in [-1.0,1.0]:
		var sleeve := _pillow("ShortCottonSleeve",Vector3(bx+0.24+side*0.225,1.01,-1.025),Vector3(0.18,0.19,0.29),cotton)
		sleeve.rotation.y=side*0.22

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
				var zz: float=-0.99+uv.y*1.80
				var edge: float=smoothstep(0.87,1.065,absf(xx))
				var foot: float=smoothstep(0.86,1.0,uv.y)
				var center: float=0.24
				var width: float=0.49-0.12*smoothstep(0.48,0.93,uv.y)
				var body: float=0.25*exp(-pow(absf(xx-center)/width,2.8))
				var taper: float=0.95-0.42*smoothstep(0.38,0.98,uv.y)
				var folds: float=0.009*sin(xx*12.0+sin(zz*4.0)*1.2)+0.006*sin(zz*9.0+xx*5.0)
				var drape: float=0.014*sin(zz*21.0)*edge
				var yy: float=0.96+body*taper+folds+drape-0.26*edge-0.22*foot
				st.set_uv(uv)
				st.add_vertex(Vector3(bx+xx,yy,zz))
	st.index()
	st.generate_normals()
	_mesh("SculptedLinenDuvet",st.commit(),Vector3.ZERO,duvet)
	# Remove intersecting throw; the continuous duvet drapes naturally.

func _make_furniture() -> void:
	var tx := 0.58
	var tz := -3.00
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

func _book_text(n: String, value: String, p: Vector3, px: float, size: int, color: Color, parent: Node3D) -> Label3D:
	var label := Label3D.new()
	label.name = n
	label.text = value
	label.font = serif
	label.font_size = size
	label.pixel_size = px
	label.outline_size = 0
	label.modulate = color
	label.shaded = false
	parent.add_child(label)
	label.position = p
	label.rotation.x = -PI/2
	return label

func _page_border(parent: Node3D, x: float, y: float, material: Material) -> void:
	for dx in [-0.123,0.123]:
		_box("FineRule",Vector3(x+dx,y,0),Vector3(0.0018,0.001,0.33),material,parent)
	for z in [-0.165,0.165]:
		_box("FineRule",Vector3(x,y,z),Vector3(0.247,0.001,0.0018),material,parent)

func _make_book(p: Vector3) -> void:
	book_root = Node3D.new()
	book_root.name = "DreamfolderBook"
	add_child(book_root)
	book_root.position = p
	book_root.rotation.y = -0.13
	var cover := _mat(Color("#243544"),0.72)
	var paper := _mat(Color("#eee0bf"),0.91,0.0,0.12)
	var ink := _mat(Color("#735a37"),0.95)
	_mesh("LeatherCover",_rounded_box(Vector3(0.28,0.017,0.40),0.005),Vector3(0.14,0.007,0),cover,book_root)
	_box("GoldSpine",Vector3(0,0.027,0),Vector3(0.016,0.042,0.401),brass,book_root)
	for x in [0.14]:
		_box("PageBlock",Vector3(x,0.028,0),Vector3(0.265,0.032,0.38),paper,book_root)
		for i in range(4):
			_box("PageEdge",Vector3(x,0.016+i*0.007,0.191),Vector3(0.264,0.001,0.001),ink,book_root)
		_page_border(book_root,x,0.045,ink)
	opening_cover=Node3D.new()
	opening_cover.name="OpeningCover"
	book_root.add_child(opening_cover)
	opening_cover.position=Vector3(0,0.063,0)
	_mesh("FrontHardcover",_rounded_box(Vector3(0.28,0.015,0.40),0.005),Vector3(0.14,0.043,0),cover,opening_cover)
	_box("FrontPageStack",Vector3(0.14,0.022,0),Vector3(0.265,0.035,0.38),paper,opening_cover)
	_page_border(opening_cover,0.14,0.052,brass)
	_book_text("DreamfolderTitle","DREAMFOLDER",Vector3(0.14,0.054,-0.008),0.00025,53,Color("#e2c58a"),opening_cover)
	_book_text("CoverEmblem","◇",Vector3(0.14,0.054,-0.09),0.00031,66,Color("#e2c58a"),opening_cover)
	left_print=Node3D.new()
	left_print.name="LeftPrintedPage"
	book_root.add_child(left_print)
	left_print.hide()
	_page_border(left_print,-0.14,0.064,ink)
	_book_text("InsideTitle","DREAMFOLDER",Vector3(-0.14,0.066,-0.135),0.00024,56,Color("#715335"),left_print)
	# Ink vignette of the final bedroom: moon at the window and a sleeping figure.
	# Lightweight printed artwork rather than a second live 3D camera.
	var picture := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded,cull_disabled;
float rect(vec2 p,vec2 c,vec2 r){vec2 d=abs(p-c)-r;return 1.0-smoothstep(0.0,0.008,max(d.x,d.y));}
void fragment(){
 vec2 p=UV; vec3 c=vec3(0.82,0.73,0.55);
 c=mix(c,vec3(0.27,0.32,0.35),rect(p,vec2(0.49,0.46),vec2(0.48,0.44)));
 c=mix(c,vec3(0.08,0.15,0.24),rect(p,vec2(0.31,0.32),vec2(0.24,0.25)));
 c=mix(c,vec3(0.93,0.87,0.69),1.0-smoothstep(0.102,0.109,length((p-vec2(0.25,0.22))*vec2(1.0,1.13))));
 float mull=rect(p,vec2(0.31,0.32),vec2(0.009,0.25))+rect(p,vec2(0.31,0.39),vec2(0.24,0.008));
 c=mix(c,vec3(0.30,0.25,0.18),clamp(mull,0.0,1.0));
 c=mix(c,vec3(0.38,0.25,0.17),rect(p,vec2(0.81,0.64),vec2(0.14,0.26)));
 c=mix(c,vec3(0.75,0.68,0.54),rect(p,vec2(0.70,0.74),vec2(0.27,0.12)));
 c=mix(c,vec3(0.57,0.43,0.30),1.0-smoothstep(0.045,0.05,length(p-vec2(0.83,0.64))));
 c=mix(c,vec3(0.83,0.76,0.59),rect(p,vec2(0.66,0.72),vec2(0.18,0.085)));
 float hatch=step(0.92,fract((p.x+p.y)*91.0));
 ALBEDO=c*(1.0-0.085*hatch);
}
"""
	picture.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.218,0.20)
	_mesh("PrintedBedroomIllustration",plane,Vector3(-0.14,0.065,0.005),picture,left_print)
	_book_text("ChapterCaption","The final dream",Vector3(-0.14,0.066,0.139),0.00021,40,Color("#715335"),left_print)
	_book_text("FinalWords","We never truly know\nwhere dreams end…\nand reality begins.",Vector3(0.14,0.048,-0.025),0.00037,48,Color("#55402a"),book_root)
	_book_text("FinalEnd","THE END",Vector3(0.14,0.048,0.105),0.00033,54,Color("#715335"),book_root)
	turning_leaf = Node3D.new()
	turning_leaf.name = "LastTurningPage"
	book_root.add_child(turning_leaf)
	turning_leaf.position = Vector3(0,0.072,0)
	_box("RibbonBookmark",Vector3(0.15,0.003,0.219),Vector3(0.017,0.003,0.085),_mat(Color("#a24838")),turning_leaf)
	_box("TurningPaper",Vector3(0.136,0.0,0),Vector3(0.269,0.004,0.374),paper,turning_leaf)
	_page_border(turning_leaf,0.14,0.003,ink)
	_book_text("LastChapter","CHAPTER II",Vector3(0.14,0.005,-0.112),0.00025,48,Color("#715335"),turning_leaf)
	_book_text("ChapterLines","⁂",Vector3(0.14,0.005,0.009),0.00028,58,Color("#55402a"),turning_leaf)
	_book_text("PageNumber","II",Vector3(0.14,0.005,0.145),0.00025,40,Color("#715335"),turning_leaf)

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
	lamp.position = Vector3(0.58,1.08,-3.13)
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
	yaw = -0.33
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
	controls_hint = hint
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
	interact = Button.new()
	interact.name = "ReadBook"
	interact.text = "◇   OPEN BOOK"
	interact.add_theme_font_size_override("font_size",24)
	interact.custom_minimum_size = Vector2(200,60)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("#273544")
	button_style.border_color = Color("#d8bc83")
	button_style.set_border_width_all(1)
	button_style.set_corner_radius_all(24)
	interact.add_theme_stylebox_override("normal",button_style)
	canvas.add_child(interact)
	interact.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	interact.offset_left = -110
	interact.offset_right = 110
	interact.offset_top = -136
	interact.offset_bottom = -76
	interact.visible = false
	interact.pressed.connect(_begin_ending)
	turn_button=Button.new()
	turn_button.name="TurnPage"
	turn_button.text="TURN PAGE  ›"
	turn_button.add_theme_font_size_override("font_size",24)
	turn_button.add_theme_stylebox_override("normal",button_style)
	canvas.add_child(turn_button)
	turn_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	turn_button.offset_left=-110
	turn_button.offset_right=110
	turn_button.offset_top=-136
	turn_button.offset_bottom=-76
	turn_button.hide()
	turn_button.pressed.connect(_turn_last_page)

func _can_read() -> bool:
	if ending_active or book_root == null: return false
	var diff := book_root.global_position-cam.global_position
	return Vector2(diff.x,diff.z).length()<1.8 and (-cam.global_basis.z).dot(diff.normalized())>0.46

func _begin_ending() -> void:
	if not _can_read(): return
	ending_active = true
	ending_clock = 0.0
	move_id=-1
	look_id=-1
	move_vector=Vector2.ZERO
	joystick.hide()
	interact.hide()
	fps_label.hide()
	controls_hint.hide()
	ending_from = cam.global_transform
	var bt := book_root.global_transform
	var up := -bt.basis.z.normalized()
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(0.35,viewport_size.x/maxf(viewport_size.y,1.0))
	var view_height := maxf(0.48,0.64/aspect)
	var open_height := view_height/(2.0*tan(deg_to_rad(cam.fov*0.5)))
	var final_height := maxf(0.43,0.32/aspect)/(2.0*tan(deg_to_rad(cam.fov*0.5)))
	ending_near=Transform3D(Basis.IDENTITY,bt*Vector3(0.14,0.10+maxf(0.38,open_height*0.76),0.0)).looking_at(bt*Vector3(0.14,0.10,0),up)
	open_pose=Transform3D(Basis.IDENTITY,bt*Vector3(0,0.065+open_height,0)).looking_at(bt*Vector3(0,0.065,0),up)
	ending_page=Transform3D(Basis.IDENTITY,bt*Vector3(0.14,0.048+final_height,0)).looking_at(bt*Vector3(0.14,0.048,0),up)

func _turn_last_page() -> void:
	if not turn_waiting or turn_started: return
	turn_started=true
	turn_waiting=false
	turn_button.hide()
	ending_clock=0.0

func _animate_ending(delta: float) -> void:
	if turn_waiting: return
	ending_clock+=delta
	var t := ending_clock
	if not turn_started:
		if t<1.45:
			cam.global_transform=ending_from.interpolate_with(ending_near,smoothstep(0.0,1.45,t))
		elif t<3.0:
			var k := smoothstep(1.45,3.0,t)
			opening_cover.rotation.z=PI*k
			cam.global_transform=ending_near.interpolate_with(open_pose,k)
			left_print.visible=k>0.94
		else:
			opening_cover.rotation.z=PI
			left_print.show()
			cam.global_transform=open_pose
			turn_waiting=true
			turn_button.show()
		return
	if t<1.45:
		cam.global_transform=open_pose
		turning_leaf.rotation.z=PI*smoothstep(0.0,1.45,t)
		for child in turning_leaf.get_children():
			if child is Label3D: child.visible=turning_leaf.rotation.z<PI/2
	elif t<2.90:
		turning_leaf.rotation.z=PI
		cam.global_transform=open_pose.interpolate_with(ending_page,smoothstep(1.45,2.90,t))
	else:
		cam.global_transform=ending_page
		turning_leaf.rotation.z=PI

func _apply_view() -> void:
	cam.rotation = Vector3(pitch,yaw,0)

func _input(event: InputEvent) -> void:
	if ending_active:
		if turn_waiting:
			if event is InputEventScreenTouch and event.pressed and turn_button.get_global_rect().has_point(event.position):
				_turn_last_page()
				get_viewport().set_input_as_handled()
			elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
				_turn_last_page()
		return
	if event is InputEventScreenTouch:
		var tap := event as InputEventScreenTouch
		if tap.pressed and interact.visible and interact.get_global_rect().has_point(tap.position):
			_begin_ending()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode==KEY_E:
			_begin_ending()
			return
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
	if sleeper != null:
		sleeper.position.y = sleeper_base_y+sin(elapsed*1.65)*0.002
	if ending_active:
		_animate_ending(delta)
		return
	interact.visible = _can_read()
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
