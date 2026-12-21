extends Node3D
# Procedural daylight-only garden. One branch mesh and one leaf mesh per tree,
# shared materials; no per-leaf nodes, lights or physics bodies.
var water_audio: AudioStreamPlayer3D
var bird_audio: AudioStreamPlayer3D
var rng:=RandomNumberGenerator.new()
var stone: ShaderMaterial
var bronze: StandardMaterial3D
var bark: ShaderMaterial
var leaves: ShaderMaterial
var blossoms: StandardMaterial3D
var soil: ShaderMaterial
var water: ShaderMaterial
var jet: ShaderMaterial
var solar_orb: Node3D
var solar_outer: Node3D
var solar_inner: Node3D
var solar_cross: Node3D
var fountain_center: Vector3
var garden_time:=0.0
var butterflies: MultiMeshInstance3D
var tree_rotors: Array[Node3D]=[]
var tree_lower_trunks: Array[MeshInstance3D]=[]
var tree_upper_trunks: Array[MeshInstance3D]=[]
var tree_auras: Array[MeshInstance3D]=[]
var link_material: ShaderMaterial
var link_halo_material: ShaderMaterial
const TREE_GAP:=0.20
const TREE_TURN_SPEED:=-TAU/60.0
const ORB_HEIGHT:=2.20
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
		# Smooth cylinder normals follow the actual curved surface.
		for pair in [[p0,n0],[p2,n1],[p1,n1],[p0,n0],[p3,n0],[p2,n1]]:
			st.set_normal(pair[1])
			st.set_color(col)
			st.add_vertex(pair[0])

static func leaf_cluster(seed_value: int,amount: int=240,detailed: bool=true) -> ArrayMesh:
	# Narrow, rounded olive/laurel blades with a softly curved midrib.
	# Every leaf is real opaque geometry; no alpha-card overdraw.
	var gen:=RandomNumberGenerator.new()
	gen.seed=seed_value
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(amount):
		var v:=Vector3(gen.randf_range(-1,1),gen.randf_range(-1,1),gen.randf_range(-1,1)).normalized()
		if v.length_squared()<0.1: v=Vector3.UP
		var center:=v*gen.randf_range(0.10,0.49)
		var normal:=(v+Vector3.UP*0.52).normalized()
		if normal.length_squared()<0.1: normal=Vector3.UP
		var axis:=normal.cross(Vector3.FORWARD).normalized()
		if axis.length_squared()<0.1: axis=normal.cross(Vector3.RIGHT).normalized()
		var span:=axis.rotated(normal,gen.randf_range(0,TAU))
		var across:=normal.cross(span)
		var len:=gen.randf_range(0.057,0.105)*(1.0 if detailed else 1.21)
		var wide:=len*gen.randf_range(0.43,0.64)
		var shape: Array[Vector2]=[Vector2(-1,0),Vector2(-0.45,0.82),Vector2(0.18,1),Vector2(0.67,0.62),Vector2(1,0),Vector2(0.67,-0.62),Vector2(0.18,-1),Vector2(-0.45,-0.82)]
		if not detailed:
			shape=[Vector2(-1,0),Vector2(-0.36,0.95),Vector2(0.45,0.82),Vector2(1,0),Vector2(0.45,-0.82),Vector2(-0.36,-0.95)]
		var color:=Color(0.53,0.67,0.42).lerp(Color(0.94,0.95,0.74),gen.randf())
		for j in range(shape.size()):
			for q: Vector2 in [shape[j],shape[(j+1)%shape.size()],Vector2.ZERO]:
				var ridge:=maxf(0.0,1.0-absf(q.y))*maxf(0.0,1.0-absf(q.x))*len*0.18
				st.set_normal((normal+across*q.y*0.19).normalized())
				st.set_color(color)
				st.set_uv(Vector2(q.x*0.5+0.5,q.y*0.5+0.5))
				st.add_vertex(center+span*q.x*len+across*q.y*wide+normal*ridge)
	return st.commit()

# Horizontal end rings preserve a genuine, parallel 20 cm separation.
# The foliage and rotating shadow proxy share the exact same pivot.
func horizontal_trunk(st: SurfaceTool,a: Vector3,b: Vector3,ra: float,rb: float,cap_bottom: bool=false,cap_top: bool=false) -> void:
	for i in range(12):
		var angle:=TAU*i/12.0
		var next:=TAU*(i+1)/12.0
		var n0:=Vector3(cos(angle),0,sin(angle))
		var n1:=Vector3(cos(next),0,sin(next))
		var p0:=a+n0*ra
		var p1:=a+n1*ra
		var p2:=b+n1*rb
		var p3:=b+n0*rb
		for pair in [[p0,n0],[p2,n1],[p1,n1],[p0,n0],[p3,n0],[p2,n1]]:
			st.set_normal(pair[1])
			st.set_color(Color.WHITE)
			st.add_vertex(pair[0])
		if cap_bottom: triangle(st,a,p1,p0,Vector3.DOWN,Color.WHITE)
		if cap_top: triangle(st,b,p3,p2,Vector3.UP,Color.WHITE)

func make_tree_links() -> void:
	link_material=ShaderMaterial.new()
	link_material.shader=Shader.new()
	link_material.shader.code="""shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
void vertex(){
	float t=UV.y;
	float angle=TIME*0.91+sin(t*8.0+TIME*1.7)*0.13;
	float c=cos(angle),s=sin(angle);
	VERTEX.xz=mat2(vec2(c,s),vec2(-s,c))*VERTEX.xz;
}
void fragment(){
	float t=UV.y;
	// Bright, narrow energy cores remain legible against pale sky.
	// Soft edges stay transparent; the space between the strands is open.
	float edge=pow(max(0.0,1.0-abs(UV.x*2.0-1.0)),0.73);
	float fade=smoothstep(0.0,0.07,t)*(1.0-smoothstep(0.93,1.0,t));
	float pulse=0.58+0.42*sin(t*13.0-TIME*2.7);
	vec3 energy=mix(vec3(0.065,0.84,0.37),vec3(1.0,0.83,0.25),pulse);
	ALBEDO=mix(energy,vec3(1.0,0.98,0.74),pow(edge,5.0)*0.30);
	EMISSION=energy*0.18;
	ALPHA=edge*fade*(0.64+0.32*pulse);
}"""
	link_halo_material=ShaderMaterial.new()
	link_halo_material.shader=Shader.new()
	link_halo_material.shader.code="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
