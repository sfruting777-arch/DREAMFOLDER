extends Node3D
# The two open-neck crystal vessels are independent until the ritual joins
# them. Everything is procedural and shared by both halves; no physics or
# extra lights are required for the moving mechanism.
const DURATION:=12.5
const JOIN_AT:=4.8
const REST_HEIGHT:=11.8
const WORK_HEIGHT:=4.0
const COUNT:=36
var rotor: Node3D
var halves: Array[Node3D]=[]
var grains: Array[MultiMesh]=[]
var start_positions: Array[Vector3]=[]
var start_rotations: Array[Vector3]=[]
var clock:=0.0
var park_clock:=-1.0
var age:=0.0
var running:=false
var finished:=false
var joined:=false
var connector: MeshInstance3D
var corona: MultiMesh
var brass: StandardMaterial3D
var amber: StandardMaterial3D
var enamel: StandardMaterial3D
var glow: StandardMaterial3D
var glass: ShaderMaterial
var sand: ShaderMaterial

func metal(color: Color,roughness: float,metalness: float,emission: float=0.0) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=roughness
	mat.metallic=metalness
	if emission>0.0:
		mat.emission_enabled=true
		mat.emission=color
		mat.emission_energy_multiplier=emission
	return mat

func make_materials() -> void:
	brass=metal(Color("#cda050"),0.31,0.64)
	amber=metal(Color("#806039"),0.55,0.38)
	enamel=metal(Color("#235e75"),0.32,0.26)
	glow=metal(Color("#ffbf54"),0.5,0.12,1.35)
	glass=ShaderMaterial.new()
	glass.shader=Shader.new()
	glass.shader.code="""shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
void fragment(){
	float fresnel=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),2.3);
	float sheen=pow(max(0.0,sin(UV.x*6.283185+UV.y*.65)),14.0);
	ALBEDO=mix(vec3(.15,.52,.65),vec3(.65,.90,.95),fresnel);
	ROUGHNESS=.18;
	SPECULAR=.38;
	EMISSION=vec3(.08,.25,.31)*fresnel*.65;
	ALPHA=.12+.46*fresnel+.12*sheen;
}"""
	sand=ShaderMaterial.new()
	sand.shader=Shader.new()
	sand.shader.code="""shader_type spatial;
void fragment(){
	float grain=fract(sin(dot(floor(UV*vec2(140.,96.)),vec2(12.9898,78.233)))*43758.5453);
	float footprint=max(fwidth(UV.x)*140.,fwidth(UV.y)*96.);
	grain=mix(grain,.5,smoothstep(.5,2.,footprint));
	ALBEDO=mix(vec3(.52,.25,.035),vec3(.96,.69,.20),.45+.48*grain);
	EMISSION=vec3(.60,.30,.05)*.32;
	ROUGHNESS=.79;
}"""

