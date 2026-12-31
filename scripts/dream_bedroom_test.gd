extends Node3D
## Independent native bedroom art/first-person prototype. No dependence on chapters.
const HERO = preload("res://assets/hero/nomad.gltf")
const PORTAL_PAGE_ART = preload("res://assets/bedroom_art/oracle_portal.jpg")
@export var portal_preview := false
var cam: Camera3D
var yaw := 0.0
var pitch := -0.055
const WEB_TOUCH = preload("res://scripts/web_touch_controls.gd")
var web_touch = WEB_TOUCH.new()
var move_id := -1
var look_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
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
var interact: BookSeal
var arrival_active := false
var ending_active := false
var ending_clock := 0.0
var ending_from: Transform3D
var ending_near: Transform3D
var ending_page: Transform3D
var controls_hint: Label
var sleeper_base_y := 0.0
var serif: SystemFont
const ENDING_QUOTE := "We never truly know where dreams end… and reality begins."


# A compact, world-anchored variation of DREAMFOLDER's golden action seal.
class BookSeal extends Button:
	var age := 0.0
	const GOLD := Color("#e8b96c")
	const LIGHT := Color("#ffe2a2")

	func _process(delta: float) -> void:
		if visible:
			age+=delta
			queue_redraw()

	func _draw() -> void:
		var breath := 0.84+0.16*sin(age*2.6)
		draw_set_transform(size*0.5,0.0,Vector2.ONE*(size.x/110.0))
		# Soft contrast on linen, then two fine gold rings and four tiny diamonds.
		for i in range(5):
			draw_circle(Vector2.ZERO,49.0-float(i)*2.2,Color(0.035,0.043,0.055,0.06+0.015*i),true)
		draw_circle(Vector2.ZERO,37.0,Color(0.027,0.035,0.048,0.80),true)
		draw_arc(Vector2.ZERO,43.0,0.0,TAU,64,Color(GOLD,0.16*breath),4.0,true)
		draw_arc(Vector2.ZERO,39.0,0.0,TAU,64,GOLD,1.65,true)
		draw_arc(Vector2.ZERO,34.0,0.0,TAU,64,Color(GOLD,0.57),0.9,true)
		for i in range(4):
			var p:=Vector2(cos(i*PI*0.5),sin(i*PI*0.5))*43.0
			draw_polyline(PackedVector2Array([p+Vector2(0,-3),p+Vector2(3,0),p+Vector2(0,3),p+Vector2(-3,0),p+Vector2(0,-3)]),Color(LIGHT,breath),1.25,true)
		# An open book as the central glyph, with a crease and two page marks.
		var left:=PackedVector2Array([Vector2(0,-10),Vector2(-8,-15),Vector2(-21,-16),Vector2(-21,10),Vector2(-8,10),Vector2(0,16)])
		var right:=PackedVector2Array([Vector2(0,-10),Vector2(8,-15),Vector2(21,-16),Vector2(21,10),Vector2(8,10),Vector2(0,16)])
		draw_polyline(left,Color(GOLD,0.18),5.2,true)
		draw_polyline(right,Color(GOLD,0.18),5.2,true)
		draw_polyline(left,LIGHT,1.85,true)
		draw_polyline(right,LIGHT,1.85,true)
		draw_line(Vector2(0,-10),Vector2(0,16),LIGHT,1.6,true)
		for y in [-5.0,1.0]:
			draw_line(Vector2(-16,y-2),Vector2(-6,y),Color(GOLD,0.82),1.1,true)
			draw_line(Vector2(6,y),Vector2(16,y-2),Color(GOLD,0.82),1.1,true)