void vertex(){
	vec4 center=VIEW_MATRIX*MODEL_MATRIX[3];
	POSITION=PROJECTION_MATRIX*(center+vec4(VERTEX.xy,0.0,0.0));
}
void fragment(){
	vec2 q=UV*2.0-1.0;
	float r=length(q);
	float glow=exp(-q.x*q.x*8.5-q.y*q.y*8.5)*(1.0-smoothstep(0.65,1.0,r));
	float motes=0.0;
	for(int i=0;i<6;i++){
		float k=float(i);
		float t=fract(TIME*(0.22+k*0.013)+k*0.173);
		vec2 p=vec2(sin(k*2.3+t*5.1)*0.34,(t-0.5)*1.15);
		float spark=exp(-dot(q-p,q-p)*1130.0);
		motes+=spark*sin(t*3.14159)*0.96;
	}
	ALBEDO=mix(vec3(0.93,0.98,0.75),vec3(0.33,0.78,0.54),r);
	ALPHA=clamp(glow*(0.17+0.024*sin(TIME*1.8))+motes,0.0,1.0);
}"""

func thread_point(t: float,strand: int,blade: int,side: float,radius: float) -> Vector3:
	var phase:=float(strand)*TAU/3.0+t*TAU*0.78+sin(t*11.0+float(strand))*0.29
	var orbit:=radius*(0.12+0.60*pow(maxf(0.0,sin(t*PI)),0.65))
	var center:=Vector3(cos(phase)*orbit,(t-0.5)*TREE_GAP,sin(phase)*orbit)
	var across:=Vector3(cos(phase+PI*0.5*blade),0,sin(phase+PI*0.5*blade))
	var width:=0.0055+0.0040*sin(t*PI)
	return center+across*side*width

func tree_link(p: Vector3,radius: float) -> void:
	# No shell or solid cylinder at all: three free-standing gossamer
	# filaments, with almost all of the space between the trunks empty.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in range(3):
		for blade in range(2):
			for j in range(20):
				var a:=float(j)/20.0
				var b:=float(j+1)/20.0
				for sample: Vector2 in [Vector2(-1,a),Vector2(1,a),Vector2(1,b),Vector2(-1,a),Vector2(1,b),Vector2(-1,b)]:
					st.set_uv(Vector2(sample.x*0.5+0.5,sample.y))
					st.add_vertex(thread_point(sample.y,strand,blade,sample.x,radius))
	var aura:=mesh_at("LifeLink",st.commit(),link_material,p+Vector3.UP*TREE_GAP*0.5,false)
	tree_auras.append(aura)
	var halo:=QuadMesh.new()
	halo.size=Vector2(0.44,0.38)
	mesh_at("LifeLinkHalo",halo,link_halo_material,aura.position,false).extra_cull_margin=0.5

func tree(p: Vector3,height: float,seed_value: int,leaf_count: int=255,detailed: bool=true,shadow_proxy: bool=true) -> void:
	rng.seed=seed_value
	var trunk:=SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var branches:=SurfaceTool.new()
	branches.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown:=SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root:=Vector3.ZERO
	var lower:=Vector3(rng.randf_range(-0.10,0.10),height*0.20,0.04)
	var fork:=Vector3(0.16,height*0.44,-0.08)
	var middle:=Vector3(-0.02,height*0.61,0.07)
	var top:=Vector3(-0.12,height*0.79,0.11)
	var cut:=lower.lerp(fork,0.88)
	var cut_radius:=lerpf(0.13,0.096,0.88)
	horizontal_trunk(trunk,root,lower,0.17,0.13)
	horizontal_trunk(trunk,lower,cut,0.13,cut_radius,false,true)
	horizontal_trunk(branches,cut,fork,cut_radius,0.096,true,false)
	tube(branches,fork,middle,0.096,0.063,Color.WHITE,10)
	tube(branches,middle,top,0.063,0.031,Color.WHITE,10)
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
		var cluster:=leaf_cluster(seed_value+31*i,leaf_count,detailed)
		var arrays:=cluster.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var uvs: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var factor:=height*rng.randf_range(0.40,0.55)
		shadows.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor*0.73),clusters[i]))
		for j in range(vertices.size()):
			crown.set_normal(normals[j])
			crown.set_uv(uvs[j])
			crown.set_color(colors[j].lerp(Color(0.56,0.76,0.47),float(i%3)*0.13))
			crown.add_vertex(clusters[i]+vertices[j]*factor)
	# Root flares are merged into the trunk mesh. The inexpensive proxy
	# casts a leafy crown shadow without drawing 40k leaf triangles again.
	for i in range(5):
		var angle:=TAU*i/5.0
		var end:=Vector3(cos(angle)*0.31,0.015,sin(angle)*0.31)
		tube(trunk,Vector3.UP*0.18,end,0.075,0.012,Color.WHITE,6)
	var lower_mesh:=mesh_at("RootedTrunk",trunk.commit(),bark,p)
	tree_lower_trunks.append(lower_mesh)
	var rotor:=Node3D.new()
	rotor.name="FloatingTreeCrown"
	add_child(rotor)
	rotor.position=p+cut+Vector3.UP*TREE_GAP
	tree_rotors.append(rotor)
	var upper_mesh:=mesh_at("FloatingBranchwork",branches.commit(),bark,-cut)
	upper_mesh.reparent(rotor,false)
	tree_upper_trunks.append(upper_mesh)
	var crown_mesh:=mesh_at("LivingCrown",crown.commit(),leaves,-cut,false)
	crown_mesh.reparent(rotor,false)
	if shadow_proxy:
		var proxy:=MultiMeshInstance3D.new()
		proxy.name="CrownShadow"
		proxy.multimesh=shadows
		proxy.position=-cut
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		rotor.add_child(proxy)
	tree_link(p+cut,cut_radius)

# Curved petals and leaves, in a single mesh per planting bed.
func petal(st: SurfaceTool,base: Vector3,angle: float,size: float,lift: float,col: Color) -> void:
	var dir:=Vector3(cos(angle),0,sin(angle))
	var across:=Vector3(-sin(angle),0,cos(angle))
	var mid:=base+dir*size*0.65+Vector3.UP*lift*0.45
	var tip:=base+dir*size*1.05+Vector3.UP*lift
	var a:=base+dir*size*0.38+across*size*0.27
	var b:=mid+across*size*0.43
	var c:=tip+across*size*0.13
	var d:=tip-across*size*0.13
	var e:=mid-across*size*0.43
	var f:=base+dir*size*0.38-across*size*0.27
	var n:=(Vector3.UP-dir*0.35).normalized()
	for edge in [[base,a],[a,b],[b,c],[c,d],[d,e],[e,f],[f,base]]:
		triangle(st,edge[0],edge[1],mid+Vector3.UP*size*0.13,n,col)

func flower_bed(p: Vector3,seed_value: int,r: float) -> void:
	rng.seed=seed_value
	var stem:=SurfaceTool.new()
	stem.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flower:=SurfaceTool.new()
	flower.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Living ground cover obscures the sterile flat soil. Dense groups
	# rather than evenly spaced stick flowers.
	for i in range(175):
		var a:=rng.randf()*TAU
		var radius:=lerpf(0.20,r,sqrt(rng.randf()))
		var base:=Vector3(cos(a)*radius,0.018,sin(a)*radius)
		var col:=Color("#394f2b").lerp(Color("#788b42"),rng.randf())
		for j in range(3):
			petal(stem,base,a+TAU*j/3.0+rng.randf()*0.5,rng.randf_range(0.07,0.14),rng.randf_range(0.04,0.09),col)
	# Six clustered drifts of ivory, muted lilac and dusty blush blossoms.
	for group in range(7):
		var ga:=TAU*group/7.0+0.1
		var group_center:=Vector3(cos(ga)*r*0.67,0,sin(ga)*r*0.67)
		for i in range(8):
			var a:=rng.randf()*TAU
			var radius:=sqrt(rng.randf())*0.19
			var base:=group_center+Vector3(cos(a)*radius,0,sin(a)*radius)
			var h:=rng.randf_range(0.12,0.25)
			var top:=base+Vector3.UP*h+Vector3(cos(a)*0.025,0,sin(a)*0.025)
			tube(stem,base,top,0.005,0.003,Color("#3e6134"),5)
			for j in range(2):
				petal(stem,base.lerp(top,0.35+0.18*j),a+PI*j,0.075,0.025,Color("#527344"))
			var col:=Color("#d4b2b5") if group%3==0 else (Color("#e4d8b3") if group%3==1 else Color("#907ca9"))
			var size:=rng.randf_range(0.042,0.065)
			for j in range(6):
				petal(flower,top,TAU*j/6.0+a,size,size*0.34,col)
				if group%3!=2:
					petal(flower,top+Vector3.UP*0.009,TAU*(j+0.5)/6.0+a,size*0.59,size*0.49,col.darkened(0.12))
			tube(flower,top,top+Vector3.UP*0.017,size*0.18,size*0.13,Color("#bd8d42"),7)
	mesh_at("GroundCover",stem.commit(),blossoms,p,false)
	mesh_at("LayeredFlowers",flower.commit(),blossoms,p,false)

func textured_surface(color: Vector3,bark_mode: bool=false) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform vec3 main_color;
uniform bool bark_mode=false;
varying vec3 mp;
void vertex(){mp=VERTEX;}
void fragment(){
	float a=sin(mp.x*19.7+sin(mp.z*15.1+mp.y*8.2)*1.1);
	float b=sin(mp.z*25.3+mp.y*12.5+sin(mp.x*19.4)*1.1);
	float grain=a*b;
	if(bark_mode){
		float q=atan(mp.z,mp.x)*16.0+sin(mp.y*9.8)*0.7;
		float grooves=pow(0.5+0.5*sin(q+sin(mp.y*4.5)*0.8),5.0);
		ALBEDO=main_color*(0.90+grain*0.075-grooves*0.35);
	}else{
		ALBEDO=main_color*(0.95+grain*0.05);
	}
	ROUGHNESS=0.92;
	SPECULAR=0.13;
}"""
	mat.set_shader_parameter("main_color",color)
	mat.set_shader_parameter("bark_mode",bark_mode)
	return mat

