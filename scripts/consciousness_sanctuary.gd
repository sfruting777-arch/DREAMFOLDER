extends Node3D
# Right-hand terrace: the open archive of dreams. All decorative geometry
# is local to the daylight world. Only exhibit bases and library shelves
# receive static barriers, so the two stair entrances remain open.
const GARDEN=preload("res://scripts/ascended_garden.gd")
const FLOOR:=-0.90
const CENTER:=Vector3(12.8,FLOOR,-60.0)
const FOLIO_TURN_RATE:=0.24
const FOLIO_TURN_START:=0.72
const FOLIO_PHASE_OFFSET:=0.31
const FOLIO_PAGE_CELLS:=119.0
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
var rounded_spines: Dictionary={}
var folio_gold: StandardMaterial3D
var chronicle_art: Array[MeshInstance3D]=[]
var turning_leaves: Array[Node3D]=[]
var reading_materials: Array[ShaderMaterial]=[]
var rune_materials: Array[ShaderMaterial]=[]
var halo_nodes: Array[Node3D]=[]
var glyph_motes: MultiMeshInstance3D
var mote_centers: Array[Vector3]=[]
var vault_bands: Array[MeshInstance3D]=[]
var orbital_gimbals: Array[Node3D]=[]
var energy_cores: Array[MeshInstance3D]=[]
var energy_materials: Array[ShaderMaterial]=[]
var engraving_bands: Array[MeshInstance3D]=[]
var chronicle_frames: Array[ShaderMaterial]=[]
var chronicle_presence:=0.0
var chronicle_phase:=0.0
var day_level:=0.0
var web_profile:=false
var web_reveal_queue: Array[GeometryInstance3D]=[]
var visitor_pos:=Vector3(1000,1000,1000)
var machinery_audio: Array[AudioStreamPlayer3D]=[]
var page_audio: Array[AudioStreamPlayer3D]=[]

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
	# Stable satin materials on the arch; avoid harsh moving specular glints.
	materials["arch_gold"]=mat(Color("#c59b54"),0.65,0.20)
	materials["arch_teal"]=mat(Color("#367e91"),0.72,0.06)
	materials["engine_brass"]=mat(Color("#b98c46"),0.40,0.50)
	materials["engine_dark"]=mat(Color("#364b53"),0.48,0.40)
	materials["engine_enamel"]=mat(Color("#245e73"),0.46,0.22)
	materials["engine_silver"]=mat(Color("#b9c6b9"),0.42,0.35)
	materials["engine_trace"]=mat(Color("#83dce6"),0.42,0.08,0.65)
	materials["engine_trace_gold"]=mat(Color("#eec36a"),0.42,0.08,0.55)
	material_orbital_traces()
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
	folio_gold=mat(Color("#e0ad51"),0.36,0.22,0.12)
	folio_gold.emission=Color("#ffbf54")
	materials["folio_gold"]=folio_gold
	for key: String in ["wine","green","blue","ink"]:
		var leather:=ShaderMaterial.new()
		leather.shader=Shader.new()
		leather.shader.code="""shader_type spatial;
uniform vec3 leather_color: source_color;
void fragment(){
	vec2 q=UV*vec2(136.,190.);
	float grain=fract(sin(dot(floor(q),vec2(79.1,29.7)))*43758.5453);
	float fine=sin(q.x*5.4)*sin(q.y*4.7);
	ALBEDO=leather_color*(.80+.14*grain+.06*fine);
	ROUGHNESS=.86;
	SPECULAR=.22;
}"""
		leather.set_shader_parameter("leather_color",(materials[key] as StandardMaterial3D).albedo_color)
		materials["leather_"+key]=leather
	for i in range(2):
		var art:=StandardMaterial3D.new()
		art.albedo_texture=load("res://assets/archive/bridge_memory.jpg" if i==0 else "res://assets/archive/inverted_memory.jpg")
		art.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		art.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		materials["chronicle_art_"+str(i)]=art

