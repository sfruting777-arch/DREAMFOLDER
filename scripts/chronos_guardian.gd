extends Node3D
# Rise outside the lateral rail, glide over it, then settle on the summit.
# No physics-driven animation or per-particle nodes.
const MODEL_PATH="res://assets/statues/chronos_oracle.glb"
const STONE_SOUND=preload("res://assets/audio/sfx/gravity_stone_resonance.ogg")
const SIGIL_MASK_PATH="res://assets/statues/chronos_oracle_sigil.png"
const SIGIL_POINT:=Vector3(0.0,0.279,0.269)
const HEIGHT:=6.2
const DUST_COUNT:=36
# A dedicated visual layer means the sculptural light cannot recolor the garden.
const GUARDIAN_LIGHT_LAYER:=1<<5
const KEY_OFFSET:=Vector3(4.5,1.6,5.5)
const IMPACT_AT:=8.3
const DURATION:=10.8
var SIGIL_MASK: Texture2D
var model: Node3D
var target:=Vector3.ZERO
var emerge:=Vector3.ZERO
var dust: MultiMeshInstance3D
var dust_mat: ShaderMaterial
var sound: AudioStreamPlayer3D
var sculpture_key: OmniLight3D
var landed:=false
var elapsed:=0.0
var sigil_materials: Array[BaseMaterial3D]=[]
var sigil_charge:=0.0
var key_offset:=KEY_OFFSET

func setup(landing: Vector3,side: float=1.0,edge_x: float=10.0,packed: PackedScene=null) -> void:
	name="ChronosGuardianLeft" if side<0.0 else "ChronosGuardianRight"
	key_offset=Vector3(-side*5.5,1.6,side*4.5)
	target=landing
	emerge=Vector3(side*(edge_x+3.5),landing.y-10.0,landing.z)
	if packed==null: packed=load(MODEL_PATH)
	model=packed.instantiate() as Node3D
	SIGIL_MASK=load(SIGIL_MASK_PATH)
	model.name="PersonalGuardian"
	add_child(model)
	var model_scale:=HEIGHT/0.999512
	model.scale=Vector3.ONE*model_scale
	model.position=emerge+Vector3.UP*(HEIGHT*0.5)
	model.rotation.y=-side*PI*0.5
	# Use the untouched source geometry and original PBR textures. Retain
	# normal-map detail, the narrow forehead symbol and sunlight self-shadow.
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D: meshes.push_front(model)
	for part in meshes:
		var mesh:=part as MeshInstance3D
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mesh.layers=mesh.layers|(GUARDIAN_LIGHT_LAYER if side<0.0 else GUARDIAN_LIGHT_LAYER<<1)
		for surface in range(mesh.mesh.get_surface_count()):
			var mat:=mesh.get_active_material(surface) as BaseMaterial3D
			if mat!=null:
				# Duplicate only the lightweight material; both instances share
				# the original mesh and every full-resolution texture.
				mat=mat.duplicate() as BaseMaterial3D
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mat.emission_enabled=true
				mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
				mat.emission=Color("#ff9d24")
				mat.emission_texture=SIGIL_MASK
				mat.emission_energy_multiplier=0.0
				mesh.set_surface_override_material(surface,mat)
				sigil_materials.append(mat)
	# The first chapter has a much warmer side light. Add a restrained
	# sculptural key on this model alone, without another shadow pass.
	sculpture_key=OmniLight3D.new()
	sculpture_key.name="GuardianWarmKey"
	sculpture_key.light_color=Color("#ffce91")
	sculpture_key.light_energy=1.4
	sculpture_key.omni_range=14.0
	sculpture_key.omni_attenuation=1.0
	sculpture_key.light_cull_mask=GUARDIAN_LIGHT_LAYER if side<0.0 else GUARDIAN_LIGHT_LAYER<<1
	sculpture_key.shadow_enabled=false
	add_child(sculpture_key)
	sculpture_key.position=model.position+key_offset
	sculpture_key.hide()
	model.hide()
	sound=AudioStreamPlayer3D.new()
	sound.name="GuardianStoneImpact"
	sound.stream=STONE_SOUND
	sound.pitch_scale=0.65
	sound.volume_db=-12.0
	sound.max_distance=45.0
	sound.unit_size=12.0
	add_child(sound)
	sound.position=target
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=quad
	mm.instance_count=DUST_COUNT
	mm.visible_instance_count=0
	dust=MultiMeshInstance3D.new()
	dust.name="LandingDust"
	dust.multimesh=mm
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust_mat=ShaderMaterial.new()
	dust_mat.shader=Shader.new()
	dust_mat.shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float fade=0.0;
void vertex(){
	vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*s.x,0.0),vec4(INV_VIEW_MATRIX[1].xyz*s.y,0.0),vec4(INV_VIEW_MATRIX[2].xyz*s.z,0.0),MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float noise=sin(p.x*13.0+p.y*8.0)*sin(p.y*19.0-p.x*7.0);
	float edge=1.0-smoothstep(.18,1.0,length(p)+noise*.09);
	ALBEDO=vec3(.74,.66,.53);
	ALPHA=edge*fade*.27;
}"""
	dust.material_override=dust_mat
	add_child(dust)
	dust.position=target
	dust.custom_aabb=AABB(Vector3(-7.0,-0.1,-7.0),Vector3(14.0,4.0,14.0))

func advance(t: float) -> void:
	elapsed=clampf(t,0.0,DURATION)
	model.visible=elapsed>=0.65
	sculpture_key.visible=model.visible
	model.position=foot_at(elapsed)+Vector3.UP*(HEIGHT*0.5)
	sculpture_key.position=model.position+key_offset
	if elapsed>=IMPACT_AT and not landed:
		landed=true
		sound.play()
	var dust_age:=elapsed-IMPACT_AT
	var fade:=smoothstep(0.0,0.12,dust_age)*(1.0-smoothstep(0.35,2.0,dust_age))
	dust_mat.set_shader_parameter("fade",fade)
	dust.multimesh.visible_instance_count=DUST_COUNT if fade>0.001 else 0
	for i in range(dust.multimesh.visible_instance_count):
		var a:=TAU*float(i)/float(DUST_COUNT)+0.2*sin(float(i)*9.7)
		var r:=0.5+dust_age*(1.45+0.85*sin(float(i)*2.4))
		var h:=0.20+dust_age*(0.25+0.22*cos(float(i)*7.1))
		var size:=0.55+dust_age*(0.7+0.15*sin(float(i)*3.2))
		dust.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*size),Vector3(cos(a)*r,h,sin(a)*r)))

func foot_at(t: float) -> Vector3:
	var lift:=smoothstep(0.65,4.75,t)
	var glide:=smoothstep(4.75,7.15,t)
	var fall:=pow(clampf((t-7.15)/(IMPACT_AT-7.15),0.0,1.0),2.2)
	var raised:=Vector3(emerge.x,target.y+2.65,emerge.z)
	var foot:=emerge.lerp(raised,lift).lerp(target+Vector3.UP*2.65,glide)
	foot.y=lerpf(foot.y,target.y,fall)
	return foot

func forehead_world() -> Vector3:
	return model.to_global(SIGIL_POINT)

func set_charge(value: float,clock: float=0.0,settle: float=0.0) -> void:
	sigil_charge=clampf(value,0.0,1.0)
	# Avoid clipping the gold into white in the filmic tonemapper.
	var pulse:=0.36+0.19*sin(clock*TAU/3.2)
	var energy:=sigil_charge*lerpf(0.95,pulse,settle)
	for mat in sigil_materials:
		mat.emission_energy_multiplier=energy