func ornament_batch(parent: Node3D,label: String,model: Mesh,mat: Material,poses: Array[Transform3D]) -> void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=model
	mm.instance_count=poses.size()
	for i in range(poses.size()):
		mm.set_instance_transform(i,poses[i])
	var batch:=MultiMeshInstance3D.new()
	batch.name=label
	batch.multimesh=mm
	batch.material_override=mat
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)

func make_fountain_orb(center: Vector3) -> void:
	fountain_center=center
	solar_orb=Node3D.new()
	solar_orb.name="GardenSolarHeart"
	add_child(solar_orb)
	solar_orb.position=center+Vector3.UP*ORB_HEIGHT
	var sphere:=SphereMesh.new()
	sphere.radius=0.33
	sphere.height=0.66
	sphere.radial_segments=32
	sphere.rings=16
	var solar:=ShaderMaterial.new()
	solar.shader=Shader.new()
	solar.shader.code="""shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled;
void fragment(){
	vec3 light_color=vec3(1.0,0.88,0.50);
	ALBEDO=light_color;
	EMISSION=light_color*1.25;
}"""
	var core:=mesh_at("SolarCore",sphere,solar,Vector3.ZERO,false)
	core.reparent(solar_orb,false)
	var aura_mesh:=QuadMesh.new()
	aura_mesh.size=Vector2(2.05,2.05)
	var aura:=ShaderMaterial.new()
	aura.shader=Shader.new()
	aura.shader.code="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
