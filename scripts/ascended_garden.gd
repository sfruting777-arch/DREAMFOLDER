extends Node3D
# Procedural daylight-only garden. One branch mesh and one leaf mesh per tree,
# shared materials; no per-leaf nodes, lights or physics bodies.
var water_audio: AudioStreamPlayer3D
var bird_audio: AudioStreamPlayer3D
var rng:=RandomNumberGenerator.new()
var stone: StandardMaterial3D
var bronze: StandardMaterial3D
var bark: StandardMaterial3D
var leaves: ShaderMaterial
var blossoms: StandardMaterial3D
var soil: StandardMaterial3D
var water: ShaderMaterial
var jet: ShaderMaterial
var collision_callback: Callable
const FLOOR:=-0.90

func material(color: Color,roughness: float=0.8,metal: float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=roughness
	m.metallic=metal
	return m

func mesh_at(label: String,mesh: Mesh,mat: Material,p: Vector3,shadow: bool=true) -> MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.name=label
	obj.mesh=mesh
	obj.material_override=mat
	obj.position=p
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return obj

func disk(label: String,p: Vector3,r: float,h: float,mat: Material,top: float=-1.0) -> MeshInstance3D:
	var model:=CylinderMesh.new()
	model.radial_segments=48
	model.rings=1
	model.top_radius=r if top<0.0 else top
	model.bottom_radius=r
	model.height=h
	return mesh_at(label,model,mat,p)

func box(label: String,p: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var model:=BoxMesh.new()
	model.size=size
	return mesh_at(label,model,mat,p)

func rim(label: String,p: Vector3,r: float,width: float,mat: Material) -> void:
	var model:=TorusMesh.new()
	model.inner_radius=r-width*0.5
	model.outer_radius=r+width*0.5
	model.rings=48
	model.ring_segments=8
	mesh_at(label,model,mat,p)

func triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3,col: Color) -> void:
	for v in [a,b,c]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(v)

func tube(st: SurfaceTool,a: Vector3,b: Vector3,ra: float,rb: float,col: Color,sides: int=8) -> void:
	var direction:=(b-a).normalized()
	var axis:=direction.cross(Vector3.FORWARD).normalized()
	if axis.length_squared()<0.1: axis=direction.cross(Vector3.RIGHT).normalized()
	var other:=direction.cross(axis)
	for i in range(sides):
		var n0:=axis*cos(TAU*i/sides)+other*sin(TAU*i/sides)
		var n1:=axis*cos(TAU*(i+1)/sides)+other*sin(TAU*(i+1)/sides)
		var p0:=a+n0*ra
		var p1:=a+n1*ra
		var p2:=b+n1*rb
		var p3:=b+n0*rb
		var n:=(n0+n1).normalized()
		triangle(st,p0,p1,p2,n,col)
		triangle(st,p0,p2,p3,n,col)

static func leaf_cluster(seed_value: int,amount: int=240) -> ArrayMesh:
	# Small curved leaf blades instead of a faceted ball. Layered clumps are
	# shared with all background temple gardens.
	var gen:=RandomNumberGenerator.new()
	gen.seed=seed_value
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(amount):
		var v:=Vector3(gen.randf_range(-1,1),gen.randf_range(-1,1),gen.randf_range(-1,1)).normalized()
		if v.length_squared()<0.1: v=Vector3.UP
		var center:=v*gen.randf_range(0.12,0.48)
		var normal:=(v+Vector3.UP*0.65).normalized()
		if normal.length_squared()<0.1: normal=Vector3.UP
		var axis:=normal.cross(Vector3.FORWARD).normalized()
		if axis.length_squared()<0.1: axis=normal.cross(Vector3.RIGHT).normalized()
		var span:=axis.rotated(normal,gen.randf_range(0,TAU))
		var across:=normal.cross(span)
		var len:=gen.randf_range(0.085,0.155)
		var a:=center-span*len
		var b:=center+across*len*0.43
		var c:=center+span*len
		var d:=center-across*len*0.43
		var mid:=center+normal*len*0.18
		var color:=Color(0.72,0.84,0.65).lerp(Color(1.0,1.0,0.87),gen.randf())
		for edge in [[a,b],[b,c],[c,d],[d,a]]:
			for vert in [edge[0],edge[1],mid]:
				st.set_normal(normal)
				st.set_color(color)
				st.add_vertex(vert)
	return st.commit()

func tree(p: Vector3,height: float,seed_value: int) -> void:
	rng.seed=seed_value
	var branches:=SurfaceTool.new()
	branches.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown:=SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root:=Vector3.ZERO
	var fork:=Vector3(0.12,height*0.44,0.04)
	var top:=Vector3(-0.06,height*0.79,0.08)
	tube(branches,root,fork,0.14,0.095,Color.WHITE)
	tube(branches,fork,top,0.095,0.035,Color.WHITE)
	var clusters: Array[Vector3]=[top+Vector3.UP*0.33]
	for i in range(7):
		var angle:=float(i)*2.399+rng.randf_range(-0.28,0.28)
		var dir:=Vector3(cos(angle),0,sin(angle))
		var start:=fork.lerp(top,rng.randf_range(0.0,0.62))
		var bend:=start+dir*height*0.19+Vector3.UP*height*0.1
		var tip:=bend+dir*height*0.10+Vector3.UP*height*0.15
		tube(branches,start,bend,0.064,0.039,Color.WHITE)
		tube(branches,bend,tip,0.039,0.014,Color.WHITE)
		clusters.append(tip)
		var twig:=bend+dir.rotated(Vector3.UP,0.85)*height*0.16+Vector3.UP*height*0.19
		tube(branches,bend,twig,0.031,0.01,Color.WHITE,6)
		clusters.append(twig)
	var shadow_mesh:=SphereMesh.new()
	shadow_mesh.radius=0.5
	shadow_mesh.height=1.0
	shadow_mesh.radial_segments=8
	shadow_mesh.rings=4
	var shadows:=MultiMesh.new()
	shadows.transform_format=MultiMesh.TRANSFORM_3D
	shadows.mesh=shadow_mesh
	shadows.instance_count=clusters.size()
	for i in range(clusters.size()):
		var cluster:=leaf_cluster(seed_value+31*i,170)
		var arrays:=cluster.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var factor:=height*rng.randf_range(0.40,0.55)
		shadows.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor*0.73),clusters[i]))
		for j in range(vertices.size()):
			crown.set_normal(normals[j])
			crown.set_color(colors[j].lerp(Color(0.56,0.76,0.47),float(i%3)*0.13))
			crown.add_vertex(clusters[i]+vertices[j]*factor)
	# Root flares are merged into the trunk mesh. The inexpensive proxy
	# casts a leafy crown shadow without drawing 40k leaf triangles again.
	for i in range(5):
		var angle:=TAU*i/5.0
		var end:=Vector3(cos(angle)*0.31,0.015,sin(angle)*0.31)
		tube(branches,Vector3.UP*0.18,end,0.075,0.012,Color.WHITE,6)
	mesh_at("Branchwork",branches.commit(),bark,p)
	mesh_at("LivingCrown",crown.commit(),leaves,p,false)
	var proxy:=MultiMeshInstance3D.new()
	proxy.name="CrownShadow"
	proxy.multimesh=shadows
	proxy.position=p
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(proxy)