# A smooth, revolved profile; profile coordinates are radius and height.
# Triangle winding is clockwise when viewed from outside in Godot.
func lathe(profile: PackedVector2Array,segments: int=48) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(profile.size()-1):
		for i in range(segments):
			for corner in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var p:=profile[corner.y]
				var a:=TAU*float(corner.x)/float(segments)
				var tangent:=profile[mini(corner.y+1,profile.size()-1)]-profile[maxi(0,corner.y-1)]
				var n:=Vector3(cos(a)*tangent.y,-tangent.x,sin(a)*tangent.y).normalized()
				st.set_normal(n)
				st.set_uv(Vector2(float(corner.x)/float(segments),float(corner.y)/float(profile.size()-1)))
				st.add_vertex(Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
	return st.commit()

func mesh_at(parent: Node3D,label: String,model: Mesh,mat: Material,p: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=model
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=p
	return node

func torus(parent: Node3D,label: String,r: float,w: float,y: float,mat: Material) -> MeshInstance3D:
	var model:=TorusMesh.new()
	model.inner_radius=r-w*0.5
	model.outer_radius=r+w*0.5
	model.rings=64
	model.ring_segments=8
	return mesh_at(parent,label,model,mat,Vector3(0,y,0))

func cylinder(parent: Node3D,label: String,r: float,h: float,y: float,mat: Material) -> MeshInstance3D:
	var model:=CylinderMesh.new()
	model.top_radius=r
	model.bottom_radius=r
	model.height=h
	model.radial_segments=48
	return mesh_at(parent,label,model,mat,Vector3(0,y,0))

func build_half(parent: Node3D) -> void:
	# Narrow neck, curved quartz shoulder and broad cylindrical crown.
	var profile:=PackedVector2Array([Vector2(.105,.02),Vector2(.115,.13),Vector2(.16,.26),Vector2(.25,.40),Vector2(.39,.58),Vector2(.55,.76),Vector2(.69,.95),Vector2(.79,1.15),Vector2(.82,1.34),Vector2(.80,1.53),Vector2(.74,1.69)])
	mesh_at(parent,"CrystalVessel",lathe(profile,64),glass).sorting_offset=1.0
	# Granular sand lies against the outer end in both gravity fields.
	var pile:=PackedVector2Array([Vector2(.001,1.02),Vector2(.18,1.07),Vector2(.40,1.18),Vector2(.61,1.30),Vector2(.73,1.42),Vector2(.73,1.65),Vector2(.001,1.65)])
	mesh_at(parent,"GoldenSand",lathe(pile,48),sand)
	cylinder(parent,"CrownEnamel",1.04,.15,1.77,enamel)
	cylinder(parent,"CrownUpper",1.13,.105,1.91,brass)
	cylinder(parent,"CrownDarkInset",.90,.035,1.985,amber)
	torus(parent,"CrownFillet",1.026,.075,1.69,brass)
	torus(parent,"CrownRim",1.09,.065,1.86,brass)
	torus(parent,"CrownSeal",.73,.045,2.01,brass)
	cylinder(parent,"NeckFerrule",.225,.15,.106,brass)
	torus(parent,"NeckTrim",.232,.035,.176,enamel)
	torus(parent,"WaistBrace",.64,.08,.065,brass)
	# Four sculpted tapered rails made in one mesh, not dozens of nodes.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections:=12
	var sides:=8
	for k in range(4):
		var theta:=TAU*float(k)/4.0+PI*.25
		var radial:=Vector3(cos(theta),0,sin(theta))
		var lateral:=Vector3(-sin(theta),0,cos(theta))
		for j in range(sections):
			for i in range(sides):
				for c in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
					var t:=float(c.y)/float(sections)
					var a:=TAU*float(c.x)/float(sides)
					var rr:=.64+.43*smoothstep(0.0,1.0,t)
					var p:=radial*rr+Vector3.UP*(.025+t*1.786)
					var n:=radial*cos(a)+lateral*sin(a)
					var width:=.046+.025*pow(sin(t*PI),2)
					st.set_normal(n)
					st.add_vertex(p+n*width)
	mesh_at(parent,"FourGoldenSupports",st.commit(),brass)
	# A ring of small enamel diamonds gives the instrument a purposeful,
	# engraved silhouette. All eight gems share one mesh and one draw.
	var gem:=BoxMesh.new()
	gem.size=Vector3(.15,.12,.15)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=gem
	mm.instance_count=12
	for i in range(12):
		var a:=TAU*float(i)/12.0
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,-a)*Basis(Vector3.BACK,PI*.25),Vector3(cos(a)*1.04,1.77,sin(a)*1.04)))
	var jewels:=MultiMeshInstance3D.new()
	jewels.name="EnamelCrownJewels"
	jewels.multimesh=mm
	jewels.material_override=glow
	jewels.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(jewels)
	var grain_mesh:=SphereMesh.new()
	grain_mesh.radius=.024
	grain_mesh.height=.048
	grain_mesh.radial_segments=6
	grain_mesh.rings=3
	grains.append(particle_batch(parent,"FloatingSandGrains",grain_mesh,COUNT))

func particle_batch(parent: Node3D,label: String,model: Mesh,count: int) -> MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=model
	mm.instance_count=count
	var m:=MultiMeshInstance3D.new()
	m.name=label
	m.multimesh=mm
	m.material_override=glow
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return mm