void vertex(){
	vec4 center=VIEW_MATRIX*MODEL_MATRIX[3];
	POSITION=PROJECTION_MATRIX*(center+vec4(VERTEX.xy,0.0,0.0));
}
void fragment(){
	float r=length(UV*2.0-1.0);
	float glow=exp(-r*r*7.8)*(1.0-smoothstep(0.69,1.0,r));
	ALBEDO=mix(vec3(1.0,0.92,0.60),vec3(0.96,0.51,0.12),r);
	ALPHA=glow*0.64;
}"""
	var halo:=mesh_at("SolarHalo",aura_mesh,aura,Vector3.ZERO,false)
	halo.reparent(solar_orb,false)
	halo.extra_cull_margin=1.5
	solar_outer=Node3D.new()
	solar_outer.name="CarvedOuterOrbit"
	solar_orb.add_child(solar_outer)
	solar_inner=Node3D.new()
	solar_inner.name="InnerOrbit"
	solar_orb.add_child(solar_inner)
	solar_cross=Node3D.new()
	solar_cross.name="CrossOrbit"
	solar_orb.add_child(solar_cross)
	var dark:=material(Color("#605b48"),0.68,0.18)
	var segments: Array[Transform3D]=[]
	var diamonds: Array[Transform3D]=[]
	var segment_mesh:=BoxMesh.new()
	segment_mesh.size=Vector3(0.29,0.105,0.15)
	var gem:=BoxMesh.new()
	gem.size=Vector3(0.065,0.024,0.065)
	for i in range(12):
		var a:=TAU*i/12.0
		segments.append(Transform3D(Basis(Vector3.UP,-a+PI*0.5),Vector3(cos(a)*0.61,0,sin(a)*0.61)))
		diamonds.append(Transform3D(Basis(Vector3.UP,-a+PI*0.25),Vector3(cos(a)*0.61,0.065,sin(a)*0.61)))
	ornament_batch(solar_outer,"OrbitSegments",segment_mesh,dark,segments)
	ornament_batch(solar_outer,"OrbitDiamonds",gem,bronze,diamonds)
	for pair in [[solar_inner,0.45,0.065],[solar_cross,0.51,0.045]]:
		var torus:=TorusMesh.new()
		torus.inner_radius=pair[1]-pair[2]*0.5
		torus.outer_radius=pair[1]+pair[2]*0.5
		torus.rings=40
		torus.ring_segments=8
		var ring:=mesh_at("SolarOrbit",torus,bronze,Vector3.ZERO,false)
		ring.reparent(pair[0],false)
	advance(0.0)

func advance(delta: float) -> void:
	if not visible or not is_instance_valid(solar_orb): return
	garden_time+=delta
	update_butterflies()
	for rotor in tree_rotors:
		rotor.rotation.y=fposmod(garden_time*TREE_TURN_SPEED,TAU)
	solar_orb.position=fountain_center+Vector3.UP*(ORB_HEIGHT+0.055*sin(garden_time*1.3))
	solar_outer.rotation=Vector3(0.48+sin(garden_time*0.31)*0.15,garden_time*0.38,0.30)
	solar_inner.rotation=Vector3(1.12,garden_time*-0.52,0.28+garden_time*0.16)
	solar_cross.rotation=Vector3(-0.83,garden_time*0.29,-0.48-garden_time*0.24)

# Enamel and engraved solar emblem are shaded directly on the seat,
# not duplicate coplanar geometry.
func bench_surface() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
varying vec3 local;
varying vec3 n;
void vertex(){local=VERTEX; n=NORMAL;}
float line_at(float x,float k,float w){return 1.0-smoothstep(w,w+0.004,abs(x-k));}
void fragment(){
	vec2 p=local.xz; float r=length(p); float a=atan(p.y,p.x);
	vec3 stone=vec3(0.32,0.27,0.19)*(0.9+0.1*sin(p.x*34.0+sin(p.y*43.0)));
	vec3 teal=vec3(0.055,0.23,0.26), gold=vec3(0.56,0.34,0.10);
	float frame=max(line_at(abs(p.x),0.94,0.012),line_at(abs(p.y),0.281,0.011));
	float panel=smoothstep(0.31,0.33,abs(p.x))*(1.0-smoothstep(0.87,0.89,abs(p.x)))*(1.0-smoothstep(0.18,0.20,abs(p.y)));
	float diamonds=1.0-smoothstep(0.086,0.092,abs(abs(p.x)-0.60)+abs(p.y));
	float solar=1.0-smoothstep(0.117,0.121,r);
	float orbit=max(line_at(length(vec2(p.x,p.y*1.9)),0.215,0.006),line_at(length(vec2(p.y,p.x*1.9)),0.215,0.006));
	float rays=step(0.86,cos(a*12.0))*smoothstep(0.14,0.15,r)*(1.0-smoothstep(0.177,0.185,r));
	float inlay=max(max(frame,diamonds),max(orbit,rays));
	vec3 orb=mix(vec3(0.23,0.09,0.018),vec3(0.86,0.57,0.17),sqrt(max(0.0,1.0-r*r/0.0144)));
	ALBEDO=mix(mix(mix(stone,teal,panel),orb,solar),gold,inlay);
	METALLIC=inlay*0.45; ROUGHNESS=0.46;
	if(n.y<0.7){ALBEDO=mix(stone,gold,line_at(local.y,0.027,0.009));}
}"""
	return mat

