extends Node3D
# Chapter II: two physically distinct, opposed civilizations. The visual worlds
# rotate together around the central void; traversable colliders are exchanged
# only after the cinematic, so no rotating static body can trap the Dreamer.
const CITY_SHADER = preload("res://shaders/ancient_city.gdshader")
const CLOUD_SHADER = preload("res://shaders/cumulus.gdshader")
const CLOUD_TEXTURES = preload("res://scripts/cloud_sprites.gd")
const DARK := Color("#343b49")
const DARK_EDGE := Color("#5b5b62")
const DARK_BLACK := Color("#222b34")
const GOLD := Color("#b18b53")
const IVORY := Color("#d5c4a2")
const PALE := Color("#eddec4")
const BRONZE := Color("#90734d")
const GREEN := Color("#4d704a")
const GAP_Z: Array[float] = [-12.5,-29.0]
const GAP_LENGTH: Array[float] = [5.0,6.0]
const FLIP_TIME := 8.0
const BLOCK_TIME := 3.6
const WORLD_HEIGHT := 32.0
const PLAZA_Z := -51.0
var world_pivot: Node3D
var lower: Node3D
var upper: Node3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var stone_mat: ShaderMaterial
var cyan_mat: StandardMaterial3D
var foliage_mat: StandardMaterial3D
var batches: Dictionary = {}
var blocks: Array[Node3D] = []
var block_colliders: Array[CollisionShape3D] = []
var gap_barriers: Array[CollisionShape3D] = []
var lower_colliders: Array[CollisionShape3D] = []
var upper_colliders: Array[CollisionShape3D] = []
var block_starts: Array[Vector3] = []
var block_angles: Array[Vector3] = []
var floating: Array[Node3D] = []
var floating_origins: Array[Vector3] = []
var floating_rotations: Array[Vector3] = []
var living_rings: Array[Node3D] = []
var altar: Node3D
var elapsed := 0.0
var stage := 0
var active := -1
var age := 0.0
var flipped := false
var flip_start := Vector3.ZERO

func _ready() -> void:
	name = "GravityChapter"
	stone_mat=ShaderMaterial.new()
	stone_mat.shader=CITY_SHADER
	cyan_mat=StandardMaterial3D.new()
	cyan_mat.albedo_color=Color("#247e9b")
	cyan_mat.emission_enabled=true
	cyan_mat.emission=Color("#36d8ff")
	cyan_mat.emission_energy_multiplier=1.2
	foliage_mat=StandardMaterial3D.new()
	foliage_mat.albedo_color=GREEN
	foliage_mat.roughness=0.92
	build_lighting()
	world_pivot=Node3D.new()
	add_child(world_pivot)
	world_pivot.position.y=WORLD_HEIGHT*0.5
	lower=Node3D.new()
	world_pivot.add_child(lower)
	lower.position.y=-WORLD_HEIGHT*0.5
	upper=Node3D.new()
	world_pivot.add_child(upper)
	upper.position.y=WORLD_HEIGHT*0.5
	upper.rotation.z=PI
	build_lower()
	build_upper()
	build_clouds()
	flush_batches()
	set_light(0.0)

func build_lighting() -> void:
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky_mat=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#18334c")
	sky_mat.sky_horizon_color=Color("#7093ae")
	sky_mat.ground_bottom_color=Color("#101a2e")
	sky_mat.ground_horizon_color=Color("#7093ae")
	sky_mat.sun_angle_max=18.0
	env.sky.sky_material=sky_mat
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#91b2dc")
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.fog_sky_affect=0.0
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-39,-32,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=125.0
	sun.directional_shadow_split_1=0.09
	sun.directional_shadow_split_2=0.26
	sun.directional_shadow_split_3=0.52

