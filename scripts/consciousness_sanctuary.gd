extends Node3D
# Right-hand terrace: the open archive of dreams. All decorative geometry
# is local to the daylight world. Only exhibit bases and library shelves
# receive static barriers, so the two stair entrances remain open.
const GARDEN=preload("res://scripts/ascended_garden.gd")
const FLOOR:=-0.90
const CENTER:=Vector3(12.8,FLOOR,-60.0)
var materials: Dictionary={}
var static_parts: Dictionary={}
var floating_books: Array[Node3D]=[]
var book_homes: Array[Vector3]=[]
var mechanisms: Array[Node3D]=[]
var folding_frames: Array[Node3D]=[]
var page_roots: Array[Node3D]=[]
var clock:=0.0
var exhibit_positions: Array[Vector3]=[]
var arch_count:=0
var shelf_book_count:=0
var shelf_count:=0
var monument_count:=0
var shelf_positions: Array[Vector3]=[]
var monument_positions: Array[Vector3]=[]
var folio_wings: Array[Array]=[]
var drifting_volumes: Array[Node3D]=[]
var volume_homes: Array[Vector3]=[]
var turning_leaves: Array[Node3D]=[]
var rune_materials: Array[ShaderMaterial]=[]
var halo_nodes: Array[Node3D]=[]
var chronicle_gems: Array[Node3D]=[]
var glyph_motes: MultiMeshInstance3D
var mote_centers: Array[Vector3]=[]