# Local procedural water, no screen-reading refraction or expensive extra
# render passes on mobile. Its floor caustics and depth tint are a visual
# approximation of clear moving water, not a second transparent surface.
func living_water(radius: float,jet_impacts: bool) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode cull_back;
uniform float basin_radius=1.83;
uniform bool jet_impacts=true;
uniform float pattern_strength=0.80;
varying vec2 water_pos;
void vertex(){water_pos=VERTEX.xz;}
void fragment(){
	vec2 p=water_pos;
	float r=length(p);
	float a=atan(p.y,p.x);
	float sector=floor(a/0.62831853+0.5)*0.62831853;
	vec2 impact=vec2(cos(sector),sin(sector))*1.49;
	float d=length(p-impact);
	float time=TIME;
	float swell=sin(dot(p,vec2(6.4,3.8))-time*1.8);
	float cross_wave=sin(dot(p,vec2(-4.2,9.1))+time*1.35);
	float distortion=sin(p.y*7.0+time*0.9)*0.19;
	vec2 q=p+vec2(swell,cross_wave)*0.035;
	// Interlocking, thin refracted light curves, rather than large white tiles.
	float c1=abs(sin(q.x*17.0+sin(q.y*11.0+time*0.85)*1.7+distortion));
	float c2=abs(sin(q.y*19.0+sin(q.x*13.0-time*0.65)*1.5));
	float caustics=pow(max(0.0,1.0-min(c1,c2)),8.0);
	float shallow=smoothstep(basin_radius*0.50,basin_radius,r);
	float ripple_distance=jet_impacts?d:r;
	float falloff=exp(-ripple_distance*(jet_impacts?5.5:7.0));
	float pulse=sin(ripple_distance*62.0-time*8.0);
	float rings=pow(max(0.0,0.5+0.5*pulse),10.0)*falloff;
	float foam=jet_impacts?exp(-d*d*920.0)*(0.45+0.23*sin(time*7.0+sector*8.0)):0.0;
	vec3 deep=vec3(0.018,0.085,0.12);
	vec3 aqua=vec3(0.045,0.28,0.31);
	vec3 water_color=mix(deep,aqua,0.22+0.68*shallow+0.045*swell);
	// Soft sky reflection at a grazing angle; light remains localized.
	float fresnel=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),3.0);
	ALBEDO=water_color+pattern_strength*(caustics*vec3(0.085,0.18,0.16)*(0.48+0.52*shallow)
		+rings*vec3(0.20,0.42,0.43))+foam*vec3(0.53,0.68,0.63)
		+fresnel*vec3(0.095,0.145,0.17);
	float ripple_slope=cos(ripple_distance*62.0-time*8.0)*falloff;
	vec2 radial_dir=jet_impacts?(p-impact)/max(d,0.015):p/max(r,0.015);
	NORMAL_MAP=vec3(vec2(0.5)+vec2(swell,cross_wave)*0.042+radial_dir*ripple_slope*0.068*pattern_strength,1.0);
	ROUGHNESS=0.19+0.13*foam;
	SPECULAR=0.53;
}"""
	mat.set_shader_parameter("basin_radius",radius)
	mat.set_shader_parameter("jet_impacts",jet_impacts)
	mat.set_shader_parameter("pattern_strength",0.80)
	return mat

func flowing_gold() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode cull_back;
varying vec3 local_pos;
varying vec3 local_normal;
void vertex(){local_pos=VERTEX;local_normal=NORMAL;}
void fragment(){
	float angle=atan(local_pos.z,local_pos.x);
	float wave=pow(max(0.0,0.5+0.5*cos(angle+TIME*0.62)),15.0);
	float echo=pow(max(0.0,0.5+0.5*cos(angle+TIME*0.62+2.75)),24.0)*0.50;
	float crest=smoothstep(0.0,0.84,local_normal.y);
	float streak=clamp(wave+echo,0.0,1.0);
	vec3 gold=mix(vec3(0.27,0.12,0.027),vec3(0.66,0.39,0.105),0.40+crest*0.60);
	ALBEDO=mix(gold,vec3(0.89,0.65,0.24),streak*0.72);
	EMISSION=vec3(1.0,0.64,0.18)*(0.025+streak*(0.29+crest*0.65));
	METALLIC=0.50;
	ROUGHNESS=0.29;
	SPECULAR=0.43;
}"""
	return mat

func fountain_ring_light(center: Vector3) -> void:
	# Match Chapter I's bright rune flash: a gold-white emissive front
	# and an amber wake. Unlike the former thin additive overlay, the
	# entire actual gold band responds, so the pulse is visible in sunlight.
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode cull_back;
uniform float flow_direction=1.0;
uniform float phase_offset=0.0;
uniform float pulse_speed=1.65;
uniform float pulse_energy=3.2;
varying vec2 ring_pos;
void vertex(){ring_pos=VERTEX.xz;}
void fragment(){
	float angle=atan(ring_pos.y,ring_pos.x);
	float phase=angle+TIME*pulse_speed*flow_direction+phase_offset;
	// Two fronts on each circle, always travelling rather than blinking.
	float d=mod(phase+1.5707963,3.1415927)-1.5707963;
	float head=1.0-smoothstep(0.08,0.27,abs(d));
	float wake=smoothstep(-0.06,0.10,d*flow_direction)*(1.0-smoothstep(0.18,0.76,d*flow_direction));
	float flash=head*1.50+wake*0.40;
	vec3 resting_gold=vec3(0.38,0.19,0.052);
	ALBEDO=mix(resting_gold,vec3(1.0,0.79,0.38),clamp(flash*0.8,0.0,1.0));
	EMISSION=vec3(1.0,0.69,0.24)*(0.025+head*pulse_energy+wake*0.72);
	ROUGHNESS=0.44;
	METALLIC=0.34;
	SPECULAR=0.48;
}"""
	var aura_shader:=Shader.new()
	aura_shader.code="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
uniform float flow_direction=1.0;
uniform float phase_offset=0.0;
uniform float pulse_speed=1.65;
uniform float ring_radius=2.70;
varying vec2 ring_pos;
void vertex(){ring_pos=VERTEX.xz;}
void fragment(){
	float angle=atan(ring_pos.y,ring_pos.x);
	float phase=angle+TIME*pulse_speed*flow_direction+phase_offset;
	float d=mod(phase+1.5707963,3.1415927)-1.5707963;
	float head=1.0-smoothstep(0.09,0.32,abs(d));
	float wake=smoothstep(-0.05,0.08,d*flow_direction)*(1.0-smoothstep(0.16,0.76,d*flow_direction));
	float edge=1.0-smoothstep(0.018,0.125,abs(length(ring_pos)-ring_radius));
	ALBEDO=vec3(1.0,0.55,0.13);
	ALPHA=edge*(head*0.43+wake*0.16);
}"""
	for i in range(2):
		var direction:=1.0 if i==0 else -1.0
		var phase:=0.0 if i==0 else PI*0.5
		var radius:=2.7 if i==0 else 2.42
		var width:=0.105 if i==0 else 0.078
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		mat.set_shader_parameter("flow_direction",direction)
		mat.set_shader_parameter("phase_offset",phase)
		mat.set_shader_parameter("pulse_speed",1.65)
		mat.set_shader_parameter("pulse_energy",3.2)
		var torus:=TorusMesh.new()
		torus.inner_radius=radius-width*0.5
		torus.outer_radius=radius+width*0.5
		torus.rings=96
		torus.ring_segments=8
		var band:=mesh_at("FountainGroundLight" if i==0 else "FountainInnerLight",torus,mat,center+Vector3.UP*0.024,false)
		band.scale.y=0.28
		var aura:=ShaderMaterial.new()
		aura.shader=aura_shader
		aura.set_shader_parameter("flow_direction",direction)
		aura.set_shader_parameter("phase_offset",phase)
		aura.set_shader_parameter("pulse_speed",1.65)
		aura.set_shader_parameter("ring_radius",radius)
		var glow:=TorusMesh.new()
		glow.inner_radius=radius-0.13
		glow.outer_radius=radius+0.13
		glow.rings=96
		glow.ring_segments=6
		var halo:=mesh_at("FountainOuterRuneHalo" if i==0 else "FountainInnerRuneHalo",glow,aura,center+Vector3.UP*0.009,false)
		halo.scale.y=0.025