func page_material() -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform float reading_cursor=-10.0;
uniform float reading_page_offset=0.0;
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
	// Row-major reading order, left page first. Only actual ink lights up;
	// the parchment, blank cells and decorative frame stay untouched.
	float letter_index=reading_page_offset+cell.y*17.0+cell.x;
	float age=reading_cursor-letter_index;
	float sweep=smoothstep(-1.8,-.25,age)*(1.0-smoothstep(1.5,7.5,age));
	float reading_glow=script*sweep;
	ALBEDO=mix(ALBEDO,vec3(.96,.59,.13),reading_glow);
	EMISSION=vec3(1.0,.52,.095)*reading_glow*1.55;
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

func arc_band(center: Vector3,r: float,thickness: float,depth: float,key: String,label: String,half_span: float) -> void:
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
					# Shared springers: adjacent arches must never cross the centre plane.
					pts.append(Vector3(x,sin(angle)*rr,clampf(cos(angle)*rr,-half_span,half_span)))
		for face: Array in [[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]]:
			for tri: Array in [[0,2,1],[0,3,2]]:
				var va: Vector3=pts[face[tri[0]]]
				var vb: Vector3=pts[face[tri[1]]]
				var vc: Vector3=pts[face[tri[2]]]
				if (vb-va).cross(vc-va).length_squared()<0.0000000001: continue
				for v: Vector3 in [va,vb,vc]: st.add_vertex(v)
	st.generate_normals()
	var n:=mesh(self,label,st.commit(),key,center)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key=="ivory" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vault_bands.append(n)

func piece(parts: Dictionary,key: String,p: Vector3,size: Vector3,basis:=Basis.IDENTITY) -> void:
	if not parts.has(key): parts[key]=[]
	parts[key].append(Transform3D(basis.scaled_local(size),p))

func flush(parent: Node3D,parts: Dictionary,model: Mesh=null) -> void:
	var box: Mesh=BoxMesh.new() if model==null else model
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
	m.radial_segments=32 if web_profile else 48
	mesh(parent,label,m,key,p)