func set_light(t: float) -> void:
	env.ambient_light_energy=lerpf(0.32,0.72,t)
	env.ambient_light_color=Color("#779cc5").lerp(Color("#b8d0ef"),t)
	env.fog_light_color=Color("#203d55").lerp(Color("#a4c8e2"),t)
	env.fog_density=lerpf(0.010,0.003,t)
	sky_mat.sky_top_color=Color("#18334c").lerp(Color("#326ca9"),t)
	sky_mat.sky_horizon_color=Color("#7093ae").lerp(Color("#c0dfed"),t)
	sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
	sun.light_color=Color("#9ebbdc").lerp(Color("#ffe0ac"),t)
	sun.light_energy=lerpf(0.72,1.65,t)

func add_piece(parent: Node3D,p: Vector3,size: Vector3,tint: Color,finish: float=0.0,rot:=Basis.IDENTITY,kind: int=0) -> void:
	var key:=str(parent.get_instance_id())+":"+str(kind)
	if not batches.has(key):
		batches[key]=[parent,kind,[]]
	batches[key][2].append([Transform3D(rot.scaled_local(size),p),tint,finish])

func flush_batches() -> void:
	for data in batches.values():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		var kind: int=data[1]
		if kind==2:
			var ball:=SphereMesh.new()
			ball.radius=0.5
			ball.height=1.0
			ball.radial_segments=10
			ball.rings=5
			mm.mesh=ball
		else:
			var unit:=BoxMesh.new()
			unit.size=Vector3.ONE
			mm.mesh=unit
		mm.instance_count=data[2].size()
		for i in range(mm.instance_count):
			var item: Array=data[2][i]
			mm.set_instance_transform(i,item[0])
			mm.set_instance_color(i,item[1])
			mm.set_instance_custom_data(i,Color(item[2],0,0,1))
		var mesh:=MultiMeshInstance3D.new()
		mesh.multimesh=mm
		mesh.material_override=cyan_mat if kind==1 else (foliage_mat if kind==2 else stone_mat)
		if kind==1: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		data[0].add_child(mesh)
	batches.clear()

func gold(parent: Node3D,p: Vector3,size: Vector3,rot:=Basis.IDENTITY) -> void:
	add_piece(parent,p,size,GOLD,1.0,rot)

func cyan(parent: Node3D,p: Vector3,size: Vector3,rot:=Basis.IDENTITY) -> void:
	add_piece(parent,p,size,Color.WHITE,1.0,rot,1)

func ring(parent: Node3D,center: Vector3,r: float,width: float,flat: bool,lit: bool=false,arc: float=TAU) -> void:
	var count:=maxi(12,int(arc*r/0.58))
	for i in range(count):
		var a:=arc*(float(i)+0.5)/float(count)
		var pos:=Vector3(cos(a)*r,0,sin(a)*r) if flat else Vector3(cos(a)*r,sin(a)*r,0)
		var rot:=Basis(Vector3.UP,-a-PI*0.5) if flat else Basis(Vector3.BACK,a-PI*0.5)
		var size:=Vector3(arc*r/float(count)*1.06,0.025,width) if flat else Vector3(arc*r/float(count)*1.06,width,0.14)
		if lit: cyan(parent,center+pos,size,rot)
		else: gold(parent,center+pos,size,rot)

func collision(pos: Vector3,size: Vector3,layer: int=1,disabled: bool=false) -> CollisionShape3D:
	var body:=StaticBody3D.new()
	body.collision_layer=layer
	body.collision_mask=0
	add_child(body)
	body.position=pos
	var shape:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=size
	shape.shape=b
	shape.disabled=disabled
	body.add_child(shape)
	return shape