# High-contrast next-page seal, animated only while it is visible.
class PageTurnSeal extends Button:
	const GOLD := Color("#e9bd6c")
	const LIGHT := Color("#ffe4a6")
	var age := 0.0

	func _process(delta: float) -> void:
		if visible:
			age+=delta
			queue_redraw()

	func _draw() -> void:
		var phase:=fposmod(age*0.65,1.0)
		var breath:=0.5+0.5*cos(age*TAU*0.65)
		var pulse_scale:=1.0+0.09*breath
		draw_set_transform(size*0.5,0.0,Vector2.ONE*(size.x/100.0))
		# Expanding golden ripple and a restrained shadow on the pale paper.
		draw_circle(Vector2.ZERO,34.0+7.0*breath,Color(0.48,0.30,0.08,0.08+0.09*breath),true)
		draw_arc(Vector2.ZERO,34.0+13.0*phase,0.0,TAU,64,Color(GOLD,(1.0-phase)*0.9),2.1,true)
		draw_set_transform(size*0.5,0.0,Vector2.ONE*(size.x/100.0)*pulse_scale)
		draw_circle(Vector2.ZERO,31.0,Color("#172c46"),true)
		draw_arc(Vector2.ZERO,30.0,0.0,TAU,64,GOLD.lerp(LIGHT,breath),2.6,true)
		draw_arc(Vector2.ZERO,25.7,0.0,TAU,64,Color(GOLD,0.55+0.35*breath),1.1,true)
		# A bold right arrow, not a decorative ornament.
		draw_line(Vector2(-13,0),Vector2(12,0),LIGHT,3.4,true)
		draw_polyline(PackedVector2Array([Vector2(0,-12),Vector2(12,0),Vector2(0,12)]),LIGHT,3.4,true)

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
float fbm(vec2 p){return noise2(p)*0.54+noise2(p*2.13+7.1)*0.27+noise2(p*4.29+12.7)*0.13+noise2(p*8.6)*0.06;}
void fragment(){
 vec2 p=UV; vec2 d=(p-vec2(0.40,0.46))*vec2(1.50,1.0);
 float r=length(d); float moon=1.0-smoothstep(0.078,0.080,r);
 vec3 c=mix(vec3(0.092,0.157,0.243),vec3(0.008,0.018,0.047),1.0-smoothstep(0.06,0.93,p.y));
 c+=vec3(0.07,0.13,0.25)*exp(-r*15.0);
 vec2 grid=p*vec2(235.0,155.0); vec2 cell=floor(grid);
 float seed=hash(cell); vec2 starpos=vec2(hash(cell+8.1),hash(cell+16.3))*0.64+0.18;
 float st=step(0.986,seed)*(1.0-smoothstep(0.045,0.12,length(fract(grid)-starpos)));
 c+=vec3(0.53,0.67,0.91)*st*(0.65+0.35*sin(TIME*0.45+seed*300.0))*(1.0-moon);
 vec2 m=d/0.079;
 float maria=fbm(m*3.5+4.6);
 float stone=fbm(m*23.0+10.0);
 float crater=0.59+0.34*smoothstep(0.25,0.70,maria)+0.14*stone;
 vec2 cr=m*8.0; vec2 ci=floor(cr); vec2 cp=vec2(hash(ci),hash(ci+74.6))*0.6+0.2;
 float cd=length(fract(cr)-cp); float rad=0.10+hash(ci+5.0)*0.18;
 crater+=0.10*exp(-pow((cd-rad)*27.0,2.0))-0.11*(1.0-smoothstep(rad*0.38,rad,cd));
 float sphere_light=0.83+0.17*sqrt(max(0.0,1.0-dot(m,m)));
 c=mix(c,vec3(0.81,0.88,0.96)*crater*sphere_light+vec3(0.09),moon);
 // Two slowly moving, softly lit layers of real-time cloud cover.
 vec2 q=p*vec2(6.5,19.0)+vec2(TIME*0.014,0.0);
 float veil=fbm(q);
 float bands=0.62+0.38*sin(p.y*13.0+1.4);
 float cloud=smoothstep(0.51,0.77,veil)*bands;
 float wisps=smoothstep(0.57,0.77,fbm(p*vec2(10.0,36.0)-vec2(TIME*0.008,0.0)));
 float silver=exp(-r*8.0);
 c=mix(c,vec3(0.105,0.158,0.237)+vec3(0.18,0.20,0.25)*silver,cloud*0.53);
 c=mix(c,vec3(0.19,0.24,0.33),wisps*0.18);
 ALBEDO=c;
}
"""
const FOREST_SHADER = """
shader_type spatial;
render_mode unshaded,cull_disabled;
void vertex(){
 float strength=UV.x*UV.x;
 VERTEX.x+=strength*(sin(TIME*0.74+UV.y)*0.055+sin(TIME*1.23+UV.y*2.2)*0.020);
 VERTEX.z+=strength*sin(TIME*0.58+UV.y)*0.022;
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
func _ready() -> void:
	if OS.has_feature("web"):
		web_touch.configure()
		get_window().size_changed.connect(_clear_web_touch)
	name = "DreamBedroomTest"
	_make_materials()
	_make_room()
	_make_window()
	_make_bed()
	_make_furniture()
	_make_light()
	_make_player()
	if portal_preview:
		# Same bedroom, but a composed view from its entrance and no controls/UI.
		cam.position = Vector3(0.0,1.70,2.92)
		cam.fov = 60.0
		cam.look_at(Vector3(0.15,1.36,-2.55))
		set_process(false)
		set_process_input(false)
		return
	_make_ui()
	if get_tree().has_meta("dreamfolder_room_arrival"):
		get_tree().remove_meta("dreamfolder_room_arrival")
		_begin_arrival_fade()
	if OS.has_feature("editor") and "--bedroom-smoke" in OS.get_cmdline_user_args():
		print("BEDROOM_READY ", get_child_count())

func _begin_arrival_fade() -> void:
	arrival_active=true
	var layer:=CanvasLayer.new()
	layer.layer=100
	add_child(layer)
	var shade:=ColorRect.new()
	shade.color=Color.BLACK
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween:=create_tween()
	tween.tween_property(shade,"color:a",0.0,1.15).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(layer.queue_free)
	tween.tween_callback(func(): arrival_active=false)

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
	# Three separate 3D forest layers; camera movement produces real parallax.
	_make_night_forest()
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

func _forest_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, base_y: float, h: float, phase: float) -> void:
	for v in [a,b,c]:
		st.set_color(tint)
		st.set_uv(Vector2(clampf((v.y-base_y)/h,0.0,1.0),phase))
		st.add_vertex(v)