func setup() -> void:
	name="ChronosHourglass"
	make_materials()
	rotor=Node3D.new()
	rotor.name="JoinedClockRotor"
	add_child(rotor)
	for i in range(2):
		var half:=Node3D.new()
		half.name="UpperVessel" if i==0 else "LowerVessel"
		rotor.add_child(half)
		halves.append(half)
		build_half(half)
	connector=torus(rotor,"JoinedNeckSeal",.235,.075,0.0,glow)
	connector.hide()
	var spark:=SphereMesh.new()
	spark.radius=.045
	spark.height=.09
	spark.radial_segments=6
	spark.rings=3
	corona=particle_batch(self,"RitualGoldMotes",spark,64)
	corona.visible_instance_count=0
	advance(0.0)

func begin() -> bool:
	if running or finished: return false
	running=true
	age=0.0
	for half in halves:
		start_positions.append(half.position)
		start_rotations.append(half.rotation)
	return true

func advance(delta: float) -> void:
	clock+=delta
	if running: age=minf(DURATION,age+delta)
	if not running and not finished:
		rotor.position=Vector3(0,WORK_HEIGHT,0)
		for i in range(2):
			var sign_value: float=-1.0 if i==0 else 1.0
			halves[i].position=Vector3(sign_value*(2.65+.14*sin(clock*.68+i)),.34*sin(clock*.82+i)+(-.25 if i==0 else .62),.13*cos(clock*.63+i))
			halves[i].rotation=Vector3(.10*sin(clock*.64+i),.20*sin(clock*.39+i),(.25 if i==0 else PI-.25)+.12*sin(clock*.54+i))
	elif running:
		var t:=smoothstep(.25,JOIN_AT,age)
		for i in range(2):
			halves[i].position=start_positions[i].lerp(Vector3.ZERO,t)+Vector3(0,sin(t*PI)*.48,0)
			halves[i].rotation=start_rotations[i].lerp(Vector3(0,0,0 if i==0 else PI),t)
		joined=age>=JOIN_AT
		connector.visible=joined
		var spin:=smoothstep(JOIN_AT,10.7,age)
		rotor.rotation=Vector3(.22*sin(spin*PI),TAU*spin,TAU*3.0*spin)
		rotor.position.y=lerpf(WORK_HEIGHT,REST_HEIGHT,smoothstep(9.0,DURATION,age))
		var power:=smoothstep(.1,2.0,age)*(1.0-smoothstep(10.7,DURATION,age))
		corona.visible_instance_count=64 if power>.001 else 0
		for i in range(corona.visible_instance_count):
			var f:=float(i)/64.0
			var a:=TAU*f+age*(.5+spin*1.6)
			var r:=lerpf(3.4,1.6,t)+.38*sin(f*31.0+age)
			var p:=rotor.position+Vector3(cos(a)*r,1.3*sin(f*19.0+age*.6),sin(a)*r)
			var size:=power*(.5+.5*sin(f*51.0+age*2.7))
			corona.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*maxf(.001,size)),p))
		if age>=DURATION:
			running=false
			finished=true
			park_clock=clock
			rotor.rotation=Vector3.ZERO
			corona.visible_instance_count=0
	else:
		rotor.position.y=REST_HEIGHT+.13*sin((clock-park_clock)*.65)
		rotor.rotation.y=(clock-park_clock)*.15
	for i in range(2):
		for j in range(COUNT):
			var f:=fposmod(float(j)/float(COUNT)+clock*(.58 if i==0 else -.46),1.0)
			var a:=float(j)*2.39996+clock*.68
			var r:=minf(.19,.06+f*.15)*(.5+.5*sin(float(j)*17.0))
			var p:=Vector3(cos(a)*r,.10+f*1.30,sin(a)*r)
			var size:=.7+.48*sin(float(j)*4.1+clock*2.4)
			grains[i].set_instance_transform(j,Transform3D(Basis.from_scale(Vector3.ONE*size),p))