func mat(color: Color,roughness: float=0.7,metal: float=0.0,glow: float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=roughness
	m.metallic=metal
	if glow>0.0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=glow
	return m

func build_materials() -> void:
	var helper=GARDEN.new()
	materials["ivory"]=helper.textured_surface(Vector3(0.77,0.75,0.65))
	materials["stone"]=helper.textured_surface(Vector3(0.43,0.47,0.46))
	helper.free()
	materials["gold"]=mat(Color("#c79949"),0.30,0.50)
	materials["teal"]=mat(Color("#286778"),0.46,0.22)
	materials["navy"]=mat(Color("#273e50"),0.86)
	materials["paper"]=mat(Color("#cbb58c"),0.92)
	materials["ink"]=mat(Color("#826847"),0.8)
	materials["wine"]=mat(Color("#784638"),0.8)
	materials["green"]=mat(Color("#4b665a"),0.75)
	materials["blue"]=mat(Color("#355d83"),0.75)
	materials["light"]=mat(Color("#ffe2a0"),0.4,0.15,0.8)
	materials["silver"]=mat(Color("#d2d8c8"),0.6,0.2)
	materials["aged_page"]=page_material()
	materials["page_edge"]=mat(Color("#87714e"),0.92)
	materials["cover_dark"]=mat(Color("#233e43"),0.65)
	materials["rune_gold"]=mat(Color("#ffcb65"),0.4,0.1,2.3)
	materials["rune_blue"]=mat(Color("#73e7f5"),0.4,0.1,1.7)

func page_material() -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
render_mode cull_disabled;
float rnd(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
	vec2 uv=UV;
	float grain=rnd(floor(uv*vec2(330.,410.)));
	float wear=pow(abs(uv.x-.5)*2.,8.)+pow(abs(uv.y-.5)*2.,8.);
	vec3 parchment=mix(vec3(.72,.56,.32),vec3(.94,.84,.60),.82-.32*clamp(wear,0.,1.));
	parchment*=.96+.07*grain;
	float frame=1.-smoothstep(.006,.012,abs(max(abs(uv.x-.5)*1.02,abs(uv.y-.5))-.445));
	float inner=1.-smoothstep(.002,.006,abs(max(abs(uv.x-.5)*1.02,abs(uv.y-.5))-.421));
	vec2 q=(uv-vec2(.12,.25))*vec2(23.,11.);
	vec2 f=fract(q); vec2 cell=floor(q);
	float visible=step(0.,cell.x)*step(cell.x,16.)*step(0.,cell.y)*step(cell.y,6.);
	visible*=step(.14,rnd(cell+2.))*step(cell.x,16.-mod(cell.y,3.));
	float serif=step(.11,f.x)*step(f.x,.23)*step(.21,f.y)*step(f.y,.76);
	float stem=step(.18,f.x)*step(f.x,.74)*step(.23,f.y)*step(f.y,.34);
	float crossbar=step(.18,f.x)*step(f.x,.64)*step(.54,f.y)*step(f.y,.64)*step(.44,rnd(cell));
	float script=visible*max(serif,max(stem,crossbar));
	vec2 emblem=(uv-vec2(.5,.145))*vec2(1.,1.22);
	float medallion=1.-smoothstep(.005,.013,abs(length(emblem)-.067));
	float diamond=1.-smoothstep(.003,.008,abs(abs(emblem.x)+abs(emblem.y)-.050));
	ALBEDO=mix(parchment,vec3(.35,.21,.095),clamp(script*.92+frame*.65+inner*.42,0.,1.));
	ALBEDO=mix(ALBEDO,vec3(.62,.31,.08),max(medallion,diamond));
	ROUGHNESS=.9;
}"""
	return m

func current_ring(parent: Node3D,label: String,p: Vector3,r: float,w: float,reverse: bool=false) -> MeshInstance3D:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
uniform float direction=1.;
uniform float time_phase=0.;
varying vec2 loc;
void vertex(){loc=VERTEX.xz;}
void fragment(){
	float a=atan(loc.y,loc.x)+time_phase*direction;
	float d=mod(a+1.5707963,3.1415927)-1.5707963;
	float head=1.-smoothstep(.075,.27,abs(d));
	float trail=smoothstep(-.02,.15,d*direction)*(1.-smoothstep(.25,.85,d*direction));
	ALBEDO=mix(vec3(.30,.15,.04),vec3(1.,.75,.29),head+trail*.25);
	EMISSION=vec3(1.,.64,.18)*(.10+head*3.0+trail*.65);
	ROUGHNESS=.38;
	METALLIC=.30;
}"""
	m.set_shader_parameter("direction",-1.0 if reverse else 1.0)
	rune_materials.append(m)
	var n:=ring(parent,label,p,r,w,"gold")
	n.material_override=m
	return n

func arc_band(center: Vector3,r: float,thickness: float,depth: float,key: String,label: String) -> void:
	# Each voussoir is a true curved wedge; no teeth protrude into the opening.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(24):
		var a:=PI*float(i)/24.0+0.003
		var b:=PI*float(i+1)/24.0-0.003
		var pts: Array[Vector3]=[]
		for x: float in [-depth*0.5,depth*0.5]:
			for rr: float in [r-thickness*0.5,r+thickness*0.5]:
				for angle: float in [a,b]:
					pts.append(Vector3(x,sin(angle)*rr,cos(angle)*rr))
		for face: Array in [[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]]:
			for j: int in [0,2,1,0,3,2]:
				st.add_vertex(pts[face[j]])
	st.generate_normals()
	var n:=mesh(self,label,st.commit(),key,center)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key=="ivory" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func piece(parts: Dictionary,key: String,p: Vector3,size: Vector3,basis:=Basis.IDENTITY) -> void:
	if not parts.has(key): parts[key]=[]
	parts[key].append(Transform3D(basis.scaled_local(size),p))

func flush(parent: Node3D,parts: Dictionary) -> void:
	var box:=BoxMesh.new()
	for key in parts:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=box
		mm.instance_count=parts[key].size()
		for i in range(mm.instance_count): mm.set_instance_transform(i,parts[key][i])
		var obj:=MultiMeshInstance3D.new()
		obj.name=key.capitalize()+"Batch"
		obj.multimesh=mm
		obj.material_override=materials[key]
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if parent==self and key in ["ivory","stone"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(obj)

func mesh(parent: Node3D,label: String,model: Mesh,key: String,p: Vector3) -> MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.name=label
	obj.mesh=model
	obj.material_override=materials[key]
	obj.position=p
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if parent==self and key in ["ivory","stone"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func disk(parent: Node3D,label: String,p: Vector3,r: float,h: float,key: String) -> void:
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=48
	mesh(parent,label,m,key,p)

func ring(parent: Node3D,label: String,p: Vector3,r: float,w: float,key: String,rotation_value:=Vector3.ZERO) -> MeshInstance3D:
	var m:=TorusMesh.new()
	m.inner_radius=r-w*0.5
	m.outer_radius=r+w*0.5
	m.rings=48
	m.ring_segments=8
	var n:=mesh(parent,label,m,key,p)
	n.rotation=rotation_value
	return n

func title(parent: Node3D,words: String,p: Vector3,size: float) -> void:
	var label:=Label3D.new()
	label.text=words
	label.font_size=44
	label.pixel_size=size
	label.modulate=Color("#e4bc79")
	label.outline_size=0
	label.no_depth_test=false
	label.position=p
	parent.add_child(label)

func library(collider: Callable) -> void:
	var p:=static_parts
	var front:=-51.4
	var bay:=4.95
	# The architecture runs along the outer boundary; all four arched niches
	# look inward toward the walking gallery, never across a staircase.
	for i in range(5):
		var z:=front-float(i)*bay
		for row: float in [15.88,17.03]:
			piece(p,"stone",Vector3(row,FLOOR+0.16,z),Vector3(0.75,0.32,0.75))
			piece(p,"ivory",Vector3(row,FLOOR+1.69,z),Vector3(0.43,2.75,0.43))
			piece(p,"gold",Vector3(row,FLOOR+0.32,z),Vector3(0.65,0.07,0.65))
			piece(p,"teal",Vector3(row-0.226,FLOOR+1.65,z),Vector3(0.035,1.97,0.13))
			piece(p,"ivory",Vector3(row,FLOOR+3.09,z),Vector3(0.78,0.22,0.78))
			piece(p,"gold",Vector3(row,FLOOR+3.22,z),Vector3(0.70,0.065,0.70))
			collider.call(Vector3(row,FLOOR+1.50,z),Vector3(0.75,3.0,0.75),2)
	for i in range(4):
		var z:=front-(float(i)+0.5)*bay
		arch_count+=1
		# Vaults: warm pale voussoirs, slim turquoise inset and gilt intrados.
		arc_band(Vector3(16.47,FLOOR+3.22,z),bay*0.5,0.38,1.56,"ivory","StoneVault")
		arc_band(Vector3(15.66,FLOOR+3.22,z),bay*0.5,0.25,0.07,"teal","EnamelArchivolt")
		for offset: float in [-0.155,0.155]:
			arc_band(Vector3(15.60,FLOOR+3.22,z),bay*0.5+offset,0.042,0.065,"gold","GildedArchivolt")
		for j in range(9):
			var a:=PI*(float(j)+0.5)/9.0
			piece(p,"gold",Vector3(15.55,FLOOR+3.22+sin(a)*bay*0.5,z+cos(a)*bay*0.5),Vector3(0.045,0.12,0.12),Basis(Vector3.RIGHT,PI*0.25))
		if i==0 or i==3:
			open_bookcase(z,i,collider)
			float_book(Vector3(16.18,FLOOR+2.04,z),i)
		else:
			ancient_monument(z,i,collider)
			float_book(Vector3(16.35,FLOOR+1.57,z),i)
	flush(self,static_parts)

func open_bookcase(z: float,index: int,collider: Callable) -> void:
	# Two narrow bookcases at the very ends. Open backs keep the skyline
	# readable even behind the volumes. Unequal books and deliberate gaps.
	shelf_count+=1
	shelf_positions.append(Vector3(16.55,FLOOR,z))
	var p:=static_parts
	for side: float in [-1.0,1.0]:
		piece(p,"stone",Vector3(16.63,FLOOR+0.84,z+side*1.37),Vector3(0.55,1.68,0.12))
		piece(p,"gold",Vector3(16.34,FLOOR+0.84,z+side*1.37),Vector3(0.035,1.61,0.085))
		piece(p,"teal",Vector3(16.31,FLOOR+0.85,z+side*1.37),Vector3(0.037,1.30,0.045))
		for yy: float in [0.27,1.58]:
			piece(p,"gold",Vector3(16.30,FLOOR+yy,z+side*1.37),Vector3(0.04,0.10,0.10),Basis(Vector3.RIGHT,PI*0.25))
	piece(p,"stone",Vector3(16.62,FLOOR+0.10,z),Vector3(0.75,0.20,2.86))
	piece(p,"ivory",Vector3(16.62,FLOOR+1.73,z),Vector3(0.78,0.14,2.90))
	piece(p,"gold",Vector3(16.22,FLOOR+1.75,z),Vector3(0.035,0.055,2.87))
	for level in range(3):
		var yy:=FLOOR+0.24+float(level)*0.49
		piece(p,"ivory",Vector3(16.62,yy,z),Vector3(0.59,0.08,2.78))
		piece(p,"gold",Vector3(16.31,yy+0.025,z),Vector3(0.035,0.04,2.75))
		for j in range(11):
			if (j+level*2+index)%7==0 or (j==5 and level==1): continue
			var h:=0.21+float((j*7+index*3+level)%6)*0.032
			var w:=0.114+float((j+index+level)%4)*0.027
			var pos:=Vector3(16.51,yy+0.045+h*0.5,z-1.17+float(j)*0.234)
			var key: String=["wine","green","blue","ink"][(j+index+level)%4]
			var lean:=Basis(Vector3.RIGHT,0.10 if j%5==2 else 0.0)
			piece(p,key,pos,Vector3(0.31,h,w),lean)
			piece(p,"paper",pos+lean*Vector3(0.131,0,0),Vector3(0.047,h*0.88,w*0.78),lean)
			for side: float in [-1.0,1.0]:
				piece(p,key,pos+lean*Vector3(0.025,0,side*w*0.49),Vector3(0.33,h+0.015,0.018),lean)
			piece(p,"gold",pos+lean*Vector3(-0.162,0.0,0),Vector3(0.012,0.035,0.035),lean*Basis(Vector3.RIGHT,PI*0.25))
			for stripe: float in [-1.0,1.0]:
				piece(p,"gold",pos+lean*Vector3(-0.161,stripe*h*0.28,0),Vector3(0.016,0.023,w*0.84),lean)
			shelf_book_count+=1
	# One small volume gently drifts out of the empty middle shelf slot.
	var volume:=Node3D.new()
	volume.name="LivingShelfVolume"+str(index)
	add_child(volume)
	var book_parts: Dictionary={}
	piece(book_parts,"wine" if index==0 else "blue",Vector3.ZERO,Vector3(0.31,0.29,0.17))
	piece(book_parts,"paper",Vector3(0.147,0,0),Vector3(0.023,0.26,0.14))
	for h: float in [-0.09,0.09]:
		piece(book_parts,"gold",Vector3(-0.16,h,0),Vector3(0.02,0.025,0.15))
	flush(volume,book_parts)
	volume.position=Vector3(16.12,FLOOR+0.91,z)
	drifting_volumes.append(volume)
	volume_homes.append(volume.position)
	collider.call(Vector3(16.61,FLOOR+0.90,z),Vector3(0.81,1.80,2.90),2)

func ancient_monument(z: float,index: int,collider: Callable) -> void:
	# A low ancient stone lectern in each middle arch, rather than a wall.
	# The upper portion of the opening remains completely unobstructed.
	monument_count+=1
	var center:=Vector3(16.35,FLOOR,z)
	monument_positions.append(center)
	var p:=static_parts
	piece(p,"stone",center+Vector3.UP*0.10,Vector3(1.36,0.20,1.40))
	piece(p,"gold",center+Vector3.UP*0.225,Vector3(1.16,0.05,1.20))
	piece(p,"ivory",center+Vector3.UP*0.32,Vector3(1.04,0.15,1.08))
	var pillar:=CylinderMesh.new()
	pillar.radial_segments=4
	pillar.bottom_radius=0.63
	pillar.top_radius=0.47
	pillar.height=0.57
	var body:=mesh(self,"AncientStoneMonument",pillar,"ivory",center+Vector3.UP*0.665)
	body.rotation.y=PI*0.25
	piece(p,"stone",center+Vector3.UP*0.98,Vector3(0.95,0.13,1.00))
	piece(p,"gold",center+Vector3.UP*1.056,Vector3(1.01,0.035,1.05))
	# Recessed impression of an ancient tablet with a gilded glyph.
	var face:=center+Vector3(-0.399,0.65,0)
	piece(p,"gold",face,Vector3(0.035,0.43,0.39))
	piece(p,"teal",face+Vector3(-0.025,0,0),Vector3(0.028,0.37,0.33))
	var glyph:=face+Vector3(-0.049,0,0)
	if index==1:
		piece(p,"light",glyph,Vector3(0.021,0.13,0.13),Basis(Vector3.RIGHT,PI*0.25))
		for side: float in [-1.0,1.0]:
			piece(p,"gold",glyph+Vector3(0,0,side*0.10),Vector3(0.018,0.22,0.019))
	else:
		for side: float in [-1.0,1.0]:
			piece(p,"gold",glyph+Vector3(0,0,side*0.066),Vector3(0.018,0.18,0.09),Basis(Vector3.RIGHT,side*0.22))
		piece(p,"light",glyph+Vector3(-0.012,0,0),Vector3(0.016,0.19,0.018))
	# Golden light traces the top of the stone below the levitating book.
	ring(self,"MonumentOuterSeal",center+Vector3.UP*1.083,0.40,0.032,"gold")
	current_ring(self,"MonumentSolarSeal",center+Vector3.UP*1.087,0.32,0.045,index==2)
	for j in range(8):
		var a:=float(j)*TAU/8.0
		piece(p,"gold",center+Vector3(cos(a)*0.39,1.085,sin(a)*0.39),Vector3(0.045,0.016,0.045),Basis(Vector3.UP,a+PI*0.25))
	# Fine corner pilasters, cornice and an engraved lower frieze.
	for side: float in [-1.0,1.0]:
		piece(p,"gold",center+Vector3(-0.433,0.65,side*0.29),Vector3(0.025,0.46,0.035))
		piece(p,"teal",center+Vector3(-0.447,0.65,side*0.29),Vector3(0.018,0.27,0.016))
	for yy: float in [0.40,0.91]:
		piece(p,"gold",center+Vector3(-0.47,yy,0),Vector3(0.04,0.028,0.87))
	var halo:=Node3D.new()
	halo.name="LevitatingSealOrbit"
	add_child(halo)
	halo.position=center+Vector3.UP*1.24
	ring(halo,"ThinOrbit",Vector3.ZERO,0.32,0.018,"rune_blue",Vector3(0.14,0,0.12))
	halo_nodes.append(halo)
	mote_centers.append(center+Vector3.UP*1.13)
	collider.call(center+Vector3.UP*0.54,Vector3(1.36,1.08,1.40),2)

func paper_plane(parent: Node3D,p: Vector3,size: Vector2) -> void:
	var plane:=PlaneMesh.new()
	plane.size=size
	mesh(parent,"IlluminatedManuscript",plane,"aged_page",p)

func small_book(parent: Node3D) -> Array:
	var spine: Dictionary={}
	piece(spine,"cover_dark",Vector3.ZERO,Vector3(0.075,0.10,0.64))
	for z: float in [-0.22,0.0,0.22]:
		piece(spine,"gold",Vector3(0,-0.025,z),Vector3(0.084,0.10,0.025))
	flush(parent,spine)
	var wings: Array=[]
	for side: float in [-1.0,1.0]:
		var wing:=Node3D.new()
		wing.name="LeftPages" if side<0.0 else "RightPages"
		parent.add_child(wing)
		wing.rotation.z=side*0.16
		var parts: Dictionary={}
		var pos:=Vector3(side*0.235,0.052,0)
		piece(parts,"cover_dark",pos,Vector3(0.49,0.045,0.65))
		piece(parts,"teal",pos+Vector3(0,0.020,0),Vector3(0.46,0.015,0.62))
		piece(parts,"paper",pos+Vector3(0,0.052,0),Vector3(0.443,0.059,0.585))
		for j in range(4):
			piece(parts,"page_edge",pos+Vector3(side*0.222,0.029+float(j)*0.014,0),Vector3(0.003,0.0025,0.58))
		for z: float in [-0.31,0.31]:
			piece(parts,"gold",pos+Vector3(0,0.0,z),Vector3(0.48,0.021,0.018))
		piece(parts,"gold",pos+Vector3(side*0.237,0.0,0),Vector3(0.016,0.021,0.61))
		flush(wing,parts)
		paper_plane(wing,pos+Vector3(0,0.083,0),Vector2(0.437,0.577))
		wings.append(wing)
	# A separate very thin leaf occasionally lifts and turns across the spine.
	var leaf:=Node3D.new()
	leaf.name="TurningManuscriptLeaf"
	parent.add_child(leaf)
	leaf.position.y=0.14
	paper_plane(leaf,Vector3(0.213,0,0),Vector2(0.426,0.56))
	turning_leaves.append(leaf)
	return wings

func float_book(p: Vector3,index: int) -> void:
	var node:=Node3D.new()
	node.name="FloatingFolio"+str(index+1)
	add_child(node)
	node.position=p
	node.rotation=Vector3(0.46,-PI*0.5,0)
	folio_wings.append(small_book(node))
	floating_books.append(node)
	book_homes.append(p)

func base_exhibit(p: Vector3,collider: Callable,r: float=0.78) -> void:
	disk(self,"ExhibitFoot",p+Vector3.UP*0.09,r+0.09,0.18,"stone")
	disk(self,"ExhibitTrim",p+Vector3.UP*0.195,r+0.045,0.06,"gold")
	disk(self,"ExhibitColumn",p+Vector3.UP*0.48,r*0.64,0.54,"ivory")
	disk(self,"ExhibitLowerMoulding",p+Vector3.UP*0.28,r*0.75,0.09,"stone")
	disk(self,"ExhibitUpperMoulding",p+Vector3.UP*0.70,r*0.80,0.08,"stone")
	ring(self,"ColumnGildingLower",p+Vector3.UP*0.33,r*0.67,0.033,"gold")
	ring(self,"ColumnGildingUpper",p+Vector3.UP*0.65,r*0.68,0.033,"gold")
	disk(self,"ExhibitTop",p+Vector3.UP*0.81,r,0.13,"stone")
	current_ring(self,"ExhibitInlay",p+Vector3.UP*0.88,r-0.045,0.048)
	ring(self,"InnerExhibitInlay",p+Vector3.UP*0.879,r-0.15,0.020,"teal")
	exhibit_positions.append(p)
	collider.call(p+Vector3.UP*0.60,Vector3((r+0.09)*2,1.2,(r+0.09)*2),2)

func invention(p: Vector3,collider: Callable,index: int) -> void:
	base_exhibit(p,collider,0.79)
	var machine:=Node3D.new()
	machine.name="MemoryGyroscope" if index==0 else "FoldEngine"
	add_child(machine)
	machine.position=p+Vector3.UP*1.60
	mechanisms.append(machine)
	var core:=SphereMesh.new()
	core.radius=0.18
	core.height=0.36
	core.radial_segments=24
	core.rings=12
	mesh(machine,"ThoughtCore",core,"light",Vector3.ZERO)
	if index==0:
		ring(machine,"Meridian",Vector3.ZERO,0.59,0.08,"gold",Vector3(PI*0.5,0,0))
		ring(machine,"Equator",Vector3.ZERO,0.49,0.055,"teal")
		ring(machine,"InnerAxis",Vector3.ZERO,0.40,0.05,"gold",Vector3(0,0,PI*0.5))
	else:
		# The Fold Engine is a hinged, impossible-looking cube of three
		# independent square frames. Its leaves continually unfold inward.
		for i in range(3):
			var frame:=Node3D.new()
			frame.name="HingedFrame"+str(i+1)
			machine.add_child(frame)
			folding_frames.append(frame)
			var parts: Dictionary={}
			var r:=0.54-float(i)*0.105
			var thickness:=0.055
			for side: float in [-1.0,1.0]:
				piece(parts,"gold",Vector3(side*r,0,0),Vector3(thickness,2*r,thickness))
				piece(parts,"ivory",Vector3(0,side*r,0),Vector3(2*r,thickness,thickness))
				for other: float in [-1.0,1.0]:
					piece(parts,"teal",Vector3(side*r,other*r,0),Vector3(0.115,0.115,0.085))
					piece(parts,"light",Vector3(side*r,other*r,0.052),Vector3(0.04,0.04,0.028),Basis(Vector3.BACK,PI*0.25))
			flush(frame,parts)

func line(parts: Dictionary,key: String,a: Vector2,b: Vector2,width: float,z: float) -> void:
	var d:=b-a
	piece(parts,key,Vector3((a.x+b.x)*0.5,(a.y+b.y)*0.5,z),Vector3(d.length(),width,0.018),Basis(Vector3.BACK,atan2(d.y,d.x)))

func relief_city(parts: Dictionary,y: float,inverted: bool,key: String) -> void:
	var sign_y: float=-1.0 if inverted else 1.0
	for i in range(3):
		var x: float=(float(i)-1.0)*0.275
		var h:=0.14+float(i%2)*0.065
		piece(parts,key,Vector3(x,y+sign_y*0.04,0.143),Vector3(0.235,0.045,0.025))
		for j in [-1.0,1.0]:
			piece(parts,key,Vector3(x+float(j)*0.072,y+sign_y*(0.065+h*0.5),0.144),Vector3(0.036,h,0.025))
		piece(parts,key,Vector3(x,y+sign_y*(0.075+h),0.143),Vector3(0.235,0.052,0.025))
		piece(parts,"gold",Vector3(x,y+sign_y*(0.112+h),0.15),Vector3(0.055,0.055,0.025),Basis(Vector3.BACK,PI*0.25))

func world_page(parent: Node3D,index: int) -> void:
	var p: Dictionary={}
	piece(p,"gold",Vector3.ZERO,Vector3(1.13,1.59,0.14))
	piece(p,"cover_dark",Vector3(0,0,-0.045),Vector3(1.16,1.62,0.065))
	for y: float in [-0.74,0.74]:
		piece(p,"gold",Vector3(0,y,-0.085),Vector3(1.12,0.052,0.025))
	for i in range(5):
		for y: float in [-0.60,0.60]:
			piece(p,"gold",Vector3(0.53,y+float(i)*0.018,0.075),Vector3(0.025,0.004,0.060))
	piece(p,"ivory",Vector3(0,0,0.085),Vector3(1.07,1.53,0.09))
	piece(p,"navy",Vector3(0,0.01,0.138),Vector3(0.91,1.13,0.012))
	for x in [-0.475,0.475]: piece(p,"gold",Vector3(x,0.01,0.14),Vector3(0.025,1.20,0.018))
	for y in [-0.59,0.61]: piece(p,"gold",Vector3(0,y,0.14),Vector3(0.97,0.025,0.018))
	for x: float in [-0.42,0.42]:
		for y: float in [-0.53,0.55]:
			piece(p,"gold",Vector3(x,y,0.153),Vector3(0.059,0.059,0.018),Basis(Vector3.BACK,PI*0.25))
		for j in range(6):
			piece(p,"teal",Vector3(x,0.40-float(j)*0.155,0.152),Vector3(0.012,0.053,0.014))
	# Constellation points anchor the two diagrammatic worlds to a dream map.
	for j in range(15):
		var x:=sin(float(j)*12.93+index)*0.36
		var y:=cos(float(j)*7.11+index)*0.49
		if absf(x)<0.21: continue
		piece(p,"gold",Vector3(x,y,0.151),Vector3(0.013,0.013,0.008),Basis(Vector3.BACK,PI*0.25))
	if index==0:
		# Chapter I: an illuminated bridge emerging from the dark abyss,
		# its staggered platforms leading toward the Gates of Time.
		for i in range(6):
			var y:=-0.43+float(i)*0.115
			var width:=0.69-float(i)*0.074
			piece(p,"stone",Vector3(0,y,0.152),Vector3(width,0.085,0.028))
			piece(p,"gold",Vector3(0,y+0.026,0.173),Vector3(width*0.88,0.012,0.012))
			var gem:=Node3D.new()
			gem.name="MemoryRune"+str(i)
			parent.add_child(gem)
			gem.position=Vector3(0,y,0.178)
			var gp: Dictionary={}
			piece(gp,"rune_gold",Vector3.ZERO,Vector3(0.044,0.044,0.012),Basis(Vector3.BACK,PI*0.25))
			flush(gem,gp)
			chronicle_gems.append(gem)
		for side: float in [-1.0,1.0]:
			line(p,"gold",Vector2(side*0.35,-0.5),Vector2(side*0.115,0.27),0.019,0.18)
			piece(p,"ivory",Vector3(side*0.19,0.29,0.17),Vector3(0.060,0.44,0.06))
		for j in range(12):
			var a:=PI*(float(j)+0.5)/12.0
			var at:=Vector3(cos(a)*0.20,0.46+sin(a)*0.10,0.17)
			piece(p,"gold",at,Vector3(0.062,0.026,0.047),Basis(Vector3.BACK,a+PI*0.5))
		piece(p,"light",Vector3(0,0.35,0.164),Vector3(0.10,0.14,0.012))
	else:
		# Chapter II: two opposed civilizations, visibly inverted above
		# the central sun, with a golden seam joining the two worlds.
		relief_city(p,-0.44,false,"ivory")
		relief_city(p,0.47,true,"silver")
		for i in range(12):
			var a:=TAU*float(i)/12.0
			piece(p,"gold",Vector3(cos(a)*0.14,sin(a)*0.14,0.17),Vector3(0.046,0.018,0.025),Basis(Vector3.BACK,a+PI*0.5))
		var gem:=Node3D.new()
		gem.name="InvertedWorldHeart"
		parent.add_child(gem)
		gem.position=Vector3(0,0,0.18)
		var gp: Dictionary={}
		piece(gp,"rune_blue",Vector3.ZERO,Vector3(0.12,0.12,0.025),Basis(Vector3.BACK,PI*0.25))
		flush(gem,gp)
		chronicle_gems.append(gem)
		for x: float in [-0.40,0.40]:
			line(p,"teal",Vector2(x,-0.18),Vector2(x,0.18),0.018,0.17)
	flush(parent,p)
	title(parent,"I" if index==0 else "II",Vector3(0,0.69,0.152),0.0035)
	title(parent,"BRIDGE OF DREAMS" if index==0 else "ASCENDED CITY",Vector3(0,-0.68,0.152),0.0018)

func stone_chronicle(collider: Callable) -> void:
	base_exhibit(CENTER,collider,1.10)
	for i in range(2):
		var r:=2.70 if i==0 else 2.42
		var band:=current_ring(self,"ChronicleGroundCurrent"+str(i),CENTER+Vector3.UP*0.043,r,0.10 if i==0 else 0.075,i==1)
		band.scale.y=0.22
	var book:=Node3D.new()
	book.name="StoneChronicle"
	add_child(book)
	# Open upright/sloping book faces back toward the central promenade.
	book.position=CENTER+Vector3.UP*1.73
	book.rotation=Vector3(-0.12,-PI*0.5,0)
	var spine: Dictionary={}
	piece(spine,"gold",Vector3(0,0,0),Vector3(0.13,1.66,0.22))
	for y in [-0.59,0.0,0.59]: piece(spine,"teal",Vector3(0,y,0.12),Vector3(0.14,0.11,0.035))
	flush(book,spine)
	for i in range(2):
		var side: float=-1.0 if i==0 else 1.0
		var page:=Node3D.new()
		page.name="ChapterOneRelief" if i==0 else "ChapterTwoRelief"
		book.add_child(page)
		page.position=Vector3(side*0.60,0,0)
		page.rotation.y=side*-0.18
		page_roots.append(page)
		world_page(page,i)

func setup_motes() -> void:
	glyph_motes=MultiMeshInstance3D.new()
	glyph_motes.name="ArchiveRuneMotes"
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var gem:=BoxMesh.new()
	gem.size=Vector3(0.028,0.045,0.028)
	mm.mesh=gem
	mm.instance_count=mote_centers.size()*9
	glyph_motes.multimesh=mm
	glyph_motes.material_override=materials["rune_gold"]
	glyph_motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glyph_motes)

func setup(collider: Callable) -> void:
	name="SanctuaryOfConsciousness"
	build_materials()
	library(collider)
	stone_chronicle(collider)
	invention(Vector3(12.6,FLOOR,-55.4),collider,0)
	invention(Vector3(12.6,FLOOR,-68.5),collider,1)
	setup_motes()
	advance(0.0)

func set_day(t: float) -> void:
	visible=t>0.56

func advance(delta: float) -> void:
	if not visible: return
	clock+=delta
	for i in range(floating_books.size()):
		var node:=floating_books[i]
		var phase:=clock*0.90+float(i)*1.3
		node.position=book_homes[i]+Vector3(0.055*sin(phase*0.71),0.10*sin(phase),0.065*cos(phase*0.65))
		node.rotation=Vector3(0.46+sin(clock*0.48+i)*0.08,-PI*0.5+0.22*sin(clock*0.35+i),0.07*sin(clock*0.7+i))
		for j in range(2):
			var side: float=-1.0 if j==0 else 1.0
			folio_wings[i][j].rotation.z=side*(0.20+0.16*sin(clock*1.65+float(i)*1.2+float(j)*0.13))
		var turn:=fposmod(clock*0.24+float(i)*0.31,1.0)
		var active:=turn>0.72
		turning_leaves[i].visible=active
		turning_leaves[i].rotation.z=lerpf(0.25,PI-0.25,smoothstep(0.72,1.0,turn))
	for i in range(rune_materials.size()):
		rune_materials[i].set_shader_parameter("time_phase",clock*1.65+float(i)*0.68)
	for i in range(halo_nodes.size()):
		halo_nodes[i].rotation=Vector3(0.18*sin(clock*0.65+i),clock*0.75,0.12*cos(clock*0.55+i))
	for i in range(chronicle_gems.size()):
		var pulse:=pow(maxf(0.0,cos(clock*2.2-float(i)*0.75)),4.0)
		chronicle_gems[i].scale=Vector3.ONE*(0.82+pulse*0.37)
	if is_instance_valid(glyph_motes):
		for i in range(mote_centers.size()):
			for j in range(9):
				var t:=fposmod(clock*0.24+float(j)/9.0,1.0)
				var a:=clock*0.95+float(j)*TAU/9.0
				var offset:=Vector3(cos(a)*0.29*(1.0-t*0.55),0.05+t*0.46,sin(a)*0.29*(1.0-t*0.55))
				var scale_value:=sin(t*PI)
				glyph_motes.multimesh.set_instance_transform(i*9+j,Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*scale_value),mote_centers[i]+offset))
	for i in range(drifting_volumes.size()):
		var t:=clock*0.77+float(i)*PI
		drifting_volumes[i].position=volume_homes[i]+Vector3(-0.12-0.10*sin(t),0.06*sin(t+0.7),0.0)
		drifting_volumes[i].rotation=Vector3(0.0,0.10*sin(t),0.10*sin(t*0.75))
	for i in range(mechanisms.size()):
		mechanisms[i].rotation=Vector3(0.45+clock*(0.18+float(i)*0.13),clock*(0.38-float(i)*0.72),0.25)
	for i in range(folding_frames.size()):
		folding_frames[i].rotation=Vector3(float(i)*PI/3.0+0.65*sin(clock*0.70+i),float(i)*PI/3.0+clock*0.13,0.16*sin(clock*0.48+i))