func ring(parent: Node3D,label: String,p: Vector3,r: float,w: float,key: String,rotation_value:=Vector3.ZERO) -> MeshInstance3D:
	var m:=TorusMesh.new()
	m.inner_radius=r-w*0.5
	m.outer_radius=r+w*0.5
	m.rings=36 if web_profile else 48
	m.ring_segments=6 if web_profile else 8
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
		if i>0 and i<4:
			# One solid seam shared by both arcs, rather than two overlapping
			# arcs and their coplanar turquoise/gilt faces at this junction.
			piece(p,"ivory",Vector3(16.47,FLOOR+3.70,z),Vector3(1.49,0.96,0.048))
			piece(p,"arch_gold",Vector3(15.52,FLOOR+3.69,z),Vector3(0.045,0.93,0.050))
	for i in range(4):
		var z:=front-(float(i)+0.5)*bay
		arch_count+=1
		# Vaults: warm pale voussoirs, slim turquoise inset and gilt intrados.
		arc_band(Vector3(16.47,FLOOR+3.22,z),bay*0.5,0.38,1.56,"ivory","StoneVault",bay*0.5-0.026)
		arc_band(Vector3(15.66,FLOOR+3.22,z),bay*0.5,0.25,0.07,"arch_teal","EnamelArchivolt",bay*0.5-0.026)
		for offset: float in [-0.155,0.155]:
			arc_band(Vector3(15.60,FLOOR+3.22,z),bay*0.5+offset,0.042,0.065,"arch_gold","GildedArchivolt",bay*0.5-0.026)
		for j in range(9):
			var a:=PI*(float(j)+0.5)/9.0
			piece(p,"arch_gold",Vector3(15.54,FLOOR+3.22+sin(a)*bay*0.5,z+cos(a)*bay*0.5),Vector3(0.045,0.12,0.12),Basis(Vector3.RIGHT,PI*0.25))
		if i==0 or i==3:
			open_bookcase(z,i,collider)
			float_book(Vector3(16.18,FLOOR+2.04,z),i)
		else:
			ancient_monument(z,i,collider)
			float_book(Vector3(16.35,FLOOR+1.57,z),i)
	flush(self,static_parts)
	var spine_mesh:=CylinderMesh.new()
	spine_mesh.height=1.0
	spine_mesh.top_radius=0.5
	spine_mesh.bottom_radius=0.5
	spine_mesh.radial_segments=12
	spine_mesh.rings=1
	flush(self,rounded_spines,spine_mesh)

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
			var h:=0.24+float((j*7+index*3+level)%6)*0.032
			var w:=0.092+float((j+index+level)%4)*0.024
			var depth:=0.245+float((j*3+level)%4)*0.017
			var pos:=Vector3(16.53,yy+0.045+h*0.5,z-1.17+float(j)*0.234)
			var key: String="leather_"+["wine","green","blue","ink"][(j+index+level)%4]
			var lean:=Basis(Vector3.RIGHT,0.055 if j%5==2 else 0.0)
			# Paper block, two individual hardcover boards and a rounded leather spine.
			piece(p,"paper",pos,Vector3(depth,h-0.016,w*0.77),lean)
			for side: float in [-1.0,1.0]:
				piece(p,key,pos+lean*Vector3(-0.009,0,side*w*0.45),Vector3(depth+0.033,h,0.015),lean)
			var spine_x: float=-depth*0.5-0.010
			piece(rounded_spines,key,pos+lean*Vector3(spine_x,0,0),Vector3(0.055,h,w+0.006),lean)
			for band: float in [-0.40,-0.23,0.26,0.42]:
				piece(rounded_spines,"gold",pos+lean*Vector3(spine_x,band*h,0),Vector3(0.057,0.009,w+0.009),lean)
			# Two narrow gilt title lines plus a tiny filigree stamp, not a big box label.
			for band: float in [0.075,0.005]:
				piece(p,"gold",pos+lean*Vector3(spine_x-0.029,band*h,0),Vector3(0.003,0.005,w*0.55),lean)
			piece(p,"gold",pos+lean*Vector3(spine_x-0.030,-h*0.12,0),Vector3(0.004,0.021,0.021),lean*Basis(Vector3.RIGHT,PI*0.25))
			# Thin layered folio edges visible from the top and back.
			for k in range(3):
				var zz: float=(float(k)-1.0)*w*0.19
				piece(p,"page_edge",pos+lean*Vector3(0,h*0.5-0.006,zz),Vector3(depth*0.93,0.002,0.0018),lean)
				piece(p,"page_edge",pos+lean*Vector3(depth*0.5+0.001,0,zz),Vector3(0.003,h-0.025,0.002),lean)
			shelf_book_count+=1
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

func paper_plane(parent: Node3D,p: Vector3,size: Vector2,reading_page: int=-1) -> void:
	var plane:=PlaneMesh.new()
	plane.size=size
	var paper:=mesh(parent,"IlluminatedManuscript",plane,"aged_page",p)
	# Eight page instances share one shader; each book has its own phase.
	# The turning leaf keeps the unlit parchment material.
	if reading_page>=0:
		var m:=materials["aged_page"].duplicate() as ShaderMaterial
		m.set_shader_parameter("reading_page_offset",float(reading_page)*FOLIO_PAGE_CELLS)
		paper.material_override=m
		reading_materials.append(m)

func folio_turn_phase(index: int) -> float:
	return fposmod(clock*FOLIO_TURN_RATE+float(index)*FOLIO_PHASE_OFFSET,1.0)

func reading_cursor_for_phase(turn: float) -> float:
	# Start before the first glyph and let the last glow fully fade before
	# the unchanged page-turn phase begins.
	if turn>=FOLIO_TURN_START: return -10.0
	return lerpf(-6.0,2.0*FOLIO_PAGE_CELLS+8.0,turn/FOLIO_TURN_START)