func fountain_solar_motes(center: Vector3) -> void:
	# Eighteen drifting points in one small billboard mesh. Their orbit
	# contracts as they rise, making a subtle visual link to the solar heart.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gen:=RandomNumberGenerator.new()
	gen.seed=9585
	for i in range(18):
		var data:=Color(float(i)/18.0,gen.randf(),gen.randf(),1.0)
		var size:=gen.randf_range(0.045,0.075)
		for uv: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv)
			st.set_color(data)
			st.add_vertex(Vector3((uv.x-0.5)*size,(uv.y-0.5)*size,0))
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,shadows_disabled;
varying float fade;
void vertex(){
	float t=fract(TIME*(0.115+COLOR.b*0.055)+COLOR.r);
	float angle=COLOR.g*6.2831853+t*2.2;
	float start_radius=0.78+COLOR.b*0.65;
	float radius=mix(start_radius,0.25,smoothstep(0.24,0.96,t));
	vec3 pos=vec3(cos(angle)*radius,0.44+1.68*t,sin(angle)*radius);
	pos.xz+=vec2(sin(TIME*1.2+COLOR.g*21.0),cos(TIME*1.1+COLOR.b*19.0))*0.035;
	vec4 view_center=VIEW_MATRIX*MODEL_MATRIX*vec4(pos,1.0);
	POSITION=PROJECTION_MATRIX*(view_center+vec4(VERTEX.xy,0.0,0.0));
	fade=smoothstep(0.0,0.12,t)*(1.0-smoothstep(0.78,1.0,t));
}
void fragment(){
	float r=length(UV*2.0-1.0);
	float halo=exp(-r*r*5.0)*(1.0-smoothstep(0.65,1.0,r));
	float core=1.0-smoothstep(0.12,0.32,r);
	ALBEDO=mix(vec3(1.0,0.57,0.11),vec3(1.0,0.96,0.65),core);
	ALPHA=fade*(halo*0.32+core*0.58);
}"""
	var motes:=mesh_at("FountainSolarMotes",st.commit(),mat,center,false)
	motes.extra_cull_margin=3.0

func fountain_splashes(center: Vector3) -> void:
	# Just 60 little droplets; one mesh, with ballistic motion in vertex
	# shader and soft fade at water contact. No particle simulation.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gen:=RandomNumberGenerator.new()
	gen.seed=4462
	for i in range(10):
		var a:=TAU*float(i)/10.0
		var impact:=Vector3(cos(a)*1.49,0.43,sin(a)*1.49)
		for j in range(6):
			var data:=Color(float(j)/6.0,gen.randf(),gen.randf(),1.0)
			var r:=gen.randf_range(0.009,0.017)
			var equator: Array[Vector3]=[Vector3(r,0,0),Vector3(0,0,r),Vector3(-r,0,0),Vector3(0,0,-r)]
			for k in range(4):
				var next:=(k+1)%4
				triangle(st,impact+Vector3.UP*r*1.4,impact+equator[k],impact+equator[next],Vector3.UP,data)
				triangle(st,impact-Vector3.UP*r,impact+equator[next],impact+equator[k],Vector3.DOWN,data)
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,shadows_disabled;
varying float fade;
void vertex(){
	float t=fract(TIME*(1.35+COLOR.b*0.55)+COLOR.r);
	float a=COLOR.g*6.2831853;
	float reach=0.08+0.10*COLOR.b;
	VERTEX.xz+=vec2(cos(a),sin(a))*reach*t;
	VERTEX.y+=(0.11+0.14*COLOR.b)*4.0*t*(1.0-t);
	fade=smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.74,1.0,t));
}
void fragment(){
	ALBEDO=vec3(0.68,0.90,0.95);
	ALPHA=fade*0.84;
}"""
	var drops:=mesh_at("FountainSplashDroplets",st.commit(),mat,center,false)
	drops.extra_cull_margin=0.3

