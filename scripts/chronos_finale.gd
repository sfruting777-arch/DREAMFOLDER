extends Node3D
# Timed ritual after the two guardians land. All effects remain inside the
# light-world finale; the four beams are reused rather than spawned each frame.
const SOLAR_START:=10.9
const SOLAR_ARRIVE:=12.35
const RETURN_START:=13.0
const RETURN_ARRIVE:=14.4
const BOOK_RISE:=15.0
const BOOK_SEAT:=18.2
const BOOK_OPEN:=19.0
const BOOK_READY:=21.4
const DURATION:=23.2
const GOLD:=Color("#ffcf76")
const CORE:=Color("#fff5d1")
var beams: Array[Node3D]=[]
var beam_cores: Array[MeshInstance3D]=[]
var beam_halos: Array[MeshInstance3D]=[]
var book: Node3D
var covers: Array[Node3D]=[]
var closed_pages: MeshInstance3D
var portal: MeshInstance3D
var portal_mat: ShaderMaterial
var room_capture: SubViewport
var room_capture_started := false
var room_capture_ready := false
var book_target:=Vector3.ZERO
var book_emerge:=Vector3.ZERO
var portal_ready:=false
var phase:=0.0
var sun_sound: AudioStreamPlayer3D
var book_sound: AudioStreamPlayer3D
var opening_sound: AudioStreamPlayer3D
var sun_fired:=false
var book_fired:=false
var open_fired:=false