func small_book(parent: Node3D) -> Array:
	var spine: Dictionary={}
	piece(spine,"cover_dark",Vector3.ZERO,Vector3(0.075,0.10,0.64))
	for z: float in [-0.22,0.0,0.22]:
		piece(spine,"folio_gold",Vector3(0,-0.025,z),Vector3(0.084,0.10,0.025))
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
			piece(parts,"folio_gold",pos+Vector3(0,0.0,z),Vector3(0.48,0.025,0.021))
		piece(parts,"folio_gold",pos+Vector3(side*0.237,0.0,0),Vector3(0.021,0.025,0.61))
		flush(wing,parts)
		paper_plane(wing,pos+Vector3(0,0.083,0),Vector2(0.437,0.577),0 if side<0.0 else 1)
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

func material_orbital_traces() -> void:
	for i in range(2):
		var m:=ShaderMaterial.new()
		m.shader=Shader.new()
		m.shader.code="""shader_type spatial;
uniform vec3 tint: source_color;
uniform float flow=1.;
varying vec2 orbit;
void vertex(){orbit=VERTEX.xz;}
void fragment(){
	float a=atan(orbit.y,orbit.x);
	float phase=a+TIME*flow;
	float wave=pow(.5+.5*cos(phase*2.),9.);
	ALBEDO=tint*(.48+.30*wave);
	EMISSION=tint*(.18+1.65*wave);
	ROUGHNESS=.50;
	METALLIC=.20;
}"""
		m.set_shader_parameter("tint",Color("#fbc56b") if i==0 else Color("#68d9ee"))
		m.set_shader_parameter("flow",0.82 if i==0 else -0.75)
		materials["orbital_trace_"+str(i)]=m