# Sparse lantern cages sit exactly on the selected existing gold post caps.
# Shared batches, no omnidirectional lights or new collision shapes.
func make_rail_lanterns(sites: Array[Vector3]) -> void:
	var rims: Array[Transform3D]=[]
	var feet: Array[Transform3D]=[]
	var struts: Array[Transform3D]=[]
	var cores: Array[Transform3D]=[]
	for p in sites:
		feet.append(Transform3D(Basis.IDENTITY,p+Vector3.UP*0.025))
		rims.append(Transform3D(Basis.IDENTITY,p+Vector3.UP*0.215))
		cores.append(Transform3D(Basis.IDENTITY,p+Vector3.UP*0.20))
		for i in range(3):
			var a:=TAU*float(i)/3.0
			var dir:=Vector3(cos(a),0,sin(a))
			var start:=p+dir*0.065+Vector3.UP*0.044
			var finish:=p+dir*0.128+Vector3.UP*0.215
			var axis:=(finish-start).normalized()
			var basis:=Basis.looking_at(axis,Vector3.UP)*Basis(Vector3.RIGHT,-PI*0.5)
			struts.append(Transform3D(basis,(start+finish)*0.5))
	var rim_mesh:=TorusMesh.new()
	rim_mesh.inner_radius=0.119
	rim_mesh.outer_radius=0.139
	rim_mesh.rings=24
	rim_mesh.ring_segments=6
	var foot:=CylinderMesh.new()
	foot.top_radius=0.09
	foot.bottom_radius=0.105
	foot.height=0.05
	foot.radial_segments=16
	var strut:=CylinderMesh.new()
	strut.top_radius=0.009
	strut.bottom_radius=0.013
	strut.height=0.183
	strut.radial_segments=6
	var orb:=SphereMesh.new()
	orb.radius=0.080
	orb.height=0.16
	orb.radial_segments=16
	orb.rings=8
	var light_mat:=ShaderMaterial.new()
	light_mat.shader=Shader.new()
	light_mat.shader.code="""shader_type spatial;
render_mode unshaded,shadows_disabled;
void vertex(){
	VERTEX.y+=sin(TIME*1.7+MODEL_MATRIX[3].z*0.43)*0.022;
}
void fragment(){
	float edge=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),2.4);
	ALBEDO=mix(vec3(1.0,0.91,0.60),vec3(0.97,0.52,0.10),edge);
	EMISSION=vec3(1.0,0.69,0.24)*0.42;
}"""
	ornament_batch(self,"GardenLanternFeet",foot,bronze,feet)
	ornament_batch(self,"GardenLanternFrames",rim_mesh,bronze,rims)
	ornament_batch(self,"GardenLanternStruts",strut,bronze,struts)
	ornament_batch(self,"GardenLanternOrbs",orb,light_mat,cores)