func flower_bed(p: Vector3,seed_value: int,r: float) -> void:
	rng.seed=seed_value
	var stem:=SurfaceTool.new()
	stem.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flower:=SurfaceTool.new()
	flower.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(95):
		var a:=rng.randf()*TAU
		var radius:=sqrt(rng.randf())*r
		var base:=Vector3(cos(a)*radius,0,sin(a)*radius)
		var h:=rng.randf_range(0.10,0.31)
		var top:=base+Vector3.UP*h
		tube(stem,base,top,0.009,0.004,Color("#71934f"),4)
		var leaf_tip:=base+Vector3(cos(a)*0.10,h*0.68,sin(a)*0.10)
		triangle(stem,base+Vector3.UP*h*0.42,leaf_tip+Vector3(0.035,0.0,0.02),leaf_tip,Vector3.UP,Color("#5f9148"))
		var col:=Color("#e7c6cf") if i%3==0 else (Color("#f1e4c5") if i%3==1 else Color("#a38bbb"))
		var size:=rng.randf_range(0.035,0.064)
		for j in range(5):
			var ang:=TAU*j/5.0+a
			var v:=Vector3(cos(ang),0.15,sin(ang))*size
			var across:=Vector3(-sin(ang),0,cos(ang))*size*0.52
			triangle(flower,top,top+v+across,top+v*1.65,Vector3.UP,col)
			triangle(flower,top,top+v*1.65,top+v-across,Vector3.UP,col)
	mesh_at("Stems",stem.commit(),blossoms,p,false)
	mesh_at("Petals",flower.commit(),blossoms,p,false)

