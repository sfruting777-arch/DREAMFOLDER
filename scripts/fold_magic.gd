extends Node3D
# One batched, unlit particle mesh; no lights, physics, or particle shadows.
const COUNT := 160
const SEAL := Vector3(0.0,1.65,-36.0)
const GOLD := Color(1.0,0.64,0.22,1.0)
const PALE := Color(1.0,0.90,0.58,1.0)
const SPARK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec4 tint;
void vertex() {
	tint = COLOR;
	vec4 center = VIEW_MATRIX * MODEL_MATRIX[3];
	MODELVIEW_MATRIX = mat4(
		vec4(length(MODEL_MATRIX[0].xyz),0.0,0.0,0.0),
		vec4(0.0,length(MODEL_MATRIX[1].xyz),0.0,0.0),
		vec4(0.0,0.0,1.0,0.0),
		center);
}
void fragment() {
	float r = length(UV - vec2(0.5))*2.0;
	float core = exp(-r*r*22.0);
	float aura = exp(-r*r*5.5)*(1.0-smoothstep(0.70,1.0,r));
	ALBEDO = mix(tint.rgb,vec3(1.0,0.94,0.73),core);
	ALPHA = tint.a * (0.85*core+0.32*aura);
}
"""
var skeleton: Skeleton3D
var hands: Array[int] = []
var fingers: Array[int] = []
var deck_materials: Array[ShaderMaterial] = []
var particles: MultiMesh
var active := false
var age := 0.0
var wave_age := -1.0
var seal_origin := SEAL
var affect_deck := true

func setup(rig: Skeleton3D, mats: Array[ShaderMaterial]) -> void:
	skeleton = rig
	deck_materials = mats
	for side in ["Left","Right"]:
		hands.append(rig.find_bone("mixamorig_"+side+"Hand"))
		fingers.append(rig.find_bone("mixamorig_"+side+"HandMiddle1"))
	var shader := Shader.new()
	shader.code = SPARK_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	particles = MultiMesh.new()
	particles.transform_format = MultiMesh.TRANSFORM_3D
	particles.use_colors = true
	particles.mesh = quad
	particles.instance_count = COUNT
	particles.visible_instance_count = 0
	particles.custom_aabb = AABB(Vector3(-9,-2,-85),Vector3(18,15,71))
	var mesh := MultiMeshInstance3D.new()
	mesh.name = "GoldenSpellSparks"
	mesh.multimesh = particles
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

func begin_spell(origin := SEAL, deck_effect := true) -> void:
	seal_origin = origin
	affect_deck = deck_effect
	age = 0.0
	wave_age = -1.0
	active = true
	particles.visible_instance_count = COUNT

func reset_spell() -> void:
	active = false
	particles.visible_instance_count = 0
	for mat in deck_materials:
		mat.set_shader_parameter("spell_charge",0.0)
		mat.set_shader_parameter("spell_wave",0.0)

func palm(index: int) -> Vector3:
	var w := skeleton.get_bone_global_pose(hands[index]).origin
	var f := skeleton.get_bone_global_pose(fingers[index]).origin
	return skeleton.to_global(w.lerp(f,0.58))

func spark(i: int, p: Vector3, radius: float, alpha: float, tint: Color) -> void:
	var scale := maxf(0.001,radius)
	particles.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(scale,scale,1.0)),p))
	particles.set_instance_color(i,Color(tint,clampf(alpha,0.0,1.0)))

func update_spell(delta: float, fold_time: float, bridge_ready: bool) -> void:
	if not active:
		return
	age += delta
	if bridge_ready:
		if wave_age < 0.0:
			wave_age = 0.0
		else:
			wave_age += delta
	var charge := smoothstep(0.15,0.75,fold_time)*(1.0-smoothstep(2.65,3.25,fold_time))
	var wave := 0.0
	var wave_radius := 0.0
	if wave_age >= 0.0:
		wave = (1.0-smoothstep(0.55,1.55,wave_age))*0.90
		wave_radius = wave_age*12.0
	if affect_deck:
		for mat in deck_materials:
			mat.set_shader_parameter("spell_charge",charge)
			mat.set_shader_parameter("spell_wave",wave)
			mat.set_shader_parameter("spell_wave_radius",wave_radius)
	if wave_age >= 1.60:
		reset_spell()
		return
	var left := palm(0)
	var right := palm(1)
	for i in range(COUNT):
		var side := i%2
		var hand := left if side == 0 else right
		var seed := float(i)*2.399963
		var r := 0.5+0.5*sin(seed*12.73)
		if i < 40:
			# Break the interaction seal into fragments drawn to both palms.
			var delay := float(i%10)*0.025
			var time := clampf((age-delay)/0.78,0.0,1.0)
			var start := seal_origin+Vector3(cos(seed)*0.95,sin(seed)*0.95,0.06*sin(seed*4.0))
			var pos := start.lerp(hand,smoothstep(0.0,1.0,time))
			pos.y += sin(PI*time)*(0.45+r*0.35)
			pos.x += sin(PI*time)*sin(seed*3.0)*0.18
			var alpha := smoothstep(0.0,0.12,time)*(1.0-smoothstep(0.78,1.0,time))
			spark(i,pos,0.12+r*0.09,alpha,PALE if i%3==0 else GOLD)
		elif i < 116:
			# Bright, dense golden sparks spiral closely around the palms.
			var cycle := fposmod(age*1.8+float(i)*0.173,1.0)
			var a := seed+age*(3.5+r*2.2)
			var orbit := 0.055+0.17*cycle
			var offset := Vector3(cos(a)*orbit,sin(a)*orbit+cycle*0.13,sin(a*0.73)*orbit)
			var flicker := 0.82+0.18*sin(seed+age*15.0)
			var alpha := charge * pow(sin(PI*cycle),0.6) * flicker
			spark(i,hand+offset,0.105+r*0.085,alpha,PALE if i%4==0 else GOLD)
		elif i < 156:
			# Finer embers spread upwards and dissolve into the air.
			var cycle := fposmod(age*1.35+float(i)*0.137,1.0)
			var a := seed+age*1.6
			var radius := 0.06+0.25*cycle
			var offset := Vector3(cos(a)*radius,cycle*0.38+sin(seed)*0.045,sin(a)*radius)
			var alpha := charge * smoothstep(0.0,0.12,cycle)*(1.0-smoothstep(0.35,1.0,cycle))
			spark(i,hand+offset,0.066+r*0.09,alpha*0.85,GOLD)
		else:
			# Two soft light layers per palm anchor the spell in the hands.
			var inner := i >= 158
			var pulse := 0.89+0.11*sin(age*8.0+float(side)*0.6)
			var size := 0.27 if inner else 0.55
			var alpha := charge*pulse*(0.92 if inner else 0.62)
			spark(i,hand,size,alpha,PALE if inner else GOLD)