func core_material(index: int) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
uniform vec3 deep_color: source_color;
uniform vec3 bright_color: source_color;
uniform float age=0.;
varying vec3 local_pos;
void vertex(){local_pos=VERTEX;}
void fragment(){
	vec3 p=normalize(local_pos);
	float t=age*.40;
	float swirl=sin(p.x*9.+sin(p.y*7.+t)*2.4+p.z*4.-t);
	float weave=sin(p.z*13.-p.y*6.+swirl*1.9+t*.7);
	float streams=pow(max(0.,.5+.5*swirl),5.);
	float veins=pow(max(0.,.5+.5*weave),14.);
	float cloud=.5+.5*sin(p.x*3.8+p.y*5.2+p.z*4.1+swirl*.75+t);
	float edge=pow(1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),2.4);
	vec3 base=mix(deep_color,bright_color,cloud*.46+streams*.27);
	ALBEDO=base;
	EMISSION=base*(.26+.24*cloud)+bright_color*(veins*.68+edge*.58+streams*.20);
	ROUGHNESS=.38;
	METALLIC=.22;
}"""
	m.set_shader_parameter("deep_color",Color("#184766") if index==0 else Color("#283d68"))
	m.set_shader_parameter("bright_color",Color("#91e3ef") if index==0 else Color("#eac076"))
	energy_materials.append(m)
	return m

func energy_core(machine: Node3D,index: int) -> void:
	var core:=SphereMesh.new()
	core.radius=0.185
	core.height=0.37
	core.radial_segments=28 if web_profile else 40
	core.rings=14 if web_profile else 20
	var n:=mesh(machine,"ThoughtCore",core,"engine_dark",Vector3.ZERO)
	n.material_override=core_material(index)
	energy_cores.append(n)
	# A slender surrounding armillary ring lends scale without covering the orb.
	ring(machine,"CoreEquatorialHalo",Vector3.ZERO,0.225,0.013,"engine_trace" if index==0 else "engine_trace_gold",Vector3(0.36,0,0.55))

func orbital_gimbal(machine: Node3D,index: int,r: float,tilt: Vector3) -> void:
	var gimbal:=Node3D.new()
	gimbal.name="IndependentGimbal"+str(index)
	machine.add_child(gimbal)
	gimbal.rotation=tilt
	orbital_gimbals.append(gimbal)
	var key: String="engine_enamel" if index==1 else "engine_brass"
	# Smooth rings with raised gold rails, enamel and a moving energy channel.
	ring(gimbal,"StructuralOrbit",Vector3.ZERO,r,0.065,key)
	for side: float in [-1.0,1.0]:
		ring(gimbal,"FineGildedRail",Vector3.ZERO,r+side*0.036,0.014,"engine_brass")
	ring(gimbal,"OrbitEnergyChannel",Vector3(0,0.032,0),r,0.015,"orbital_trace_"+str(index%2))
	ring(gimbal,"ReverseEnergyChannel",Vector3(0,-0.032,0),r,0.012,"orbital_trace_"+str(index%2))
	var p: Dictionary={}
	for j in range(24):
		var a:=TAU*float(j)/24.0
		var d:=Vector3(cos(a),0,sin(a))
		var b:=Basis(Vector3.UP,-a)
		for side: float in [-1.0,1.0]:
			piece(p,"engine_brass",d*r+Vector3.UP*side*0.035,Vector3(0.027,0.008,0.012 if j%3!=0 else 0.021),b)
		if j%6==0:
			piece(p,"engine_dark",d*r,Vector3(0.085,0.083,0.065),b)
			piece(p,"engine_trace" if index==1 else "engine_trace_gold",d*r+Vector3.UP*0.046,Vector3(0.029,0.012,0.028),b*Basis(Vector3.UP,PI*0.25))
	flush(gimbal,p)

func engraved_pedestal(p: Vector3,index: int) -> void:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
uniform float pattern=0.;
void fragment(){
	vec2 q=vec2(fract(UV.x*8.)-.5,UV.y-.5);
	float border=1.-smoothstep(.012,.035,abs(abs(q.y)-.40));
	float diamond=1.-smoothstep(.020,.045,abs(abs(q.x)*1.4+abs(q.y)-.30));
	float ray=1.-smoothstep(.012,.030,abs(q.x));
	ray*=smoothstep(.08,.14,abs(q.y))*(1.-smoothstep(.27,.33,abs(q.y)));
	float orbit=1.-smoothstep(.015,.037,abs(length(q*vec2(1.5,1.))-.18));
	float glyph=mix(max(diamond,ray),max(orbit,ray),pattern);
	float grain=.94+.06*sin(UV.x*180.+sin(UV.y*41.))*sin(UV.y*90.);
	vec3 stone=vec3(.31,.37,.37)*grain;
	ALBEDO=mix(stone,vec3(.64,.40,.13),max(border,glyph)*.90);
	EMISSION=vec3(.34,.17,.035)*glyph*.22;
	ROUGHNESS=.83;
	METALLIC=.12;
}"""
	m.set_shader_parameter("pattern",float(index))
	var cylinder:=CylinderMesh.new()
	cylinder.top_radius=0.79*0.64+0.008
	cylinder.bottom_radius=cylinder.top_radius
	cylinder.height=0.29
	cylinder.radial_segments=32 if web_profile else 48
	cylinder.cap_top=false
	cylinder.cap_bottom=false
	var band:=mesh(self,"AncientPedestalEngraving",cylinder,"engine_dark",p+Vector3.UP*0.49)
	band.material_override=m
	engraving_bands.append(band)

func make_archive_audio(label: String,path: String,p: Vector3,looped: bool,distance: float) -> AudioStreamPlayer3D:
	var a:=AudioStreamPlayer3D.new()
	a.name=label
	var stream:=load(path) as AudioStreamOggVorbis
	if stream: stream.loop=looped
	a.stream=stream
	a.position=p
	a.max_distance=distance
	a.unit_size=1.7
	a.volume_db=-80.0
	add_child(a)
	return a

func build_archive_audio() -> void:
	for i in range(mechanisms.size()):
		var file: String="archive_gyro.ogg" if i==0 else "archive_fold.ogg"
		machinery_audio.append(make_archive_audio("RelicResonance"+str(i),"res://assets/audio/sfx/"+file,mechanisms[i].position,true,6.0))
	for i in range(book_homes.size()):
		page_audio.append(make_archive_audio("ManuscriptRustle"+str(i),"res://assets/audio/sfx/archive_page.ogg",book_homes[i],false,5.0))