func setup(collider: Callable) -> void:
	name="SkyGarden"
	collision_callback=collider
	stone=material(Color("#c6bba3"))
	bronze=material(Color("#9c773f"),0.48,0.32)
	bark=material(Color("#6e5941"))
	bark.cull_mode=BaseMaterial3D.CULL_DISABLED
	soil=material(Color("#594931"))
	blossoms=material(Color.WHITE)
	blossoms.vertex_color_use_as_albedo=true
	blossoms.cull_mode=BaseMaterial3D.CULL_DISABLED
	leaves=ShaderMaterial.new()
	leaves.shader=Shader.new()
	leaves.shader.code="""shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float sway=sin(TIME*1.45+VERTEX.y*1.6+MODEL_MATRIX[3].x)*0.028;
	VERTEX.x+=sway*clamp(VERTEX.y,0.0,4.0);
	VERTEX.z+=cos(TIME*1.12+VERTEX.x*2.0)*0.035;
}
void fragment(){
	ALBEDO=COLOR.rgb*vec3(0.25,0.45,0.19);
	ROUGHNESS=0.92;
	SPECULAR=0.13;
	BACKLIGHT=vec3(0.12,0.20,0.04);
}"""
	water=ShaderMaterial.new()
	water.shader=Shader.new()
	water.shader.code="""shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec2 p=UV-0.5;
	float r=length(p);
	float w=sin(r*105.0-TIME*4.2)+sin(p.x*75.0+p.y*58.0+TIME*1.4)*0.24;
	float glint=pow(max(0.0,sin(r*105.0-TIME*4.2)),14.0);
	ALBEDO=mix(vec3(0.11,0.31,0.34),vec3(0.38,0.68,0.66),0.52+w*0.16)+glint*0.07;
	ROUGHNESS=0.27;
	SPECULAR=0.45;
	NORMAL_MAP=vec3(0.5+0.04*sin(p.x*55.0+TIME),0.5+0.04*cos(p.y*58.0+TIME),1.0);
}"""
	jet=ShaderMaterial.new()
	jet.shader=Shader.new()
	jet.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