func _make_night_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=20261230
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code=FOREST_SHADER
	mat.shader=sh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Irregular, overlapping 3D pine boughs, not stacked cone silhouettes.
	for layer in range(3):
		var depth: float=[-10.35,-8.8,-6.9][layer]
		var count: int=[25,19,12][layer]
		var tint: Color=[Color(0.057,0.092,0.145),Color(0.033,0.063,0.090),Color(0.020,0.039,0.048)][layer]
		for i in range(count):
			var x: float=-9.0+18.0*float(i)/float(count-1)+rng.randf_range(-0.31,0.31)
			var z: float=depth+rng.randf_range(-0.26,0.26)
			var h: float=rng.randf_range(1.65,3.2)*(1.0 if layer!=2 else 1.06)
			# Keep an open sightline to the moon from the reading corner.
			if layer==2 and absf(x+2.0)<2.1:
				h=minf(h,1.95+absf(x+2.0)*0.15)
			var base_y: float=-0.39+rng.randf_range(-0.08,0.11)
			var pos:=Vector3(x,base_y,z)
			var lean:=Vector3(rng.randf_range(-0.12,0.12),0,rng.randf_range(-0.09,0.09))
			var phase:=rng.randf_range(0,TAU)
			var trunk_tint:=tint*0.72
			for side in range(5):
				var a:=TAU*side/5.0
				var b:=TAU*(side+1)/5.0
				var p0:=pos+Vector3(cos(a),0,sin(a))*0.047
				var p1:=pos+Vector3(cos(b),0,sin(b))*0.047
				var top:=pos+Vector3(0,h*0.99,0)+lean
				_forest_triangle(st,p0,p1,top,trunk_tint,base_y,h,phase)
			var w:=h*rng.randf_range(0.19,0.28)
			for tier in range(9):
				var frac:=0.24+float(tier)*0.083
				var radius:=w*pow(1.0-frac,0.85)*rng.randf_range(0.8,1.25)
				var center:=pos+Vector3(0,h*frac,0)+lean*frac
				var spoke_count:=7
				for branch in range(spoke_count):
					var a:=TAU*float(branch)/spoke_count+phase+tier*0.73+rng.randf_range(-0.12,0.12)
					var direction:=Vector3(cos(a),0,sin(a))
					var across:=Vector3(-sin(a),0,cos(a))
					var tip:=center+direction*radius*rng.randf_range(0.78,1.18)+Vector3(0,-h*rng.randf_range(0.018,0.063),0)
					var middle:=center.lerp(tip,0.62)
					var edge:=radius*rng.randf_range(0.25,0.39)
					var top:=center+Vector3(0,h*rng.randf_range(0.085,0.145),0)
					var shade:=tint*rng.randf_range(0.79,1.20)
					# Branch needles fan outward with serrated irregular tips.
					for tooth in range(3):
						var u:=0.39+tooth*0.19
						var q:=center.lerp(tip,u)
						var lobe:=edge*(1.17-u)
						var l:=q+across*lobe+direction*radius*0.13
						var r:=q-across*lobe+direction*radius*0.13
						_forest_triangle(st,top.lerp(center,u*0.68),l,tip,shade,base_y,h,phase)
						_forest_triangle(st,top.lerp(center,u*0.68),tip,r,shade*0.88,base_y,h,phase)
					_forest_triangle(st,top,middle+across*edge,center.lerp(tip,0.5),shade,base_y,h,phase)
					_forest_triangle(st,top,tip,middle-across*edge,shade*0.93,base_y,h,phase)
	st.generate_normals()
	var forest:=_mesh("LivingPineForest",st.commit(),Vector3.ZERO,mat)
	forest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Subtle rolling ground shapes with distant blue-grey fog colours.
	for layer in range(3):
		var terrain:=SurfaceTool.new()
		terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z: float=[-10.65,-9.35,-6.65][layer]
		for i in range(40):
			var a: float=-10.0+i*0.5
			var b: float=a+0.5
			var ya: float=-0.27+0.13*sin(a*0.72+layer)+0.065*cos(a*1.8+layer)
			var yb: float=-0.27+0.13*sin(b*0.72+layer)+0.065*cos(b*1.8+layer)
			for v in [Vector3(a,-3,z),Vector3(a,ya,z),Vector3(b,yb,z),Vector3(a,-3,z),Vector3(b,yb,z),Vector3(b,-3,z)]:
				terrain.add_vertex(v)
		terrain.generate_normals()
		var ground_mat:=_mat([Color("#233649"),Color("#182c39"),Color("#12242c")][layer],1.0)
		ground_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ground_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var ground:=_mesh("ForestGround%d"%layer,terrain.commit(),Vector3.ZERO,ground_mat)
		ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
				if side==1:
					# Gather the right panel into the narrow space between the
					# nightstand and bed, before reaching the top of the lampshade.
					# Its x clearance is unaffected by the gentle z-only sway.
					var gather:=smoothstep(0.04,0.46,uv.y)
					var top_width:=minf(width,0.71)
					var gathered_x: float=0.940+uv.x*0.140
					x=lerpf(-0.925+1.29+uv.x*top_width,gathered_x,gather)
					var folds:=lerpf(0.057,0.025,gather)
					z=-3.23+folds*sin(uv.x*TAU*4.0+uv.y*0.5)+0.036*sin(uv.y*PI)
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
	sleeper.position = Vector3(bx+0.24,1.045,0.19)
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
			t.basis = Basis(Vector3.RIGHT,0.08)*Basis(Vector3.UP,0.14)*t.basis
			sk.set_bone_global_pose(h,t)
			sk.force_update_all_bone_transforms()