func path_segment(parent: Node3D,a: float,b: float,width: float,light: bool,solid: bool=true) -> void:
	var center:=(a+b)*0.5
	var length:=a-b
	var tint:=IVORY if light else DARK
	add_piece(parent,Vector3(0,-0.52,center),Vector3(width,1.04,length),tint)
	for i in range(int(ceil(length/1.7))):
		var z: float=a-(float(i)+0.5)*length/ceilf(length/1.7)
		for k in range(3):
			add_piece(parent,Vector3((float(k)-1)*width/3.0,-0.035,z),Vector3(width/3.0-0.045,0.07,length/ceil(length/1.7)-0.035),tint,0.30)
	for side in [-1.0,1.0]:
		add_piece(parent,Vector3(side*(width*0.5-0.13),0.11,center),Vector3(0.26,0.22,length),BRONZE if light else DARK_BLACK,0.30)
		gold(parent,Vector3(side*(width*0.5-0.13),0.23,center),Vector3(0.05,0.02,length))
	if solid:
		var list:=upper_colliders if light else lower_colliders
		list.append(collision(Vector3(0,-0.52,center),Vector3(width,1.04,length),1,light))
		for side in [-1.0,1.0]:
			list.append(collision(Vector3(side*width*0.5,1.0,center),Vector3(0.25,4.0,length),2,light))

func illuminate(parent: Node3D,p: Vector3,color: Color,energy: float,reach: float) -> void:
	var lamp:=OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position=p
	lamp.light_color=color
	lamp.light_energy=energy
	lamp.omni_range=reach
	lamp.omni_attenuation=1.2

func pillar(parent: Node3D,p: Vector3,h: float,w: float,light: bool) -> void:
	var tint:=IVORY if light else DARK
	var trim:=BRONZE if light else DARK_EDGE
	add_piece(parent,p+Vector3(0,0.45,0),Vector3(w*1.55,0.9,w*1.55),trim)
	add_piece(parent,p+Vector3(0,h*0.5,0),Vector3(w,h,w),tint)
	for offset in [-0.36,0.36]:
		add_piece(parent,p+Vector3(w*offset,h*0.52,w*0.51),Vector3(w*0.12,h*0.84,0.12),trim,0.30)
	add_piece(parent,p+Vector3(0,h-0.4,0),Vector3(w*1.45,0.8,w*1.45),trim)
	gold(parent,p+Vector3(0,h-0.87,w*0.51),Vector3(w*0.88,0.09,0.10))
	if not light:
		cyan(parent,p+Vector3(0,h*0.46,w*0.51),Vector3(0.045,h*0.34,0.09))

func temple(parent: Node3D,p: Vector3,w: float,h: float,d: float,light: bool,variant: int) -> void:
	var tint:=IVORY if light else DARK
	var trim:=PALE if light else DARK_EDGE
	for i in range(3):
		add_piece(parent,p+Vector3(0,-1.0+float(i)*0.76,0),Vector3(w-float(i)*0.7,0.8,d-float(i)*0.6),tint)
	for side in [-1.0,1.0]:
		for j in range(3):
			pillar(parent,p+Vector3(w*side*0.36,0.7,(float(j)-1.0)*d*0.33),h,1.15 if light else 1.55,light)
	for i in range(3):
		add_piece(parent,p+Vector3(0,h+0.9+float(i)*0.62,0),Vector3(w-float(i)*0.54,0.64,d-float(i)*0.44),trim)
	gold(parent,p+Vector3(0,h+1.1,d*0.50),Vector3(w*0.86,0.11,0.13))
	if light:
		# Slender stepped crown, open courtyards, and gardens rather than houses.
		var tower:=Vector3(w*0.22,1.0,d*0.28)
		for i in range(5):
			var f:=1.0-float(i)*0.13
			add_piece(parent,p+Vector3(0,h+3.0+float(i)*1.45,0),Vector3(tower.x*f,1.55,tower.z*f),tint,0.35)
			gold(parent,p+Vector3(0,h+3.7+float(i)*1.45,tower.z*f*0.51),Vector3(tower.x*f,0.09,0.12))
		for side in [-1.0,1.0]:
			var garden:=p+Vector3(w*0.34*side,0.9,d*0.57)
			add_piece(parent,garden,Vector3(2.4,0.55,2.2),trim)
			add_piece(parent,garden+Vector3(0,0.95,0),Vector3(0.25,1.6,0.25),BRONZE,0.4)
			add_piece(parent,garden+Vector3(0,2.0,0),Vector3(2.0,2.6,1.8),GREEN,0.0,Basis.IDENTITY,2)
	elif variant%2==0:
		# Ruined lintels and displaced roof sections.
		add_piece(parent,p+Vector3(w*0.25,h+2.7,0),Vector3(w*0.38,0.8,d*0.7),DARK_EDGE,0.0,Basis(Vector3.FORWARD,0.19))