func update_presence(world_pos: Vector3,delta: float) -> void:
	if not visible or day_level<0.80: return
	visitor_pos=to_local(world_pos)
	var distance:=visitor_pos.distance_to(CENTER+Vector3.UP*0.9)
	var target:=1.0-smoothstep(1.9,4.1,distance)
	chronicle_presence=move_toward(chronicle_presence,target,delta*1.35)
	chronicle_phase=fposmod(chronicle_phase+delta*0.43,1.0)
	for i in range(chronicle_frames.size()):
		chronicle_frames[i].set_shader_parameter("presence",chronicle_presence)
		chronicle_frames[i].set_shader_parameter("phase",chronicle_phase if i==0 else 1.0-chronicle_phase)
	for i in range(machinery_audio.size()):
		var a:=machinery_audio[i]
		var d:=visitor_pos.distance_to(a.position)
		var gain: float=1.0-smoothstep(2.2,5.8,d)
		if gain>0.002 and a.stream:
			if not a.playing: a.play()
			a.volume_db=-22.0+linear_to_db(gain)
		elif a.playing: a.stop()

func chronicle_frame(parent: Node3D) -> void:
	# Continuous rectangular engraving with perimeter UVs: a single golden
	# current travels around each page, rather than independently flashing bars.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer: Array[Vector2]=[Vector2(-.485,-.604),Vector2(.485,-.604),Vector2(.485,.624),Vector2(-.485,.624)]
	var inner: Array[Vector2]=[Vector2(-.461,-.578),Vector2(.461,-.578),Vector2(.461,.598),Vector2(-.461,.598)]
	for i in range(4):
		var j: int=(i+1)%4
		var verts: Array[Vector2]=[outer[i],outer[j],inner[j],inner[i]]
		var uvs: Array[Vector2]=[Vector2(float(i)/4.,0),Vector2(float(i+1)/4.,0),Vector2(float(i+1)/4.,1),Vector2(float(i)/4.,1)]
		for k: int in [0,2,1,0,3,2]:
			st.set_uv(uvs[k])
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(verts[k].x,verts[k].y,0.158))
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform float presence=0.;
uniform float phase=0.;
void fragment(){
	float d=abs(fract(UV.x-phase+.5)-.5);
	float head=1.-smoothstep(.015,.12,d);
	float wake=1.-smoothstep(.04,.25,d);
	float glow=presence*(.15+head*1.4+wake*.30);
	ALBEDO=mix(vec3(.56,.30,.075),vec3(.98,.80,.34),.28+head*presence*.60);
	EMISSION=vec3(1.,.64,.19)*glow;
	ROUGHNESS=.47;
	METALLIC=.25;
}"""
	chronicle_frames.append(m)
	var frame:=mesh(parent,"ResponsiveChronicleFrame",st.commit(),"gold",Vector3.ZERO)
	frame.material_override=m

func invention(p: Vector3,collider: Callable,index: int) -> void:
	base_exhibit(p,collider,0.79)
	engraved_pedestal(p,index)
	# Two distinct ancient instruments with a common core technology.
	var machine:=Node3D.new()
	machine.name="MemoryGyroscope" if index==0 else "FoldEngine"
	add_child(machine)
	machine.position=p+Vector3.UP*1.60
	mechanisms.append(machine)
	energy_core(machine,index)
	if index==0:
		orbital_gimbal(machine,0,0.59,Vector3(PI*0.5,0,0))
		orbital_gimbal(machine,1,0.49,Vector3.ZERO)
		orbital_gimbal(machine,2,0.39,Vector3(0,0,PI*0.5))
	else:
		# Precision fold-engine frames: lighter gilded struts, sculpted
		# mechanical hinge collars, engraved gold rails and cyan seams.
		for i in range(3):
			var frame:=Node3D.new()
			frame.name="HingedFrame"+str(i+1)
			machine.add_child(frame)
			folding_frames.append(frame)
			var parts: Dictionary={}
			var joints: Dictionary={}
			var r:=0.54-float(i)*0.105
			var thickness:=0.046
			for side: float in [-1.0,1.0]:
				piece(parts,"engine_brass",Vector3(side*r,0,0),Vector3(thickness,2*r,thickness))
				piece(parts,"engine_silver",Vector3(0,side*r,0),Vector3(2*r,thickness,thickness))
				for face: float in [-1.0,1.0]:
					piece(parts,"engine_enamel",Vector3(side*r,0,face*0.026),Vector3(0.019,2*r-0.13,0.012))
					piece(parts,"engine_enamel",Vector3(0,side*r,face*0.026),Vector3(2*r-0.13,0.019,0.012))
					piece(parts,"engine_trace",Vector3(side*r,0,face*0.033),Vector3(0.006,2*r-0.16,0.004))
					piece(parts,"engine_trace_gold",Vector3(0,side*r,face*0.033),Vector3(2*r-0.16,0.006,0.004))
				for other: float in [-1.0,1.0]:
					var corner:=Vector3(side*r,other*r,0)
					piece(joints,"engine_dark",corner,Vector3(0.12,0.12,0.105))
					piece(joints,"engine_brass",corner,Vector3(0.095,0.095,0.12))
					for face: float in [-1.0,1.0]:
						piece(parts,"engine_trace",corner+Vector3(0,0,face*0.064),Vector3(0.041,0.041,0.012),Basis(Vector3.BACK,PI*0.25))
				for j in range(3):
					var t: float=(float(j)-1.0)*r*0.52
					piece(parts,"engine_brass",Vector3(side*r,t,0.036),Vector3(0.027,0.009,0.009))
					piece(parts,"engine_brass",Vector3(t,side*r,0.036),Vector3(0.009,0.027,0.009))
			flush(frame,parts)
			var joint:=SphereMesh.new()
			joint.radius=0.5
			joint.height=1.0
			joint.radial_segments=12
			joint.rings=6
			flush(frame,joints,joint)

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
	chronicle_frame(parent)
	for x: float in [-0.42,0.42]:
		for y: float in [-0.53,0.55]:
			piece(p,"gold",Vector3(x,y,0.153),Vector3(0.059,0.059,0.018),Basis(Vector3.BACK,PI*0.25))
		for j in range(6):
			piece(p,"teal",Vector3(x,0.40-float(j)*0.155,0.152),Vector3(0.012,0.053,0.014))
	# The two original-world illustrations use the actual guardian geometry
	# projected into Chapter I's plate and a mirrored city composition for II.
	var quad:=QuadMesh.new()
	quad.size=Vector2(0.88,1.105)
	var art:=mesh(parent,"WorldMemoryIllustration",quad,"chronicle_art_"+str(index),Vector3(0,0.01,0.154))
	chronicle_art.append(art)
	flush(parent,p)
	title(parent,"I" if index==0 else "II",Vector3(0,0.69,0.152),0.0035)
	title(parent,"BRIDGE OF MEMORIES" if index==0 else "THE INVERTED REALM",Vector3(0,-0.68,0.152),0.00165)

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

func setup(collider: Callable, use_web_profile: bool=false) -> void:
	web_profile=use_web_profile
	name="SanctuaryOfConsciousness"
	build_materials()
	library(collider)
	stone_chronicle(collider)
	invention(Vector3(12.6,FLOOR,-55.4),collider,0)
	invention(Vector3(12.6,FLOOR,-68.5),collider,1)
	setup_motes()
	build_archive_audio()
	advance(0.0)

# A root-level visibility toggle submits every book, engraving and
# instrument in the same GL frame. Stage the actual draw instances instead.
func advance_web_reveal() -> void:
	for i in range(mini(8,web_reveal_queue.size())):
		web_reveal_queue.pop_front().show()

func set_day(t: float) -> void:
	var show_day:=t>0.56
	if web_profile and show_day and not visible:
		web_reveal_queue.clear()
		for object in find_children("*","GeometryInstance3D",true,false):
			var geometry:=object as GeometryInstance3D
			if geometry.visible:
				geometry.hide()
				web_reveal_queue.append(geometry)
	day_level=t
	visible=show_day
	if not show_day and not web_reveal_queue.is_empty():
		# Restore local visibility under the hidden parent on reverse flip.
		for geometry in web_reveal_queue: geometry.show()
		web_reveal_queue.clear()
	if day_level<0.80:
		for a in machinery_audio:
			if a.playing: a.stop()
		for a in page_audio:
			if a.playing: a.stop()
		visitor_pos=Vector3(1000,1000,1000)
		chronicle_presence=0.0
		for m in chronicle_frames: m.set_shader_parameter("presence",0.0)

func advance(delta: float) -> void:
	if not visible or (web_profile and not web_reveal_queue.is_empty()): return
	clock+=delta
	for i in range(floating_books.size()):
		var node:=floating_books[i]
		var phase:=clock*0.90+float(i)*1.3
		node.position=book_homes[i]+Vector3(0.055*sin(phase*0.71),0.10*sin(phase),0.065*cos(phase*0.65))
		node.rotation=Vector3(0.46+sin(clock*0.48+i)*0.08,-PI*0.5+0.22*sin(clock*0.35+i),0.07*sin(clock*0.7+i))
		for j in range(2):
			var side: float=-1.0 if j==0 else 1.0
			folio_wings[i][j].rotation.z=side*(0.20+0.16*sin(clock*1.65+float(i)*1.2+float(j)*0.13))
		var turn:=folio_turn_phase(i)
		var cursor:=reading_cursor_for_phase(turn)
		for page in range(2):
			reading_materials[i*2+page].set_shader_parameter("reading_cursor",cursor)
		var active:=turn>FOLIO_TURN_START
		if active and not turning_leaves[i].visible and day_level>0.80 and i<page_audio.size():
			var a:=page_audio[i]
			var d:=visitor_pos.distance_to(a.position)
			var gain:=1.0-smoothstep(2.0,4.8,d)
			if gain>0.002 and a.stream:
				a.volume_db=-21.0+linear_to_db(gain)
				a.play()
		turning_leaves[i].visible=active
		turning_leaves[i].rotation.z=lerpf(0.25,PI-0.25,smoothstep(FOLIO_TURN_START,1.0,turn))
	for i in range(rune_materials.size()):
		rune_materials[i].set_shader_parameter("time_phase",clock*1.65+float(i)*0.68)
	for i in range(halo_nodes.size()):
		halo_nodes[i].rotation=Vector3(0.18*sin(clock*0.65+i),clock*0.75,0.12*cos(clock*0.55+i))
	# Smooth whole-book breathing light, bright but never a hard strobe.
	var breath:=0.5-0.5*cos(clock*TAU/5.2)
	folio_gold.emission_energy_multiplier=0.16+2.65*breath
	if is_instance_valid(glyph_motes):
		for i in range(mote_centers.size()):
			for j in range(9):
				var t:=fposmod(clock*0.24+float(j)/9.0,1.0)
				var a:=clock*0.95+float(j)*TAU/9.0
				var offset:=Vector3(cos(a)*0.29*(1.0-t*0.55),0.05+t*0.46,sin(a)*0.29*(1.0-t*0.55))
				var scale_value:=sin(t*PI)
				glyph_motes.multimesh.set_instance_transform(i*9+j,Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*scale_value),mote_centers[i]+offset))
	for i in range(mechanisms.size()):
		mechanisms[i].rotation=Vector3(0.45+clock*(0.18+float(i)*0.13),clock*(0.38-float(i)*0.72),0.25)
	for i in range(orbital_gimbals.size()):
		var tilt: float=[PI*0.5,0.0,PI*0.5][i]
		var phase:=clock*(0.13+float(i)*0.07)
		orbital_gimbals[i].rotation=Vector3(tilt+0.30*sin(phase+i),phase*(1.0 if i!=1 else -1.0),0.20*sin(phase*0.72) if i!=2 else PI*0.5+0.24*cos(phase))
	for i in range(energy_cores.size()):
		energy_cores[i].rotation.y=clock*(0.28 if i==0 else -0.23)
		energy_materials[i].set_shader_parameter("age",clock+float(i)*2.0)
	for i in range(folding_frames.size()):
		folding_frames[i].rotation=Vector3(float(i)*PI/3.0+0.65*sin(clock*0.70+i),float(i)*PI/3.0+clock*0.13,0.16*sin(clock*0.48+i))
