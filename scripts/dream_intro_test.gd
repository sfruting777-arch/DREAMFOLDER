extends Node3D
## Standalone opening scene. Signal is the integration point; main game is untouched.
signal intro_finished
@export var continue_to_game := false
const GAME_SCENE := "res://scenes/bridge.tscn"
var game_transition_started := false
var defer_game_preload := false
var game_preload_requested := false

const ART = preload("res://scripts/dream_intro_art.gd")
const PAGE_SOUND = preload("res://assets/audio/sfx/archive_page.ogg")
const VOICE_ASSET = preload("res://scripts/dream_intro_voice.gd")
const W := 0.94
const H := 1.32
enum Stage { CLOSED, OPENING, TITLE, TURNING, ILLUSTRATION, DIVING, DONE }
var stage: Stage = Stage.CLOSED
var clock := 0.0
var elapsed := 0.0
var cam: Camera3D
var book: Node3D
var cover_hinge: Node3D
var page_hinge: Node3D
var page_shader: ShaderMaterial
var seal: Control
var fade: ColorRect
var sound: AudioStreamPlayer
var narration: AudioStreamPlayer
var narration_started := false
var narration_complete := false
var world_art: MeshInstance3D
var textures: Dictionary = {}
var ready_for_input := false
var from_target := Vector3.ZERO
var from_size := 1.0
var current_target := Vector3(0.48, 0.15, 0)
var current_size := 1.6
var current_angle := 0.38
var from_angle := 0.38

class GoldSeal extends Control:
	var time := 0.0
	var mode := 0
	func _process(delta: float) -> void:
		time += delta
		queue_redraw()
	func _draw() -> void:
		var c := size*0.5
		var pulse := 0.5+0.5*sin(time*4.8)
		var r := minf(size.x,size.y)*0.30*(0.87+0.23*pulse)
		var gold := Color("#f9d28b")
		draw_circle(c,r+10.0,Color(0.95,0.71,0.28,0.07+0.14*pulse))
		draw_circle(c,r+4.0,Color(0.9,0.7,0.32,0.15+0.18*pulse))
		draw_circle(c,r,Color(0.045,0.075,0.11,0.87))
		draw_arc(c,r,0,TAU,56,gold,2.0,true)
		draw_arc(c,r+6.0+9.0*pulse,0,TAU,56,Color(1,0.78,0.33,0.7*(1.0-pulse)),1.6,true)
		if mode == 0:
			var d := r*0.44
			draw_polyline(PackedVector2Array([c+Vector2(0,-d),c+Vector2(d,0),c+Vector2(0,d),c+Vector2(-d,0),c+Vector2(0,-d)]),gold,2.2,true)
			draw_circle(c,2.1,gold)
		elif mode == 3:
			draw_arc(c,r*0.45,-2.5,2.8,32,gold,2.6,true)
			draw_polyline(PackedVector2Array([c+Vector2(-r*.57,-r*.25),c+Vector2(-r*.32,-r*.55),c+Vector2(-r*.10,-r*.22)]),gold,2.5,true)
		else:
			var x := r*.19*(pulse-.5)
			draw_polyline(PackedVector2Array([c+Vector2(-r*.24+x,-r*.42),c+Vector2(r*.24+x,0),c+Vector2(-r*.24+x,r*.42)]),gold,3.2,true)

func _ready() -> void:
	# All four surfaces are decoded up front so the next page never pops in late.
	textures.cover = _decode(ART.COVER)
	textures.title = _decode(ART.TITLE)
	textures.left = _decode(ART.LEFT)
	textures.illustration = _decode(ART.ILLUSTRATION)
	_make_environment()
	_make_book()
	_make_interface()
	sound = AudioStreamPlayer.new()
	sound.stream = PAGE_SOUND
	sound.volume_db = -8.0
	add_child(sound)
	narration=AudioStreamPlayer.new()
	narration.name="OpeningNarration"
	narration.stream=AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(VOICE_ASSET.VOICE))
	narration.volume_db=0.0
	narration.finished.connect(_on_narration_finished)
	add_child(narration)
	cam = Camera3D.new()
	cam.name = "IntroCamera"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = .025
	cam.far = 30
	add_child(cam)
	cam.current = true
	_reset()
	if continue_to_game and not defer_game_preload:
		start_game_preload()