func build_lower() -> void:
	path_segment(lower,3.0,-10.0,4.8,false)
	path_segment(lower,-15.0,-26.0,4.8,false)
	path_segment(lower,-32.0,-46.0,4.8,false)
	path_segment(lower,-46.0,-56.0,8.0,false)
	lower_colliders.append(collision(Vector3(0,1,3.0),Vector3(5.2,4,0.30),2))
	lower_colliders.append(collision(Vector3(0,1,-56.0),Vector3(8.3,4,0.30),2))
	# Shadowed crevice: carved walls and partial roof, with a central sky slit.
	for i in range(7):
		var z:=2.0-float(i)*6.5
		for side in [-1.0,1.0]:
			var p:=Vector3(side*7.2,-1.8,z)
			add_piece(lower,p+Vector3(side*2.7,5.1,0),Vector3(4.9,13.0,6.0),DARK_BLACK)
			pillar(lower,p,12.0,2.0,false)
			add_piece(lower,p+Vector3(side*1.2,11.2,0),Vector3(5.2,0.82,5.0),DARK_EDGE)
			add_piece(lower,Vector3(side*4.5,10.5,z),Vector3(6.4,0.95,5.9),DARK_BLACK)
			gold(lower,p+Vector3(0,9.7,1.03),Vector3(0.86,0.09,0.13))
			if i%2==0:
				illuminate(lower,Vector3(side*3.8,3.0,z),Color("#52c6fa"),2.0,10.0)
	for i in range(2):
		var z:=GAP_Z[i]
		var length:=GAP_LENGTH[i]
		var side:=-1.0 if i==0 else 1.0
		var block:=Node3D.new()
		lower.add_child(block)
		block.position=Vector3(side*4.25,3.1,z)
		block.rotation=Vector3(0.25,side*0.22,side*0.19)
		blocks.append(block)
		block_starts.append(block.position)
		block_angles.append(block.rotation)
		add_piece(block,Vector3.ZERO,Vector3(4.8,0.92,length),DARK_EDGE)
		add_piece(block,Vector3(0,-0.63,0),Vector3(3.9,0.42,length-0.55),DARK_BLACK)
		add_piece(block,Vector3(0,0.46,0),Vector3(4.7,0.035,length-0.1),DARK,0.34)
		ring(block,Vector3(0,0.49,0),1.45,0.075,true)
		ring(block,Vector3(0,0.49,0),1.2,0.038,true,true)
		for s in [-1.0,1.0]:
			gold(block,Vector3(s*2.15,0.49,0),Vector3(0.07,0.025,length-0.3))
			cyan(block,Vector3(s*2.41,-0.11,0),Vector3(0.035,0.11,length-0.7))
		var slab:=collision(Vector3(0,-0.46,z),Vector3(4.8,0.92,length),1,true)
		block_colliders.append(slab)
		lower_colliders.append(slab)
		var barrier:=collision(Vector3(0,1.0,z+length*0.5),Vector3(5.1,4,0.24),2)
		gap_barriers.append(barrier)
		lower_colliders.append(barrier)
		ring(lower,Vector3(0,0.025,z+length*0.5+2.25),1.12,0.055,true,true)
	# Ruined city around the open altar, with suspended fragments.
	for i in range(6):
		for side in [-1.0,1.0]:
			var p:=Vector3(side*(11.0+float(i%3)*5.0),-3.8-float(i%2)*2.0,-48.0-float(i)*10.5)
			temple(lower,p,9.0+float(i%2)*2.0,8.5+float(i%3)*2.0,8.0,false,i)
	for i in range(11):
		var f:=Node3D.new()
		lower.add_child(f)
		var side:=-1.0 if i%2==0 else 1.0
		f.position=Vector3(side*(6.0+float(i%4)*3.1),3.0+float(i%5)*1.5,-38.0-float(i)*3.1)
		f.rotation=Vector3(0.2*float(i%3),0.32*float(i),0.15*side)
		floating.append(f)
		floating_origins.append(f.position)
		floating_rotations.append(f.rotation)
		add_piece(f,Vector3.ZERO,Vector3(1.0+float(i%3)*0.6,1.4,1.3),DARK_EDGE)
		gold(f,Vector3(0,0.15,0.67),Vector3(0.7,0.065,0.045))
	altar=Node3D.new()
	lower.add_child(altar)
	altar.position=Vector3(0,0,PLAZA_Z)
	ring(altar,Vector3(0,0.025,0),2.7,0.075,true)
	ring(altar,Vector3(0,0.025,0),2.43,0.060,true,true)
	ring(altar,Vector3(0,5.6,-4.2),3.7,0.24,false)
	ring(altar,Vector3(0,5.6,-4.12),3.37,0.09,false,true)
	illuminate(lower,Vector3(0,4.4,PLAZA_Z-3.0),Color("#6acfff"),2.0,16.0)