func make_butterflies() -> void:
	# A single small mesh shared by four insects. Stylized wing shapes
	# use a curved silhouette and contrasting markings, not opaque quads.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cream:=Color("#fff0b5")
	var edge:=Color("#6c492b")
	var accent:=Color("#dfad63")
	for side: float in [-1.0,1.0]:
		for wing in range(2):
			var center:=Vector3(side*0.040,0,-0.025 if wing==0 else 0.033)
			var shape: Array[Vector3]
			if wing==0:
				shape=[Vector3(side*0.006,0,-0.025),Vector3(side*0.048,0,-0.080),Vector3(side*0.095,0,-0.076),Vector3(side*0.117,0,-0.035),Vector3(side*0.086,0,0.009),Vector3(side*0.009,0,0.012)]
			else:
				shape=[Vector3(side*0.009,0,0.003),Vector3(side*0.086,0,0.010),Vector3(side*0.099,0,0.067),Vector3(side*0.061,0,0.086),Vector3(side*0.020,0,0.062),Vector3(side*0.006,0,0.026)]
			for j in range(shape.size()):
				var a:=shape[j]
				var b:=shape[(j+1)%shape.size()]
				var inset_a:=center.lerp(a,0.86)
				var inset_b:=center.lerp(b,0.86)
				triangle(st,center,inset_a,inset_b,Vector3.UP,cream if j%3!=0 else accent)
				triangle(st,inset_a,a,b,Vector3.UP,edge)
				triangle(st,inset_a,b,inset_b,Vector3.UP,edge)
	tube(st,Vector3(0,0,-0.046),Vector3(0,0,0.046),0.008,0.004,Color("#443026"),6)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=st.commit()
	mm.instance_count=4
	var colors: Array[Color]=[Color("#ffe6a6"),Color("#ebc1ff"),Color("#a5e8ff"),Color("#fff7df")]
	for i in range(4): mm.set_instance_color(i,colors[i])
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode cull_disabled,shadows_disabled;
void vertex(){
	float flap=sin(TIME*40.0+MODEL_MATRIX[3].z*0.8)*0.95+0.12;
	float wing=abs(VERTEX.x);
	VERTEX.y+=wing*sin(flap);
	VERTEX.x*=cos(flap);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	EMISSION=COLOR.rgb*0.10;
	ROUGHNESS=0.78;
}"""
	butterflies=MultiMeshInstance3D.new()
	butterflies.name="GardenButterflies"
	butterflies.multimesh=mm
	butterflies.material_override=mat
	butterflies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	butterflies.extra_cull_margin=0.3
	add_child(butterflies)
	update_butterflies()

func butterfly_position(i: int,t: float) -> Vector3:
	var z: float=[-53.0,-57.0,-65.5,-70.0][i]
	var a:=t*(0.64+float(i)*0.11)+float(i)*1.67
	var r:=0.64+0.21*sin(t*0.74+float(i)*2.0)
	return Vector3(-15.55+cos(a)*r,FLOOR+0.75+0.19*sin(t*2.0+float(i)*1.9)+0.065*sin(t*5.3+float(i)),z+sin(a)*r)

func update_butterflies() -> void:
	if not is_instance_valid(butterflies): return
	for i in range(4):
		var p:=butterfly_position(i,garden_time)
		var ahead:=butterfly_position(i,garden_time+0.04)
		var dir:=ahead-p
		var yaw:=atan2(-dir.x,-dir.z)
		var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.FORWARD,0.18*sin(garden_time*2.5+float(i)))
		butterflies.multimesh.set_instance_transform(i,Transform3D(basis,p))

func setup(collider: Callable) -> void:
	name="SkyGarden"
	make_tree_links()
	stone=textured_surface(Vector3(0.43,0.39,0.30))
	bronze=material(Color("#9c773f"),0.48,0.32)
	bark=textured_surface(Vector3(0.17,0.105,0.061),true)
	soil=textured_surface(Vector3(0.085,0.064,0.038))
	blossoms=material(Color.WHITE)
	blossoms.vertex_color_use_as_albedo=true
	blossoms.cull_mode=BaseMaterial3D.CULL_DISABLED
	leaves=ShaderMaterial.new()
	leaves.shader=Shader.new()
	leaves.shader.code="""shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float sway=sin(TIME*1.45+VERTEX.y*1.6+MODEL_MATRIX[3].x)*0.018;
	VERTEX.x+=sway*clamp(VERTEX.y,0.0,4.0);
	VERTEX.z+=cos(TIME*1.12+VERTEX.x*2.0)*0.035;
}
void fragment(){
	float midrib=1.0-smoothstep(0.005,0.035,abs(UV.y-0.5));
	float fine=1.0-smoothstep(0.015,0.055,abs(sin(UV.x*27.0+abs(UV.y-0.5)*10.0)));
	vec3 leaf=COLOR.rgb*vec3(0.14,0.23,0.075);
	ALBEDO=leaf*(0.92+0.17*sin(UV.x*3.14159)+0.16*midrib+0.055*fine);
	ROUGHNESS=0.92;
	SPECULAR=0.13;
	BACKLIGHT=vec3(0.05,0.085,0.025);
}"""
	water=living_water(1.83,true)
	var cup_water:=living_water(0.39,false)
	var solar_gold:=flowing_gold()
	jet=ShaderMaterial.new()
	jet.shader=Shader.new()
	jet.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,shadows_disabled;
varying vec3 stream_pos;
void vertex(){
	stream_pos=VERTEX;
}
void fragment(){
	float travel=(length(stream_pos.xz)-0.39)/1.10;
	float flow=0.5+0.5*sin(travel*48.0-TIME*15.0);
	float streak=pow(max(0.0,0.5+0.5*sin(travel*92.0-TIME*22.0)),10.0);
	float sheen=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),1.8);
	ALBEDO=mix(vec3(0.20,0.54,0.64),vec3(0.90,0.97,0.98),0.22+flow*0.31+streak*0.25+sheen*0.20);
	ALPHA=0.48+0.23*streak+sheen*0.16;
}"""
	var center:=Vector3(-12.8,FLOOR,-60)
	disk("FountainFoundation",center+Vector3.UP*0.07,2.05,0.14,stone,2.03)
	disk("FoundationMolding",center+Vector3.UP*0.15,2.02,0.09,stone,1.96)
	rim("FoundationGold",center+Vector3.UP*0.17,1.99,0.038,bronze)
	disk("Basin",center+Vector3.UP*0.26,1.88,0.28,stone,1.98)
	rim("CarvedBasinLip",center+Vector3.UP*0.48,1.91,0.18,solar_gold)
	rim("BronzeInlay",center+Vector3.UP*0.43,1.99,0.055,solar_gold)
	rim("BasinLowerInlay",center+Vector3.UP*0.22,1.90,0.026,bronze)
	var basin_glyphs: Array[Transform3D]=[]
	var glyph_mesh:=BoxMesh.new()
	glyph_mesh.size=Vector3(0.085,0.085,0.022)
	for i in range(24):
		var a:=TAU*i/24.0
		var radial:=Vector3(cos(a),0,sin(a))
		var glyph_basis:=Basis(Vector3.UP,-a+PI*0.5)*Basis(Vector3.BACK,PI*0.25)
		basin_glyphs.append(Transform3D(glyph_basis,center+radial*1.962+Vector3.UP*0.33))
	ornament_batch(self,"BasinGoldDiamonds",glyph_mesh,bronze,basin_glyphs)
	disk("Water",center+Vector3.UP*0.42,1.83,0.015,water).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disk("Pedestal",center+Vector3.UP*0.66,0.47,0.49,stone,0.31)
	rim("PedestalFoot",center+Vector3.UP*0.47,0.46,0.05,bronze)
	rim("PedestalCrown",center+Vector3.UP*0.89,0.32,0.055,bronze)
	disk("FountainCup",center+Vector3.UP*1.04,0.34,0.21,stone,0.58)
	rim("CupTrim",center+Vector3.UP*1.16,0.55,0.06,solar_gold)
	disk("WaterSource",center+Vector3.UP*1.17,0.39,0.055,cup_water).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var jets:=SurfaceTool.new()
	jets.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(10):
		var angle:=TAU*i/10.0
		var dir:=Vector3(cos(angle),0,sin(angle))
		var prev:=dir*0.39+Vector3.UP*1.2
		for j in range(1,33):
			var t:=float(j)/32.0
			var pos:=dir*(0.39+1.10*t)+Vector3.UP*(lerpf(1.20,0.43,t)+sin(t*PI)*0.43)
			tube(jets,prev,pos,0.013,0.011,Color.WHITE,8)
			prev=pos
	mesh_at("FlowingJets",jets.commit(),jet,center,false)
	fountain_splashes(center)
	fountain_ring_light(center)
	fountain_solar_motes(center)
	make_fountain_orb(center)
	collider.call(center+Vector3.UP*0.65,Vector3(3.75,1.3,3.75),2)
	for i in range(4):
		var p:=Vector3(-15.55,FLOOR,[-53.0,-57.0,-65.5,-70.0][i])
		disk("GardenPlanter",p+Vector3.UP*0.19,1.06,0.38,stone,1.14)
		rim("PlanterInlay",p+Vector3.UP*0.38,1.04,0.075,bronze)
		rim("PlanterBaseMolding",p+Vector3.UP*0.065,1.055,0.038,bronze)
		rim("PlanterUpperMolding",p+Vector3.UP*0.30,1.13,0.034,stone)
		disk("Earth",p+Vector3.UP*0.36,0.98,0.06,soil)
		tree(p+Vector3.UP*0.39,3.4+float(i%2)*0.4,1827+i*193)
		flower_bed(p+Vector3.UP*0.40,192+i*29,0.87)
		collider.call(p+Vector3.UP*0.6,Vector3(1.90,1.2,1.90),2)
	make_butterflies()
	var bench_mat:=bench_surface()
	for z: float in [-55.0,-67.8]:
		var p:=Vector3(-11.7,FLOOR,z)
		box("BenchSeat",p+Vector3.UP*0.53,Vector3(2.0,0.12,0.64),bench_mat)
		box("BenchMolding",p+Vector3.UP*0.46,Vector3(1.94,0.04,0.60),bronze)
		for x: float in [-0.70,0.70]:
			box("BenchFoot",p+Vector3(x,0.24,0),Vector3(0.20,0.48,0.42),stone)
			box("BenchFootBase",p+Vector3(x,0.065,0),Vector3(0.31,0.13,0.53),stone)
			box("BenchFootCapital",p+Vector3(x,0.42,0),Vector3(0.29,0.09,0.50),stone)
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