func solid(tint: Color,rough: float,metal: float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.roughness=rough
	m.metallic=metal
	return m

func box(parent: Node3D,p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=s
	n.mesh=shape
	n.material_override=m
	parent.add_child(n)
	n.position=p
	return n

func audio(label: String,stream: AudioStream,volume: float,pitch: float) -> AudioStreamPlayer3D:
	var a:=AudioStreamPlayer3D.new()
	a.name=label
	a.stream=stream
	a.volume_db=volume
	a.pitch_scale=pitch
	a.max_distance=65.0
	a.unit_size=15.0
	add_child(a)
	return a

func setup(target: Vector3,back_edge: float) -> void:
	name="ChronosEnergyAndPortal"
	book_target=target
	book_emerge=Vector3(target.x,target.y-7.6,back_edge-3.4)
	var rod:=CylinderMesh.new()
	rod.top_radius=1.0
	rod.bottom_radius=1.0
	rod.height=1.0
	rod.radial_segments=10
	rod.rings=1
	var central:=StandardMaterial3D.new()
	central.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	central.albedo_color=CORE
	central.emission_enabled=true
	central.emission=GOLD
	central.emission_energy_multiplier=2.8
	var halo:=ShaderMaterial.new()
	halo.shader=Shader.new()
	halo.shader.code="""shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
void fragment() {
	float wave=0.68+0.32*sin(UV.y*65.0-TIME*17.0);
	float rim=pow(abs(dot(normalize(NORMAL),normalize(VIEW))),0.8);
	ALBEDO=vec3(1.0,0.58,0.14);
	EMISSION=vec3(1.0,0.53,0.10)*1.65;
	ALPHA=0.16*wave*rim;
}"""
	for i in range(4):
		var root:=Node3D.new()
		root.name="SolarRay%d"%i if i<2 else "OracleRay%d"%i
		add_child(root)
		beams.append(root)
		for layer in range(2):
			var mesh:=MeshInstance3D.new()
			mesh.mesh=rod
			mesh.material_override=central if layer==0 else halo
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mesh)
			if layer==0: beam_cores.append(mesh)
			else: beam_halos.append(mesh)
		root.hide()
	sun_sound=audio("SolarDischarge",preload("res://assets/audio/sfx/gate_assembly.ogg"),-11.0,0.86)
	book_sound=audio("BookRises",preload("res://assets/audio/sfx/gravity_stone_resonance.ogg"),-12.0,0.76)
	opening_sound=audio("BookOpens",preload("res://assets/audio/sfx/archive_fold.ogg"),-9.0,0.78)
	sun_sound.position=book_target+Vector3.UP*6.0
	book_sound.position=book_target
	opening_sound.position=book_target
	make_book()

# Raised gilt decorations are attached to each existing hinge, so the
# cover ornaments follow the original opening animation.
func book_ring(parent: Node3D, center: Vector3, radius: float, thickness: float, material: Material) -> void:
	var ring:=MeshInstance3D.new()
	var shape:=TorusMesh.new()
	shape.inner_radius=radius-thickness
	shape.outer_radius=radius+thickness
	shape.rings=32
	shape.ring_segments=8
	ring.mesh=shape
	ring.material_override=material
	parent.add_child(ring)
	ring.position=center
	ring.rotation.x=PI*0.5

func book_diamond(parent: Node3D, center: Vector3, size: float, depth: float, material: Material) -> void:
	var jewel:=box(parent,center,Vector3(size,size,depth),material)
	jewel.rotation.z=PI*0.25

func make_book() -> void:
	book=Node3D.new()
	book.name="DreamfoldBook"
	add_child(book)
	book.position=book_emerge
	book.hide()
	var leather:=solid(Color("#172c46"),0.60,0.04)
	var page:=solid(Color("#e7d8b1"),0.77)
	var gold:=solid(Color("#e2b66a"),0.28,0.72)
	var dark:=solid(Color("#102239"),0.52)
	var enamel:=solid(Color("#2a819c"),0.24,0.38)
	var fine_gold:=solid(Color("#a67a35"),0.40,0.56)
	box(book,Vector3(0,2.70,-0.24),Vector3(0.36,5.25,0.48),leather)
	for yy in [0.33,1.24,2.70,4.16,5.07]:
		box(book,Vector3(0,yy,-0.26),Vector3(0.42,0.13,0.55),gold)
	for side in [-1.0,1.0]:
		var wing:=Node3D.new()
		wing.name="LeftCover" if side<0.0 else "RightCover"
		book.add_child(wing)
		covers.append(wing)
		wing.position.x=0.31*side
		box(wing,Vector3(side*1.48,2.7,-0.12),Vector3(2.95,5.18,0.26),leather)
		box(wing,Vector3(side*1.48,2.7,0.105),Vector3(2.74,4.95,0.23),page)
		box(wing,Vector3(side*1.48,2.7,-0.26),Vector3(2.64,4.86,0.055),dark)
		for yy in [0.22,5.18]:
			box(wing,Vector3(side*1.48,yy,0.25),Vector3(2.82,0.10,0.11),gold)
		for xx in [0.14,2.84]:
			box(wing,Vector3(side*xx,2.7,0.25),Vector3(0.10,4.95,0.11),gold)
		for k in range(5):
			box(wing,Vector3(side*2.86,2.7,-0.005+0.045*k),Vector3(0.032,4.78,0.012),gold)
		for yy in [0.32,5.08]:
			box(wing,Vector3(side*1.48,yy,-0.302),Vector3(2.48,0.07,0.035),gold)
		for xx in [0.27,2.69]:
			box(wing,Vector3(side*xx,2.7,-0.302),Vector3(0.07,4.72,0.035),gold)
		for k in range(3):
			box(wing,Vector3(side*1.48,0.53+k*0.16,-0.30),Vector3(2.45,0.027,0.035),gold)
		# Double engraved frame, turquoise inlays and raised corner clasps.
		for yy in [0.49,4.91]:
			box(wing,Vector3(side*1.48,yy,-0.315),Vector3(2.11,0.032,0.026),fine_gold)
		for xx in [0.42,2.54]:
			box(wing,Vector3(side*xx,2.7,-0.315),Vector3(0.032,4.42,0.026),fine_gold)
		for xx in [0.33,2.63]:
			for yy in [0.42,4.98]:
				book_diamond(wing,Vector3(side*xx,yy,-0.326),0.24,0.065,gold)
				book_diamond(wing,Vector3(side*xx,yy,-0.37),0.105,0.034,enamel)
				# Open-face corner ornaments remain outside the portal aperture.
			for yy in [0.27,5.13]:
				book_diamond(wing,Vector3(side*xx,yy,0.30),0.17,0.055,gold)
		# The Dreamfolder seal: two celestial orbits, eight stars and a blue gem.
		var seal:=Vector3(side*1.48,2.70,-0.327)
		book_ring(wing,seal,0.84,0.027,gold)
		book_ring(wing,seal+Vector3(0,0,-0.015),0.67,0.014,fine_gold)
		book_ring(wing,seal+Vector3(0,0,-0.025),0.39,0.023,gold)
		book_diamond(wing,seal+Vector3(0,0,-0.048),0.35,0.06,gold)
		book_diamond(wing,seal+Vector3(0,0,-0.087),0.22,0.045,enamel)
		for k in range(8):
			var angle:=TAU*float(k)/8.0
			var star:=seal+Vector3(cos(angle)*0.84,sin(angle)*0.84,-0.036)
			book_diamond(wing,star,0.13 if k%2==0 else 0.085,0.04,gold)
		for yy in [1.42,3.98]:
			book_diamond(wing,Vector3(side*1.48,yy,-0.34),0.15,0.04,gold)
			box(wing,Vector3(side*1.48,yy+0.15,-0.32),Vector3(0.025,0.24,0.026),fine_gold)
		wing.rotation.y=-side*PI*0.5
	# Fill the meeting page edges whilst the two covers are parallel.
	closed_pages=box(book,Vector3(0,2.7,1.48),Vector3(0.20,4.95,2.74),page)
	# Show the broad closed front cover, not the fore-edge, on arrival.
	book.rotation.y=PI*0.5
	portal=MeshInstance3D.new()
	portal.name="OpenDreamPortal"
	var quad:=QuadMesh.new()
	quad.size=Vector2(5.48,4.82)
	portal.mesh=quad
	portal.position=Vector3(0,2.70,0.32)
	portal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	portal_mat=ShaderMaterial.new()
	portal_mat.shader=Shader.new()
	portal_mat.shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float reveal=0.0;
uniform sampler2D room_view : source_color, filter_linear, repeat_disable;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
void fragment(){
	vec2 p=(UV-0.5)*2.0;
	vec2 rounded=max(abs(p)-vec2(0.88),vec2(0.0));
	float edge=length(rounded)/0.12;
	float boundary=1.0-smoothstep(0.82,1.0,edge);
	float radius=length(p*vec2(0.86,1.0));
	float aperture=1.0-smoothstep(reveal*1.48-0.14,reveal*1.48+0.04,radius);
	float border=smoothstep(0.76,0.99,max(abs(p.x),abs(p.y)));
	float wave=0.5+0.5*sin(14.0*p.y+5.0*p.x-TIME*0.75);
	vec2 shimmer=vec2(
		sin(p.y*12.0+p.x*2.0-TIME*0.85)+0.35*sin(p.y*21.0+TIME*0.52),
		cos(p.x*11.0-p.y*3.0+TIME*0.68)
	)*(0.0035+0.008*border);
	vec3 room=texture(room_view,clamp(UV+shimmer,vec2(0.0),vec2(1.0))).rgb;
	float veil=0.07*(0.5+0.5*sin(p.x*6.0+p.y*7.0+TIME*0.35))*border;
	vec3 dusk=mix(room,vec3(0.045,0.10,0.18),veil);
	float outline=exp(-pow((max(abs(p.x),abs(p.y))-0.94)*37.0,2.0));
	vec2 dust_uv=vec2(UV.x,UV.y+TIME*0.032)*vec2(31.0,25.0);
	vec2 cell=floor(dust_uv);
	vec2 point=vec2(hash(cell),hash(cell+9.0))*0.68+0.16;
	float dust=1.0-smoothstep(0.018,0.11,length(fract(dust_uv)-point));
	dust*=step(0.76,hash(cell+3.0))*border*(0.55+0.45*sin(TIME*1.3+hash(cell+1.0)*6.28));
	vec3 gold=vec3(1.0,0.58,0.18);
	ALBEDO=dusk+gold*(outline*0.19+dust*0.52);
	EMISSION=gold*(outline*(0.22+0.15*wave)+dust*0.85);
	ALPHA=boundary*aperture*reveal;
}"""
	portal_mat.set_shader_parameter("room_view",preload("res://assets/portal/dream_room.jpg"))
	portal.material_override=portal_mat
	book.add_child(portal)
	portal.hide()

# Capture the actual completed bedroom well before the book opens. Its world
# and camera are independent, and the texture stays frozen after one render.
func _prepare_room_preview() -> void:
	if not is_inside_tree(): return
	var bedroom := load("res://scenes/dream_bedroom_test.tscn") as PackedScene
	if bedroom == null: return
	room_capture = SubViewport.new()
	room_capture.name = "BedroomPortalCapture"
	room_capture.size = Vector2i(640,563)
	room_capture.own_world_3d = true
	room_capture.gui_disable_input = true
	room_capture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(room_capture)
	var room := bedroom.instantiate()
	room.set("portal_preview", true)
	room_capture.add_child(room)
	room_capture.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Headless checks validate the scene and wiring, not the actual GPU frame.
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if not is_instance_valid(room_capture): return
	room_capture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	portal_mat.set_shader_parameter("room_view",room_capture.get_texture())
	room_capture_ready = true

func beam(index: int,start: Vector3,finish: Vector3,amount: float,width: float) -> void:
	var node:=beams[index]
	node.visible=amount>0.001
	if not node.visible: return
	var end:=start.lerp(finish,clampf(amount,0.0,1.0))
	var d:=end-start
	if d.length_squared()<0.00001:
		node.hide()
		return
	var y:=d.normalized()
	var x:=Vector3.FORWARD.cross(y).normalized()
	if x.length_squared()<0.001: x=Vector3.RIGHT.cross(y).normalized()
	var z:=x.cross(y).normalized()
	node.position=(start+end)*0.5
	node.basis=Basis(x,y,z)
	beam_cores[index].scale=Vector3(width,d.length(),width)
	beam_halos[index].scale=Vector3(width*3.5,d.length(),width*3.5)

func advance(t: float,solar_world: Vector3,signs: Array[Vector3],clock_world: Vector3) -> void:
	phase=t
	# The ritual gives us many seconds before the portal becomes visible.
	if not room_capture_started:
		room_capture_started = true
		call_deferred("_prepare_room_preview")
	var solar:=to_local(solar_world)
	var clock_pos:=to_local(clock_world)
	var in_power:=smoothstep(SOLAR_START,SOLAR_ARRIVE,t)
	var out_power:=smoothstep(RETURN_START,RETURN_ARRIVE,t)
	var fade:=1.0-smoothstep(BOOK_OPEN,BOOK_READY,t)
	for i in range(2):
		var sign_pos:=to_local(signs[i])
		beam(i,solar,sign_pos,in_power if fade>0.01 else 0.0,0.12*maxf(0.04,fade))
		beam(i+2,sign_pos,clock_pos,out_power if fade>0.01 else 0.0,0.09*maxf(0.04,fade))
	if t>=SOLAR_START and not sun_fired:
		sun_fired=true
		sun_sound.play()
	if t>=BOOK_RISE and not book_fired:
		book_fired=true
		book_sound.play()
	if t>=BOOK_OPEN and not open_fired:
		open_fired=true
		opening_sound.play()
	book.visible=t>=BOOK_RISE
	var turn:=smoothstep(BOOK_OPEN,BOOK_OPEN+0.75,t)
	var opening:=smoothstep(BOOK_OPEN+0.65,BOOK_READY,t)
	var fold_angle:=lerpf(PI*0.5,0.0,opening)
	book.rotation.y=lerpf(PI*0.5,0.0,turn)
	# Compensate for the spine pivot so the shut volume rises centered.
	var center_offset:=Basis(Vector3.UP,book.rotation.y)*Vector3(0,0,1.48*sin(fold_angle))
	book.position=book_foot_at(t)-center_offset
	closed_pages.visible=opening<0.20
	closed_pages.scale.x=maxf(0.01,1.0-opening*5.0)
	for i in range(2):
		var side: float=-1.0 if i==0 else 1.0
		covers[i].position.x=side*lerpf(0.31,0.15,opening)
		covers[i].rotation.y=-side*fold_angle
	portal.visible=opening>0.10
	portal_mat.set_shader_parameter("reveal",opening)
	portal_ready=t>=BOOK_READY


func book_foot_at(t: float) -> Vector3:
	var lift:=smoothstep(BOOK_RISE,BOOK_RISE+1.55,t)
	var glide:=smoothstep(BOOK_RISE+1.55,BOOK_SEAT-0.40,t)
	var fall:=smoothstep(BOOK_SEAT-0.40,BOOK_SEAT,t)
	var above_edge:=Vector3(book_emerge.x,book_target.y+1.85,book_emerge.z)
	var foot:=book_emerge.lerp(above_edge,lift).lerp(book_target+Vector3.UP*1.85,glide)
	foot.y=lerpf(foot.y,book_target.y,fall)
	return foot