# Water falls toward the foundation in each city's local gravity. The
# same animated strips therefore appear to run upward before the inversion.
func water_stream(parent: Node3D,p: Vector3,height: float,width: float,mat: ShaderMaterial) -> void:
	for a in [0.0,PI*0.5]:
		var quad:=QuadMesh.new()
		quad.size=Vector2(width,height)
		var mesh:=MeshInstance3D.new()
		mesh.mesh=quad
		mesh.material_override=mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mesh)
		mesh.position=p
		mesh.rotation.y=a

func build_upper() -> void:
	# Upper architecture has distinct, intact proportions, not duplicated ruins.
	var flow_shader:=Shader.new()
	flow_shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float edge=smoothstep(0.0,0.17,UV.x)*(1.0-smoothstep(0.83,1.0,UV.x));
	float stream=0.48+0.52*sin(UV.x*48.0+sin(UV.y*16.0-TIME*3.0)*0.9);
	float ripples=0.55+0.45*sin(UV.y*65.0-TIME*5.0+UV.x*7.0);
	float mist=1.0-smoothstep(0.72,1.0,UV.y);
	ALBEDO=mix(vec3(0.30,0.61,0.76),vec3(0.82,0.96,1.0),stream*ripples);
	ALPHA=edge*mist*(0.28+0.45*stream);
}"""
	var flow_mat:=ShaderMaterial.new()
	flow_mat.shader=flow_shader
	path_segment(upper,-46.0,-56.0,8.0,true)
	path_segment(upper,-56.0,-86.0,7.2,true)
	upper_colliders.append(collision(Vector3(0,1,-46.0),Vector3(8.3,4,0.26),2,true))
	upper_colliders.append(collision(Vector3(0,1,-86.0),Vector3(7.5,4,0.26),2,true))
	for i in range(8):
		for side in [-1.0,1.0]:
			var x: float=side*(9.5+float(i%3)*5.5)
			var z:=-24.0-float(i)*10.0
			temple(upper,Vector3(x,-2.7-float(i%2)*1.5,z),10.0+float(i%3)*1.7,7.0+float(i%3)*2.0,9.4,true,i)
			if i%2==0:
				water_stream(upper,Vector3(x-side*3.5,-5.8,z+4.95),8.8,1.08,flow_mat)
			# Floating terraced foundations support the gardens.
			for k in range(3):
				add_piece(upper,Vector3(x,-4.6-float(k)*1.4,z),Vector3(11.5-float(k)*2.4,1.35,10.4-float(k)*2.0),IVORY)
	for i in range(5):
		var z:=-62.0-float(i)*7.3
		for side in [-1.0,1.0]:
			pillar(upper,Vector3(side*4.6,-0.2,z),5.5,0.8,true)
			gold(upper,Vector3(side*4.6,5.55,z),Vector3(1.3,0.15,1.3))
	# Tall, intact arches announce the Ascended promenade.
	for z in [-62.0,-76.6]:
		for i in range(21):
			var a:=PI*(float(i)+0.5)/21.0
			var p:=Vector3(cos(a)*4.6,5.1+sin(a)*4.6,z)
			add_piece(upper,p,Vector3(0.77,0.75,1.0),PALE,0.0,Basis(Vector3.BACK,a-PI*0.5))
		ring(upper,Vector3(0,5.1,z+0.52),4.6,0.12,false,false,PI)
	for i in range(3):
		var relic:=Node3D.new()
		upper.add_child(relic)
		relic.position=Vector3(0,9.8+float(i)*0.6,-79.0)
		living_rings.append(relic)
		ring(relic,Vector3.ZERO,3.6+float(i)*1.05,0.14,false)
	# An arrival seal matching the lower one, but with a warm intact inlay.
	ring(upper,Vector3(0,0.025,PLAZA_Z),2.7,0.075,true)
	ring(upper,Vector3(0,0.025,PLAZA_Z),2.43,0.055,true)

func build_clouds() -> void:
	var textures:=CLOUD_TEXTURES.make_textures()
	if textures.is_empty(): return
	var materials: Array[ShaderMaterial]=[]
	for texture in textures:
		var mat:=ShaderMaterial.new()
		mat.shader=CLOUD_SHADER
		mat.set_shader_parameter("cloud_texture",texture)
		materials.append(mat)
	for i in range(14):
		var side:=-1.0 if i%2==0 else 1.0
		var cloud:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(31.0+float(i%4)*5.0,13.0+float(i%3)*3.0)
		cloud.mesh=quad
		cloud.material_override=materials[i%materials.size()]
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		cloud.position=Vector3(side*(23.0+float(i%4)*17.0),5.0+float(i%3)*7.0,-105.0-float(i)*5.1)
		cloud.extra_cull_margin=35.0

func can_act(world_pos: Vector3) -> bool:
	if active!=-1: return false
	var p:=to_local(world_pos)
	if stage<2:
		if absf(p.x)>2.1: return false
		var lip:=GAP_Z[stage]+GAP_LENGTH[stage]*0.5
		return p.z<lip+5.5 and p.z>lip-0.5
	# Matching circular seals on both faces of the world are reusable.
	return Vector2(p.x,p.z-PLAZA_Z).length()<=2.8 and absf(p.y-0.87)<0.8

func action_anchor() -> Vector3:
	if stage<2: return to_global(Vector3(0,1.7,GAP_Z[stage]+GAP_LENGTH[stage]*0.5-0.2))
	return to_global(Vector3(0,2.5,PLAZA_Z-2.6))

func begin(world_pos: Vector3) -> bool:
	if not can_act(world_pos): return false
	active=mini(stage,2)
	age=0.0
	if active<2:
		block_starts[active]=blocks[active].position
		block_angles[active]=blocks[active].rotation
	else:
		flip_start=to_local(world_pos)
		for c in lower_colliders: c.set_deferred("disabled",true)
		for c in upper_colliders: c.set_deferred("disabled",true)
	return true

func is_busy() -> bool:
	return active>=0

func cinematic() -> bool:
	return active==2

func cinematic_blend() -> float:
	if active!=2: return 0.0
	return smoothstep(0.0,1.35,age)*(1.0-smoothstep(6.5,FLIP_TIME,age))

func player_cinematic_position() -> Vector3:
	# Lift the Dreamer into the central void as the opposed cities exchange
	# their places, then lower onto the intact corresponding upper seal.
	var lift:=smoothstep(0.7,2.6,age)*(1.0-smoothstep(4.9,6.3,age))
	var align:=smoothstep(0.0,1.3,age)
	return to_global(Vector3(lerpf(flip_start.x,0.0,align),0.87+12.4*lift,lerpf(flip_start.z,PLAZA_Z,align)))

func advance(delta: float) -> void:
	elapsed+=delta
	for i in range(floating.size()):
		floating[i].position=floating_origins[i]+Vector3(0.15*sin(elapsed*0.48+i),0.55*sin(elapsed*0.57+i),0.18*cos(elapsed*0.35+i))
		floating[i].rotation=floating_rotations[i]+Vector3(elapsed*0.033,elapsed*0.045,0.06*sin(elapsed*0.5+i))
	for i in range(living_rings.size()):
		living_rings[i].rotation=Vector3(elapsed*0.13+float(i)*0.85,elapsed*0.10+float(i)*0.68,elapsed*0.045)
	for i in range(blocks.size()):
		if i>=stage and i!=active:
			var side:=-1.0 if i==0 else 1.0
			blocks[i].position=Vector3(side*4.25,3.1+0.20*sin(elapsed*0.9+i),GAP_Z[i])
			blocks[i].rotation=Vector3(0.25,side*0.22,side*0.19+0.025*sin(elapsed*0.63+i))
	if active<0: return
	age+=delta
	if active<2:
		var i:=active
		var t:=smoothstep(0.10,BLOCK_TIME,age)
		blocks[i].position=block_starts[i].lerp(Vector3(0,-0.46,GAP_Z[i]),t)+Vector3.UP*(sin(t*PI)*1.05)
		blocks[i].rotation=block_angles[i].lerp(Vector3.ZERO,t)
		if age>=BLOCK_TIME:
			blocks[i].position=Vector3(0,-0.46,GAP_Z[i])
			blocks[i].rotation=Vector3.ZERO
			block_colliders[i].set_deferred("disabled",false)
			gap_barriers[i].set_deferred("disabled",true)
			# Add safety rails only after the moving stone seats.
			for side in [-1.0,1.0]:
				lower_colliders.append(collision(Vector3(side*2.4,1,GAP_Z[i]),Vector3(0.25,4,GAP_LENGTH[i]),2))
			stage+=1
			active=-1
	else:
		var turn:=smoothstep(1.35,5.7,age)
		# Reverse the approved motion when returning from the light world.
		var light_mix:=smoothstep(2.0,5.9,age)
		world_pivot.rotation.z=PI*(1.0-turn if flipped else turn)
		set_light(1.0-light_mix if flipped else light_mix)
		if age>=FLIP_TIME:
			flipped=not flipped
			world_pivot.rotation.z=PI if flipped else 0.0
			set_light(1.0 if flipped else 0.0)
			# Preserve previously solved stones; only the active world's
			# floor and side rails are live. Do not re-close either gap.
			for c in lower_colliders:
				c.set_deferred("disabled",flipped or gap_barriers.has(c))
			for c in upper_colliders:
				c.set_deferred("disabled",not flipped)
			stage=3 if flipped else 2
			active=-1

func checkpoint() -> Vector3:
	if flipped: return to_global(Vector3(0,0.87,PLAZA_Z))
	var z:=1.0 if stage==0 else (-18.0 if stage==1 else -35.0)
	return to_global(Vector3(0,0.87,z))

func hint_text(world_pos: Vector3) -> String:
	if active==2: return "Gravity is turning..."
	if active>=0: return "Stone remembers its weight..."
	if can_act(world_pos):
		return "Bind the floating stone" if stage<2 else ("Return to the Fallen world" if flipped else "Ascend to the world of Light")
	if flipped:
		return "CHAPTER II  ·  ASCENDED CITY" if to_local(world_pos).z>-82.0 else "The city awaits..."
	return "Follow the ancient passage" if stage<2 else "Reach the gravity sanctuary"