varying float stream_y;
void vertex(){ stream_y=VERTEX.y; }
void fragment(){
	float flow=0.5+0.5*sin(stream_y*17.0+TIME*8.0);
	ALBEDO=mix(vec3(0.36,0.70,0.78),vec3(0.91,0.97,0.95),flow);
}"""
	var center:=Vector3(-12.8,FLOOR,-60)
	disk("FountainFoundation",center+Vector3.UP*0.13,2.05,0.26,stone)
	disk("Basin",center+Vector3.UP*0.26,1.88,0.28,stone,1.98)
	rim("CarvedBasinLip",center+Vector3.UP*0.48,1.91,0.18,stone)
	rim("BronzeInlay",center+Vector3.UP*0.43,1.99,0.055,bronze)
	disk("Water",center+Vector3.UP*0.42,1.83,0.015,water).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disk("Pedestal",center+Vector3.UP*0.66,0.47,0.49,stone,0.31)
	disk("FountainCup",center+Vector3.UP*1.04,0.34,0.21,stone,0.58)
	rim("CupTrim",center+Vector3.UP*1.16,0.55,0.06,bronze)
	disk("WaterSource",center+Vector3.UP*1.17,0.39,0.055,water)
	var jets:=SurfaceTool.new()
	jets.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(10):
		var angle:=TAU*i/10.0
		var dir:=Vector3(cos(angle),0,sin(angle))
		var prev:=dir*0.39+Vector3.UP*1.2
		for j in range(1,15):
			var t:=float(j)/14.0
			var pos:=dir*(0.39+1.10*t)+Vector3.UP*(lerpf(1.20,0.43,t)+sin(t*PI)*0.43)
			tube(jets,prev,pos,0.018,0.018,Color.WHITE,5)
			prev=pos
	mesh_at("FlowingJets",jets.commit(),jet,center,false)
	collider.call(center+Vector3.UP*0.65,Vector3(3.75,1.3,3.75),2)
	for i in range(4):
		var p:=Vector3(-15.55,FLOOR,[-53.0,-57.0,-65.5,-70.0][i])
		disk("GardenPlanter",p+Vector3.UP*0.19,1.06,0.38,stone,1.14)
		rim("PlanterInlay",p+Vector3.UP*0.38,1.04,0.075,bronze)
		disk("Earth",p+Vector3.UP*0.36,0.98,0.06,soil)
		tree(p+Vector3.UP*0.39,3.4+float(i%2)*0.4,1827+i*193)
		flower_bed(p+Vector3.UP*0.40,192+i*29,0.87)
		collider.call(p+Vector3.UP*0.6,Vector3(1.90,1.2,1.90),2)
	for z: float in [-55.0,-67.8]:
		var p:=Vector3(-11.7,FLOOR,z)
		box("BenchSeat",p+Vector3.UP*0.52,Vector3(2.0,0.16,0.64),stone)
		for x: float in [-0.70,0.70]:
			box("BenchFoot",p+Vector3(x,0.24,0),Vector3(0.25,0.48,0.48),stone)
		box("BenchInlay",p+Vector3(0,0.49,0.326),Vector3(1.83,0.035,0.02),bronze)
		collider.call(p+Vector3.UP*0.35,Vector3(2.0,0.7,0.65),2)
	water_audio=make_audio("FountainAmbience","res://assets/audio/sfx/sky_garden_water.ogg",center+Vector3.UP*0.9,11.5)
	bird_audio=make_audio("GardenBirdsong","res://assets/audio/sfx/sky_garden_birds.ogg",Vector3(-15.55,2.4,-57),16.0)

func make_audio(label: String,path: String,p: Vector3,distance: float) -> AudioStreamPlayer3D:
	var player:=AudioStreamPlayer3D.new()
	player.name=label
	var stream:=load(path) as AudioStreamOggVorbis
	if stream: stream.loop=true
	player.stream=stream
	player.position=p
	player.max_distance=distance
	player.unit_size=3.5
	player.volume_db=-80.0
	add_child(player)
	return player

func set_day(t: float) -> void:
	visible=t>0.56
	for player in [water_audio,bird_audio]:
		if not is_instance_valid(player) or not player.stream: continue
		if t>0.80:
			if not player.playing: player.play()
			player.volume_db=(-25.0 if player==water_audio else -28.0)+linear_to_db(maxf(0.001,smoothstep(0.80,1.0,t)))
		elif player.playing:
			player.stop()