func _sculpt_closed_eyes(vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array) -> void:
	# This model has no blink rig. Smooth the recessed eye surface into a
	# closed eyelid on the room-only copy, preserving the original skin weights.
	for i in range(vertices.size()):
		var p:=uvs[i]*2048.0
		var side: int=-1
		var q:=Vector2.ZERO
		if p.distance_to(Vector2(1330,242))<29.0:
			side=0
			var axis:=Vector2(0.10,1.0).normalized()
			var d:=p-Vector2(1330,242)
			q=Vector2(d.dot(axis),d.dot(Vector2(-axis.y,axis.x)))/Vector2(20.0,13.0)
		elif p.distance_to(Vector2(1721,1951))<29.0:
			side=1
			var axis:=Vector2(1.0,-0.12).normalized()
			var d:=p-Vector2(1721,1951)
			q=Vector2(d.dot(axis),d.dot(Vector2(-axis.y,axis.x)))/Vector2(21.0,13.0)
		if side<0: continue
		var w:=1.0-smoothstep(0.64,1.15,q.length())
		if w<=0.001: continue
		var v:=vertices[i]
		var x: float=(v.x-[-0.03478843,0.02883682][side])*100.0
		var y: float=(v.y-[1.6290622,1.6283889][side])*100.0
		var c: Array=[0.14739913,0.0056391,0.0080154,-0.00068023,0.00176989,0.00317875] if side==0 else [0.14646053,-0.00603166,0.0057196,-0.00122465,-0.00187482,0.00305848]
		var target: float=c[0]+c[1]*x+c[2]*y+c[3]*x*x+c[4]*x*y+c[5]*y*y
		target+=0.0025*(1.0-clampf(q.length(),0.0,1.0))
		v.z=lerpf(v.z,target,w)
		vertices[i]=v
		var nx: float=-(c[1]+2.0*c[3]*x+c[4]*y)*100.0
		var ny: float=-(c[2]+c[4]*x+2.0*c[5]*y)*100.0
		normals[i]=normals[i].lerp(Vector3(nx,ny,1.0).normalized(),w).normalized()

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
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			for i in range(0,old.size(),3):
				var a := v[old[i]]
				var b := v[old[i+1]]
				var c := v[old[i+2]]
				var center := (a+b+c)/3.0
				var texel := (uvs[old[i]]+uvs[old[i+1]]+uvs[old[i+2]])/3.0*2048.0
				var skin_island := Rect2(1200,135,350,255).has_point(texel) or Rect2(1570,1800,245,248).has_point(texel)
				if (center.y>=1.55 and absf(center.x)<0.103) or (center.y>=1.47 and absf(center.x)<0.085 and skin_island):
					keep.append(old[i])
					keep.append(old[i+1])
					keep.append(old[i+2])
			if keep.is_empty(): continue
			var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			_sculpt_closed_eyes(v,normals,uvs)
			arrays[Mesh.ARRAY_VERTEX]=v
			arrays[Mesh.ARRAY_NORMAL]=normals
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
vec4 lid(vec2 p,vec2 center,vec2 axis,vec2 rad,vec2 sample_at,float curve){
 vec2 d=p-center; vec2 q=vec2(dot(d,axis),dot(d,vec2(-axis.y,axis.x)));
 float mask=1.0-smoothstep(0.83,1.13,length(q/rad));
 vec3 skin=texture(skin_tex,(sample_at+axis*q.x*0.18)/2048.0).rgb;
 float u=clamp(q.x/rad.x,-1.0,1.0);
 float arc=curve*(1.0-u*u);
 float crease=(1.0-smoothstep(0.55,1.55,abs(q.y-arc)))*(1.0-smoothstep(0.65,0.96,abs(u)));
 float lid_shadow=exp(-pow((q.y-arc-curve*1.6)/4.3,2.0))*0.12;
 return vec4(mix(skin*(1.0-lid_shadow),skin*0.31,crease*0.92),mask);
}
void fragment(){
 vec2 p=UV*2048.0; vec3 color=texture(skin_tex,UV).rgb;
 vec4 l=lid(p,vec2(1330.0,242.0),normalize(vec2(0.10,1.0)),vec2(20.0,13.0),vec2(1348.0,247.0),-2.8);
 vec4 r=lid(p,vec2(1721.0,1951.0),normalize(vec2(1.0,-0.12)),vec2(21.0,13.0),vec2(1720.0,1935.0),2.8);
 ALBEDO=mix(mix(color,l.rgb,l.a),r.rgb,r.a);
 ROUGHNESS=0.80; SPECULAR=0.16*(1.0-max(l.a,r.a));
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
	# The original continuous neck meets a single soft shirt under the duvet.
	# No separate neck, collar rings or detached sleeves.
	var cotton := _mat(Color("#eeeae2"),0.94)
	_pillow("WhiteCottonTshirt",Vector3(bx+0.24,1.008,-1.04),Vector3(0.50,0.23,0.63),cotton)

func _duvet_point(bx: float, uv: Vector2) -> Vector3:
	var xx: float=(uv.x-0.5)*2.13
	# Pull the blanket up around the neck, leaving the chin, mouth and hair visible.
	var neck_zone: float=exp(-pow(absf(xx-0.24)/0.40,4.0))
	var zz: float=-1.10+uv.y*1.91-0.248*neck_zone*(1.0-uv.y)
	var edge: float=smoothstep(0.87,1.065,absf(xx))
	var foot: float=smoothstep(0.86,1.0,uv.y)
	var width: float=0.49-0.12*smoothstep(0.48,0.93,uv.y)
	var body: float=0.25*exp(-pow(absf(xx-0.24)/width,2.8))
	var taper: float=0.95-0.42*smoothstep(0.38,0.98,uv.y)
	var folds: float=0.009*sin(xx*12.0+sin(zz*4.0)*1.2)+0.006*sin(zz*9.0+xx*5.0)
	var drape: float=0.014*sin(zz*21.0)*edge
	var neckline: float=0.018*exp(-pow(uv.y/0.040,2.0))+0.016*exp(-pow((uv.y-0.045)/0.025,2.0))
	var yy: float=0.96+body*(taper+neckline*3.5)+folds+drape-0.26*edge-0.22*foot
	return Vector3(bx+xx,yy,zz)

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
				st.set_uv(uv)
				st.add_vertex(_duvet_point(bx,uv))
	# The folded upper hem has real thickness; conceals the cut edge of the neck
	# when seen from the bedside, without putting a second object on the face.
	for i in range(nx):
		var u0:=float(i)/nx
		var u1:=float(i+1)/nx
		for j in range(6):
			var r0:=float(j)/6.0
			var r1:=float(j+1)/6.0
			for uv in [Vector2(u0,r0),Vector2(u1,r0),Vector2(u0,r1),Vector2(u1,r0),Vector2(u1,r1),Vector2(u0,r1)]:
				var top:=_duvet_point(bx,Vector2(uv.x,0.0))
				var neck:=exp(-pow(absf((uv.x-0.5)*2.13-0.24)/0.38,4.0))
				var thickness:=0.040+0.143*neck
				var pos:=top+Vector3(0,-thickness*uv.y,-0.015*sin(uv.y*PI)+0.026*uv.y)
				st.set_uv(Vector2(uv.x,0.0))
				st.add_vertex(pos)
	st.index()
	st.generate_normals()
	_mesh("SculptedLinenDuvet",st.commit(),Vector3.ZERO,duvet)

func _glass_profile(profile: Array[Vector2]) -> ArrayMesh:
	# Revolved glass cross-section including thick base, lip and inner wall.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var sides:=64
	for j in range(profile.size()-1):
		for i in range(sides):
			for ij in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var angle:=TAU*float(ij.x)/sides
				var q:=profile[ij.y]
				st.set_uv(Vector2(float(ij.x)/sides,float(ij.y)/(profile.size()-1)))
				st.add_vertex(Vector3(q.x*cos(angle),q.y,q.x*sin(angle)))
	st.index()
	st.generate_normals()
	return st.commit()

func _make_water_glass(p: Vector3) -> void:
	# Clear glass without screen-reading refraction (mobile friendly).
	var glass_shader:=Shader.new()
	glass_shader.code="""
shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float fresnel=pow(1.0-facing,2.2);
 float rim=smoothstep(0.28,0.42,UV.y)*(1.0-smoothstep(0.58,0.73,UV.y));
 float stripe=pow(0.5+0.5*cos(UV.x*6.283-1.2),40.0);
 ALBEDO=mix(vec3(0.55,0.72,0.77),vec3(0.97,0.91,0.79),stripe*0.55);
 ROUGHNESS=0.10; SPECULAR=0.85;
 ALPHA=clamp(0.095+fresnel*0.48+rim*0.11+stripe*0.18,0.0,0.80);
}
"""
	var glass:=ShaderMaterial.new()
	glass.shader=glass_shader
	var profile: Array[Vector2]=[Vector2(0,0),Vector2(0.042,0),Vector2(0.048,0.005),Vector2(0.053,0.137),Vector2(0.0525,0.140),Vector2(0.0495,0.140),Vector2(0.049,0.136),Vector2(0.044,0.012),Vector2(0,0.012)]
	var vessel:=_mesh("WaterGlass",_glass_profile(profile),p,glass)
	vessel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water_shader:=Shader.new()
	water_shader.code="""
shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
varying vec3 local_pos;
void vertex(){local_pos=VERTEX;}
void fragment(){
 float surface=smoothstep(0.46,0.75,UV.y);
 float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float fresnel=pow(1.0-facing,3.0);
 float a=sin(local_pos.x*155.0+local_pos.z*98.0+TIME*0.8);
 float b=cos(local_pos.z*128.0-local_pos.x*114.0-TIME*0.57);
 NORMAL=normalize(NORMAL+vec3(a*0.012,b*0.012,0.0)*surface);
 ALBEDO=mix(vec3(0.27,0.47,0.55),vec3(0.68,0.80,0.84),fresnel*0.7+surface*0.14);
 ROUGHNESS=0.085; SPECULAR=0.91;
 ALPHA=0.15+surface*0.24+fresnel*0.36;
}
"""
	var water:=ShaderMaterial.new()
	water.shader=water_shader
	# The top surface is 36 mm below the lip with a slightly curved meniscus.
	var water_profile: Array[Vector2]=[Vector2(0,0.013),Vector2(0.0438,0.013),Vector2(0.0473,0.104),Vector2(0.046,0.102),Vector2(0.043,0.101),Vector2(0,0.101)]
	var fill:=_mesh("WaterFill",_glass_profile(water_profile),p,water)
	fill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Draw both transparent shells explicitly in order.
	water.render_priority=0
	glass.render_priority=1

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

	_make_water_glass(Vector3(tx+0.19,0.8275,tz+0.13))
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
	_make_reading_book(Vector3(-1.25,0.70,-2.40))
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
		var artwork := QuadMesh.new()
		artwork.size=Vector2(0.45,0.55)
		var art := _printed_art([preload("res://assets/bedroom_art/solar_engine.jpg"),preload("res://assets/bedroom_art/sky_garden.jpg")][i],0.72)
		var framed := _mesh("DreamWorldPainting%d" % i,artwork,Vector3(3.082,2.05,0.18+i*0.96),art)
		framed.rotation.y=-PI/2

func _make_reading_book(p: Vector3) -> void:
	# Quiet easter egg: an ordinary closed book on the reading table.
	var reading:=Node3D.new()
	reading.name="ReadingBook"
	add_child(reading)
	reading.position=p
	reading.rotation.y=PI/2.0
	var leather:=_mat(Color("#29486d"),0.82)
	var pages:=_mat(Color("#d9c9ad"),0.92)
	var lettering:=_mat(Color("#bd9958"),0.72)
	lettering.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh("ReadingBackCover",_rounded_box(Vector3(0.18,0.007,0.25),0.003),Vector3(0,0.0035,0),leather,reading)
	_box("ReadingPages",Vector3(0.002,0.0225,0),Vector3(0.171,0.033,0.241),pages,reading)
	_mesh("ReadingFrontCover",_rounded_box(Vector3(0.18,0.007,0.25),0.003),Vector3(0,0.0415,0),leather,reading)
	_mesh("ReadingSpine",_rounded_box(Vector3(0.012,0.045,0.25),0.004),Vector3(-0.087,0.0225,0),leather,reading)
	for x in [-0.075,0.075]:
		_box("ReadingGoldRule",Vector3(x,0.0455,0),Vector3(0.0009,0.0008,0.218),lettering,reading)
	for z in [-0.109,0.109]:
		_box("ReadingGoldRule",Vector3(0,0.0455,z),Vector3(0.151,0.0008,0.0009),lettering,reading)
	_book_text("ReadingBookInscription","Some dreams\nremember us.",Vector3(0,0.046,0.009),0.00036,48,Color("#e1c080"),reading)
	_book_text("ReadingBookEmblem","◇",Vector3(0,0.046,-0.063),0.00028,48,Color("#d8b36e"),reading)

func _printed_art(tex: Texture2D, brightness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=tex
	m.albedo_color=Color(brightness,brightness,brightness)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _book_text(n: String, value: String, p: Vector3, px: float, size: int, color: Color, parent: Node3D) -> Label3D:
	var label := Label3D.new()
	label.name = n
	label.text = value
	label.font = serif
	label.font_size = size
	label.pixel_size = px
	label.outline_size = 0
	if n=="FinalWords" or n=="FinalEnd":
		label.outline_size=2 if n=="FinalWords" else 3
		label.outline_modulate=Color("#bc914b")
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
	var paper := _mat(Color("#e9d9b6"),0.91,0.0,0.12)
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var ink := _mat(Color("#493b29"),0.95)
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var gold_rule:=_mat(Color("#bd934c"),0.48)
	gold_rule.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh("LeatherCover",_rounded_box(Vector3(0.28,0.017,0.40),0.005),Vector3(0.14,0.007,0),cover,book_root)
	_box("GoldSpine",Vector3(0,0.027,0),Vector3(0.016,0.042,0.401),brass,book_root)
	for x in [0.14]:
		_box("PageBlock",Vector3(x,0.028,0),Vector3(0.265,0.032,0.38),paper,book_root)
		for i in range(4):
			_box("PageEdge",Vector3(x,0.016+i*0.007,0.191),Vector3(0.264,0.001,0.001),ink,book_root)
		_page_border(book_root,x,0.045,gold_rule)
		for dx in [-0.117,0.117]:
			_box("InnerGoldRule",Vector3(x+dx,0.045,0),Vector3(0.00065,0.001,0.316),gold_rule,book_root)
		for z in [-0.158,0.158]:
			_box("InnerGoldRule",Vector3(x,0.045,z),Vector3(0.235,0.001,0.00065),gold_rule,book_root)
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
	# Print on the underside of the actual rotating cover/page block.
	# It is part of the scene from the start and physically revealed by the hinge.
	opening_cover.add_child(left_print)
	left_print.rotation.z=PI
	_page_border(left_print,-0.14,0.001,ink)
	_book_text("InsideTitle","DREAMFOLDER",Vector3(-0.14,0.003,-0.135),0.00024,56,Color("#372718"),left_print)
	var picture := _printed_art(PORTAL_PAGE_ART,0.95)
	var plane := PlaneMesh.new()
	plane.size=Vector2(0.218,0.191)
	var printed:=_mesh("PrintedPortalIllustration",plane,Vector3(-0.14,0.002,0.005),picture,left_print)
	printed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_book_text("ChapterCaption","The final dream",Vector3(-0.14,0.003,0.139),0.00021,40,Color("#372718"),left_print)
	_book_text("FinalWords","We never truly know\nwhere dreams end…\nand reality begins.",Vector3(0.14,0.048,-0.025),0.00037,48,Color("#2a2016"),book_root)
	_book_text("FinalEnd","THE END",Vector3(0.14,0.048,0.105),0.00033,54,Color("#372718"),book_root)
	turning_leaf = Node3D.new()
	turning_leaf.name = "LastTurningPage"
	book_root.add_child(turning_leaf)
	turning_leaf.position = Vector3(0,0.072,0)
	_box("RibbonBookmark",Vector3(0.15,0.003,0.219),Vector3(0.017,0.003,0.085),_mat(Color("#a24838")),turning_leaf)
	_box("TurningPaper",Vector3(0.136,0.0,0),Vector3(0.269,0.004,0.374),paper,turning_leaf)
	_page_border(turning_leaf,0.14,0.003,ink)
	_book_text("LastChapter","CHAPTER II",Vector3(0.14,0.005,-0.112),0.00025,48,Color("#372718"),turning_leaf)
	_book_text("ChapterLines","⁂",Vector3(0.14,0.005,0.009),0.00028,58,Color("#2a2016"),turning_leaf)
	_book_text("PageNumber","II",Vector3(0.14,0.005,0.145),0.00025,40,Color("#372718"),turning_leaf)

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
	interact=BookSeal.new()
	interact.name="BookInteractionSeal"
	interact.flat=true
	interact.focus_mode=Control.FOCUS_NONE
	interact.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled","focus"]:
		interact.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	canvas.add_child(interact)
	interact.size=Vector2(110,110)
	interact.hide()
	interact.pressed.connect(_begin_ending)
	# The next-page action is anchored to the right edge of the actual page.
	turn_button=PageTurnSeal.new()
	turn_button.name="TurnPage"
	turn_button.flat=true
	turn_button.focus_mode=Control.FOCUS_NONE
	turn_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	turn_button.tooltip_text="Turn page"
	for state in ["normal","hover","pressed","disabled","focus"]:
		turn_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	canvas.add_child(turn_button)
	turn_button.size=Vector2(80,80)
	turn_button.hide()
	turn_button.pressed.connect(_turn_last_page)

func _update_page_turn_seal() -> void:
	if not turn_waiting or turn_started:
		turn_button.hide()
		return
	# Right edge, halfway down the page, matching the physical book in all aspect ratios.
	var anchor:=turning_leaf.to_global(Vector3(0.232,0.006,0.0))
	if cam.is_position_behind(anchor):
		turn_button.hide()
		return
	var center:=cam.unproject_position(anchor)
	var left:=cam.unproject_position(turning_leaf.to_global(Vector3(0.002,0.006,0.0)))
	var right:=cam.unproject_position(turning_leaf.to_global(Vector3(0.270,0.006,0.0)))
	var diameter:=clampf(left.distance_to(right)*0.28,68.0,150.0)
	turn_button.size=Vector2.ONE*diameter
	turn_button.position=center-turn_button.size*0.5
	turn_button.show()

func _can_read() -> bool:
	if ending_active or book_root == null: return false
	var diff := book_root.global_position-cam.global_position
	return Vector2(diff.x,diff.z).length()<1.8 and (-cam.global_basis.z).dot(diff.normalized())>0.46

func _update_book_seal() -> void:
	if not _can_read():
		interact.hide()
		return
	# Project an anchor directly above the closed book, not a fixed HUD slot.
	var anchor:=book_root.to_global(Vector3(0.14,0.30+sin(elapsed*2.0)*0.018,0.0))
	if cam.is_position_behind(anchor):
		interact.hide()
		return
	var rect:=get_viewport().get_visible_rect()
	var center:=cam.unproject_position(anchor)
	var book_center:=cam.unproject_position(book_root.to_global(Vector3(0.14,0.10,0.0)))
	var diameter:=minf(clampf(rect.size.x*0.145,88.0,148.0),minf(rect.size.x,rect.size.y)*0.48)
	# In a nearly vertical view, lift the sign on screen so it never covers the title.
	center.y=minf(center.y,book_center.y-diameter*0.55)
	if not rect.grow(-diameter*0.43).has_point(center):
		interact.hide()
		return
	interact.size=Vector2.ONE*diameter
	interact.position=center-interact.size*0.5
	interact.show()

func _begin_ending() -> void:
	if not _can_read(): return
	web_touch.clear()
	ending_active = true
	ending_clock = 0.0
	move_id=-1
	look_id=-1
	move_vector=Vector2.ZERO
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
	if turn_waiting:
		_update_page_turn_seal()
		return
	ending_clock+=delta
	var t := ending_clock
	if not turn_started:
		if t<1.45:
			cam.global_transform=ending_from.interpolate_with(ending_near,smoothstep(0.0,1.45,t))
		elif t<3.0:
			var k := smoothstep(1.45,3.0,t)
			opening_cover.rotation.z=PI*k
			cam.global_transform=ending_near.interpolate_with(open_pose,k)
		else:
			opening_cover.rotation.z=PI
			cam.global_transform=open_pose
			turn_waiting=true
			_update_page_turn_seal()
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
	if arrival_active: return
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
	if OS.has_feature("web"):
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			_web_touch_input(event)
			return
		if event is InputEventMouse and web_touch.suppress_mouse(event): return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if e.position.x < get_viewport().get_visible_rect().size.x*0.48 and move_id < 0:
				move_id=e.index
				move_origin=e.position
			elif look_id < 0:
				look_id=e.index
		else:
			if e.index==move_id:
				move_id=-1
				move_vector=Vector2.ZERO
			if e.index==look_id:
				look_id=-1
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		if e.index==move_id:
			move_vector=((e.position-move_origin)/60.0).limit_length()
		elif e.index==look_id:
			_look(e.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_look((event as InputEventMouseMotion).relative)

func _clear_web_touch() -> void:
	web_touch.clear()
	move_vector=Vector2.ZERO

func _notification(what: int) -> void:
	if OS.has_feature("web") and (what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_IN):
		_clear_web_touch()

func _web_touch_input(event: InputEvent) -> void:
	var vs := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			web_touch.press(event.index,event.position,vs,false,0.48)
		else:
			web_touch.release(event.index,event.canceled)
		move_vector=web_touch.move_vector
	elif event is InputEventScreenDrag:
		var motion: Vector2=web_touch.drag(event.index,event.position,vs,60.0)
		move_vector=web_touch.move_vector
		if motion!=Vector2.ZERO: _look(motion*0.79)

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
	if arrival_active: return
	if ending_active:
		_animate_ending(delta)
		return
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
	_update_book_seal()