func start_game_preload() -> void:
	if continue_to_game and not game_preload_requested:
		game_preload_requested=true
		ResourceLoader.load_threaded_request(GAME_SCENE, "PackedScene")

func _decode(encoded: String) -> ImageTexture:
	var image := Image.new()
	var err := image.load_jpg_from_buffer(Marshalls.base64_to_raw(encoded))
	assert(err==OK)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _mat(c: Color, roughness: float = .75, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = roughness
	m.metallic = metal
	return m

func _print(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _box(parent: Node3D,n: String,p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = s
	var o := MeshInstance3D.new()
	o.name = n
	o.mesh = mesh
	o.material_override = m
	parent.add_child(o)
	o.position = p
	return o

func _surface(parent: Node3D,n: String,p: Vector3,w: float,h: float,m: Material) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(w,h)
	var o := MeshInstance3D.new()
	o.name = n
	o.mesh = mesh
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(o)
	o.position = p
	return o

func _make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080d17")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#788da9")
	env.ambient_light_energy = .45
	var e := WorldEnvironment.new()
	e.environment = env
	add_child(e)
	_box(self,"MidnightSurface",Vector3(0,-.055,0),Vector3(30,.1,30),_mat(Color("#151d2b"),.88))
	var warm := OmniLight3D.new()
	warm.light_color=Color("#ffe1aa")
	warm.light_energy=2.1
	warm.omni_range=5.0
	warm.shadow_enabled=true
	warm.position=Vector3(-1.6,2.9,1.5)
	add_child(warm)
	var fill := OmniLight3D.new()
	fill.light_color=Color("#a5c7fa")
	fill.light_energy=1.5
	fill.omni_range=4.5
	fill.position=Vector3(1.8,2.0,-1.7)
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-53,-30,0)
	rim.light_color=Color("#eacba0")
	rim.light_energy=.55
	add_child(rim)

func _page_edges(parent: Node3D,center: Vector3,height: float,width: float) -> void:
	var paper := _mat(Color("#d9c9a5"),.95)
	var line := _mat(Color("#a99371"),.95)
	_box(parent,"PaperBlock",center,Vector3(width,height,H-.047),paper)
	for i in range(7):
		var y := center.y-height*.5+(i+.6)*height/7.0
		_box(parent,"PageEdge",Vector3(center.x,y,(H-.047)*.5+.0006),Vector3(width,.0015,.0012),line)
		_box(parent,"PageEdgeSide",Vector3(center.x+width*.5+.0006,y,0),Vector3(.0012,.0015,H-.047),line)

func _make_book() -> void:
	book=Node3D.new()
	book.name="DreamfolderBook"
	add_child(book)
	var blue:=_mat(Color("#182b40"),.64)
	var brass:=_mat(Color("#b58b4c"),.42,.55)
	var burgundy:=_mat(Color("#793a32"),.85)
	_box(book,"BackHardcover",Vector3(W*.5,.022,0),Vector3(W+.03,.042,H+.03),blue)
	_page_edges(book,Vector3(W*.5,.087,0),.088,W-.034)
	_box(book,"GoldSpine",Vector3(-.012,.095,0),Vector3(.036,.168,H+.025),brass)
	# Burgundy ribbon with a small folded-down end, visible while the book is closed.
	var ribbon:=_box(book,"RibbonBookmark",Vector3(.70,.119,H*.5+.065),Vector3(.052,.009,.176),burgundy)
	ribbon.rotation.x=-.13
	_surface(book,"IllustratedChapter",Vector3(W*.5,.135,0),W-.035,H-.051,_print(textures.illustration))

	cover_hinge=Node3D.new()
	cover_hinge.name="CoverHinge"
	book.add_child(cover_hinge)
	cover_hinge.position=Vector3(0,.140,0)
	_box(cover_hinge,"FrontHardcover",Vector3(W*.5,.047,0),Vector3(W+.03,.034,H+.03),blue)
	_page_edges(cover_hinge,Vector3(W*.5,.012,0),.025,W-.034)
	_surface(cover_hinge,"NavyGoldCover",Vector3(W*.5,.065,0),W+.005,H+.005,_print(textures.cover))
	var inside:=Node3D.new()
	inside.name="InsideCover"
	cover_hinge.add_child(inside)
	inside.rotation.z=PI
	_surface(inside,"InsideEndpaper",Vector3(-W*.5,.004,0),W-.035,H-.051,_print(textures.left))
	
	page_hinge=Node3D.new()
	page_hinge.name="FirstTurningPage"
	book.add_child(page_hinge)
	page_hinge.position=Vector3(0,.155,0)
	var mesh:=ArrayMesh.new()
	var verts:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var width:=W-.036
	var height:=H-.052
	for j in range(25):
		var u:=float(j)/24.0
		for k in range(2):
			verts.append(Vector3(.018+u*width,0,(float(k)-.5)*height))
			uvs.append(Vector2(u,float(k)))
			normals.append(Vector3.UP)
		if j<24:
			var i:=j*2
			indices.append_array(PackedInt32Array([i,i+2,i+3,i,i+3,i+1]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D front_page : source_color, filter_linear_mipmap;
uniform sampler2D back_page : source_color, filter_linear_mipmap;
uniform float curl = 0.0;
void vertex(){
	VERTEX.y += sin(UV.x * 3.14159265) * curl;
	VERTEX.x -= sin(UV.x * 3.14159265) * curl * 0.12;
}
void fragment(){
	vec3 c=FRONT_FACING?texture(front_page,UV).rgb:texture(back_page,vec2(1.0-UV.x,UV.y)).rgb;
	ALBEDO=c*(1.0-0.10*curl*sin(UV.x*3.14159265));
}
"""
	page_shader=ShaderMaterial.new()
	page_shader.shader=shader
	page_shader.set_shader_parameter("front_page",textures.title)
	page_shader.set_shader_parameter("back_page",textures.left)
	var leaf:=MeshInstance3D.new()
	leaf.name="CurvedPaper"
	leaf.mesh=mesh
	leaf.material_override=page_shader
	page_hinge.add_child(leaf)

func _make_interface() -> void:
	var ui:=CanvasLayer.new()
	add_child(ui)
	seal=GoldSeal.new()
	seal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(seal)
	fade=ColorRect.new()
	fade.color=Color.BLACK
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	seal.z_index=2
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fade)

func _reset() -> void:
	narration.stop()
	narration_started=false
	narration_complete=false
	stage=Stage.CLOSED
	clock=0
	ready_for_input=false
	cover_hinge.rotation.z=0
	page_hinge.rotation.z=0
	page_shader.set_shader_parameter("curl",0.0)
	fade.color.a=1.0
	current_target=Vector3(W*.5,.12,0)
	current_size=_page_size()
	current_angle=.38
	_view(current_target,current_size,current_angle)
	seal.hide()

func _aspect() -> float:
	var s:=get_viewport().get_visible_rect().size
	return s.x/maxf(s.y,1.0)

func _page_size() -> float:
	return maxf(1.68,1.15/_aspect())

func _spread_size() -> float:
	return maxf(1.78,2.17/_aspect())

func _reading_target() -> Vector3:
	return Vector3(W*.5,.15,0) if _aspect()<1.1 else Vector3(0,.14,0)

func _reading_size() -> float:
	return _page_size() if _aspect()<1.1 else _spread_size()

func _view(target: Vector3,sz: float,angle: float) -> void:
	current_target=target
	current_size=sz
	current_angle=angle
	cam.size=sz
	cam.position=target+Vector3(0,sin(PI*.5-angle)*3.0,sin(angle)*3.0)
	cam.look_at(target,Vector3(0,0,-1))

func _ease(t: float) -> float:
	t=clampf(t,0,1)
	return t*t*(3.0-2.0*t)

func _start(next: Stage) -> void:
	stage=next
	clock=0
	from_target=current_target
	from_size=current_size
	from_angle=current_angle
	ready_for_input=false
	seal.hide()
	if next==Stage.OPENING or next==Stage.TURNING:
		sound.play()

func _on_narration_finished() -> void:
	narration_complete=true

func _process(delta: float) -> void:
	elapsed+=delta
	clock+=delta
	match stage:
		Stage.CLOSED:
			if defer_game_preload and clock>=1.0:
				start_game_preload()
			fade.color.a=1.0-_ease(clock/0.9)
			_view(Vector3(W*.5,.14,0),_page_size(),.38-.10*_ease(clock/1.2))
			ready_for_input=clock>.85
			if ready_for_input:
				_place_seal(Vector3(W*.5,.24,.38),0)
		Stage.OPENING:
			if defer_game_preload and clock>=0.2:
				start_game_preload()
			if clock>=1.25 and not narration_started:
				narration_started=true
				narration.play()
			var p:=_ease(clock/1.3)
			cover_hinge.rotation.z=PI*p
			var q:=_ease(clock/1.25)
			_view(from_target.lerp(Vector3(0,.145,0),q),lerpf(from_size,_spread_size(),q),lerpf(from_angle,.025,q))
			if clock>=1.35:
				var r:=_ease((clock-1.35)/.65)
				_view(Vector3(0,.145,0).lerp(_reading_target(),r),lerpf(_spread_size(),_reading_size(),r),.025)
			if clock>=2.0:
				stage=Stage.TITLE
				clock=0
				ready_for_input=narration_complete
		Stage.TITLE:
			_view(_reading_target(),_reading_size(),.025)
			ready_for_input=narration_complete
			if ready_for_input:
				_place_seal(Vector3(W-.11,.18,0.055),1)
		Stage.TURNING:
			var p:=_ease(clock/1.15)
			page_hinge.rotation.z=PI*p
			page_shader.set_shader_parameter("curl",.18*sin(PI*p))
			if clock>=1.15:
				page_hinge.rotation.z=PI
				page_shader.set_shader_parameter("curl",0.0)
				stage=Stage.ILLUSTRATION
				clock=0
				ready_for_input=true
		Stage.ILLUSTRATION:
			_view(_reading_target(),_reading_size(),.025)
			_place_seal(Vector3(W*.5,.17,.34),2)
		Stage.DIVING:
			var p:=_ease(clock/1.8)
			_view(from_target.lerp(Vector3(W*.5,.14,.09),p),lerpf(from_size,.27,p),lerpf(from_angle,0.0,p))
			fade.color.a=_ease((clock-1.25)/.55)
			if clock>=1.85:
				stage=Stage.DONE
				ready_for_input=not continue_to_game
				if not continue_to_game:
					seal.show()
					seal.mode=3
				intro_finished.emit()
		Stage.DONE:
			if continue_to_game:
				_enter_game()
				return
			seal.mode=3
			seal.size=Vector2(86,86)
			seal.position=get_viewport().get_visible_rect().size*.5-seal.size*.5
			seal.show()

func _enter_game() -> void:
	if game_transition_started: return
	start_game_preload()
	var status := ResourceLoader.load_threaded_get_status(GAME_SCENE)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	game_transition_started=true
	get_tree().set_meta("dreamfolder_intro_arrival",true)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GAME_SCENE))
	else:
		get_tree().change_scene_to_file(GAME_SCENE)

func _place_seal(world_pos: Vector3,mode: int) -> void:
	var point:=cam.unproject_position(world_pos)
	var size_px:=clampf(get_viewport().get_visible_rect().size.y*.125,84,126)
	seal.size=Vector2.ONE*size_px
	seal.position=point-seal.size*.5
	seal.mode=mode
	seal.show()

func _input(event: InputEvent) -> void:
	if not ready_for_input: return
	var pressed:=false
	var point:=Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		pressed=true
		point=event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		pressed=true
		point=event.position
	elif event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_SPACE or event.keycode==KEY_ENTER):
		pressed=true
		point=seal.get_global_rect().get_center()
	if not pressed: return
	var hit:=seal.get_global_rect().grow(12).has_point(point)
	# Opening the closed book by tapping its cover is also allowed.
	if stage==Stage.CLOSED:
		var a:=cam.unproject_position(Vector3(.02,.21,-H*.5))
		var b:=cam.unproject_position(Vector3(W,.21,H*.5))
		var rect:=Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(b.x-a.x),absf(b.y-a.y)))
		hit=hit or rect.has_point(point)
	if not hit: return
	match stage:
		Stage.CLOSED: _start(Stage.OPENING)
		Stage.TITLE: _start(Stage.TURNING)
		Stage.ILLUSTRATION: _start(Stage.DIVING)
		Stage.DONE: _reset()
	get_viewport().set_input_as_handled()
