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
	materials["ivory"]=helper.textured_surface(Vector3(0.54,0.46,0.34))
	materials["stone"]=helper.textured_surface(Vector3(0.37,0.33,0.26))
	helper.free()
	materials["gold"]=mat(Color("#bd9250"),0.36,0.38)
	materials["teal"]=mat(Color("#397989"),0.56,0.15)
	materials["navy"]=mat(Color("#273e50"),0.86)
	materials["paper"]=mat(Color("#e8d8b1"),0.92)
	materials["ink"]=mat(Color("#826847"),0.8)
	materials["wine"]=mat(Color("#784638"),0.8)
	materials["green"]=mat(Color("#4b665a"),0.75)
	materials["blue"]=mat(Color("#355d83"),0.75)
	materials["light"]=mat(Color("#ffe2a0"),0.4,0.15,0.8)
	materials["silver"]=mat(Color("#d2d8c8"),0.6,0.2)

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
		for j in range(18):
			var a:=PI*(float(j)+0.5)/18.0
			var b:=Basis(Vector3.RIGHT,a-PI*0.5)
			var radius:=bay*0.5
			var y:=FLOOR+3.22+sin(a)*radius
			var zz:=z+cos(a)*radius
			piece(p,"ivory",Vector3(16.47,y,zz),Vector3(1.56,0.36,0.48),b)
			piece(p,"teal",Vector3(15.66,y,zz),Vector3(0.05,0.24,0.46),b)
			piece(p,"gold",Vector3(15.62,FLOOR+3.22+sin(a)*(radius-0.16),z+cos(a)*(radius-0.16)),Vector3(0.055,0.085,0.45),b)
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
			piece(p,"paper",pos+Vector3(0.144,0,0),Vector3(0.029,h*0.88,w*0.78),lean)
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
	ring(self,"MonumentSolarSeal",center+Vector3.UP*1.083,0.35,0.027,"light")
	collider.call(center+Vector3.UP*0.54,Vector3(1.36,1.08,1.40),2)

func small_book(parent: Node3D) -> Array:
	var spine: Dictionary={}
	piece(spine,"gold",Vector3.ZERO,Vector3(0.065,0.09,0.60))
	flush(parent,spine)
	var wings: Array=[]
	# Both covers/pages now have genuine hinges at the spine. They flex
	# gently as the whole folio hovers, rather than remaining one rigid slab.
	for side: float in [-1.0,1.0]:
		var wing:=Node3D.new()
		wing.name="LeftPages" if side<0.0 else "RightPages"
		parent.add_child(wing)
		wing.rotation.z=side*0.16
		var parts: Dictionary={}
		var pos:=Vector3(side*0.235,0.075,0)
		piece(parts,"teal",pos,Vector3(0.49,0.05,0.65))
		piece(parts,"paper",pos+Vector3(0,0.052,0),Vector3(0.455,0.065,0.60))
		for j in range(7):
			piece(parts,"ink",pos+Vector3(0,0.087,-0.225+float(j)*0.07),Vector3(0.31-float(j%3)*0.045,0.005,0.012))
		flush(wing,parts)
		wings.append(wing)
	return wings

func float_book(p: Vector3,index: int) -> void:
	var node:=Node3D.new()
	node.name="FloatingFolio"+str(index+1)
	add_child(node)
	node.position=p
	node.rotation=Vector3(0.32,-PI*0.5,0)
	folio_wings.append(small_book(node))
	floating_books.append(node)
	book_homes.append(p)

func base_exhibit(p: Vector3,collider: Callable,r: float=0.78) -> void:
	disk(self,"ExhibitFoot",p+Vector3.UP*0.09,r+0.09,0.18,"stone")
	disk(self,"ExhibitTrim",p+Vector3.UP*0.195,r+0.045,0.06,"gold")
	disk(self,"ExhibitColumn",p+Vector3.UP*0.48,r*0.64,0.54,"ivory")
	disk(self,"ExhibitTop",p+Vector3.UP*0.81,r,0.13,"stone")
	ring(self,"ExhibitInlay",p+Vector3.UP*0.88,r-0.045,0.04,"gold")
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
	piece(p,"ivory",Vector3(0,0,0.085),Vector3(1.07,1.53,0.09))
	piece(p,"navy",Vector3(0,0.01,0.138),Vector3(0.91,1.13,0.012))
	for x in [-0.475,0.475]: piece(p,"gold",Vector3(x,0.01,0.14),Vector3(0.025,1.20,0.018))
	for y in [-0.59,0.61]: piece(p,"gold",Vector3(0,y,0.14),Vector3(0.97,0.025,0.018))
	if index==0:
		# Chapter I: an illuminated bridge emerging from the dark abyss,
		# its staggered platforms leading toward the Gates of Time.
		for i in range(6):
			var y:=-0.43+float(i)*0.115
			var width:=0.69-float(i)*0.074
			piece(p,"stone",Vector3(0,y,0.152),Vector3(width,0.085,0.028))
			piece(p,"gold",Vector3(0,y+0.026,0.173),Vector3(width*0.88,0.012,0.012))
			piece(p,"light",Vector3(0,y,0.178),Vector3(0.044,0.044,0.012),Basis(Vector3.BACK,PI*0.25))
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
		piece(p,"light",Vector3(0,0,0.18),Vector3(0.12,0.12,0.025),Basis(Vector3.BACK,PI*0.25))
		for x: float in [-0.40,0.40]:
			line(p,"teal",Vector2(x,-0.18),Vector2(x,0.18),0.018,0.17)
	flush(parent,p)
	title(parent,"I" if index==0 else "II",Vector3(0,0.69,0.152),0.0035)
	title(parent,"BRIDGE OF DREAMS" if index==0 else "ASCENDED CITY",Vector3(0,-0.68,0.152),0.0018)

func stone_chronicle(collider: Callable) -> void:
	base_exhibit(CENTER,collider,1.10)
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

func setup(collider: Callable) -> void:
	name="SanctuaryOfConsciousness"
	build_materials()
	library(collider)
	stone_chronicle(collider)
	invention(Vector3(12.6,FLOOR,-55.4),collider,0)
	invention(Vector3(12.6,FLOOR,-68.5),collider,1)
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
		node.rotation=Vector3(0.32+sin(clock*0.48+i)*0.08,-PI*0.5+0.22*sin(clock*0.35+i),0.07*sin(clock*0.7+i))
		for j in range(2):
			var side: float=-1.0 if j==0 else 1.0
			folio_wings[i][j].rotation.z=side*(0.20+0.16*sin(clock*1.65+float(i)*1.2+float(j)*0.13))
	for i in range(drifting_volumes.size()):
		var t:=clock*0.77+float(i)*PI
		drifting_volumes[i].position=volume_homes[i]+Vector3(-0.12-0.10*sin(t),0.06*sin(t+0.7),0.0)
		drifting_volumes[i].rotation=Vector3(0.0,0.10*sin(t),0.10*sin(t*0.75))
	for i in range(mechanisms.size()):
		mechanisms[i].rotation=Vector3(0.45+clock*(0.18+float(i)*0.13),clock*(0.38-float(i)*0.72),0.25)
	for i in range(folding_frames.size()):
		folding_frames[i].rotation=Vector3(float(i)*PI/3.0+0.65*sin(clock*0.70+i),float(i)*PI/3.0+clock*0.13,0.16*sin(clock*0.48+i))
