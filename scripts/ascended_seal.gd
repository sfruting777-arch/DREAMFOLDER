extends Node3D
# A solar mosaic set into the arrival plaza. Occupancy is visual only.
var charge:=0.0
var mosaic: ShaderMaterial
var halo: ShaderMaterial
var rotor: Node3D
var phase:=0.0

func setup() -> void:
	name="LivingSolarSeal"
	mosaic=ShaderMaterial.new()
	mosaic.shader=Shader.new()
	mosaic.shader.code="""shader_type spatial;
render_mode cull_back;
uniform float awake=0.0;
varying vec3 local;
void vertex(){ local=VERTEX; }
float band(float x,float at,float w){return 1.0-smoothstep(w,w+0.012,abs(x-at));}
void fragment(){
	vec2 p=local.xz; float r=length(p); float a=atan(p.y,p.x);
	vec3 blue=vec3(0.035,0.13,0.17), gold=vec3(0.56,0.32,0.085), ivory=vec3(0.46,0.43,0.34);
	float rim=max(band(r,2.65,0.045),band(r,2.41,0.025));
	float border=max(band(r,2.15,0.018),band(r,1.64,0.02));
	float segments=step(0.15,abs(sin(a*12.0)))*smoothstep(2.19,2.23,r)*(1.0-smoothstep(2.35,2.38,r));
	float sector=abs(sin(a*4.0))*r;
	float diamonds=1.0-smoothstep(0.12,0.145,abs(r-1.89)+sector*0.65);
	float rays=step(0.89,cos(a*12.0))*smoothstep(0.85,0.93,r)*(1.0-smoothstep(1.35,1.52,r));
	float orbit=max(band(length(vec2(p.x,p.y*1.8)),1.32,0.018),band(length(vec2(p.y,p.x*1.8)),1.32,0.018));
	float sun=1.0-smoothstep(0.72,0.75,r);
	float lines=max(max(rim,border),max(max(segments,diamonds),max(rays,orbit)));
	vec3 stone=mix(blue,ivory,smoothstep(2.42,2.48,r));
	stone*=0.92+0.08*sin(p.x*22.0+sin(p.y*13.0));
	vec3 globe=mix(vec3(0.17,0.065,0.018),vec3(0.81,0.51,0.15),sqrt(max(0.0,1.0-r*r/0.565))*0.8+0.15);
	globe*=0.91+0.09*sin(p.x*15.0+p.y*8.0+sin(p.y*20.0));
	ALBEDO=mix(mix(stone,globe,sun),gold,lines);
	float pulse=pow(0.5+0.5*cos(r*8.0-TIME*4.0),8.0);
	float sweep=0.45+0.55*pow(0.5+0.5*cos(a*2.0-TIME*1.5),3.0);
	EMISSION=awake*(vec3(0.85,0.46,0.09)*(lines*0.65+sun*0.32)*sweep+vec3(0.12,0.72,0.79)*pulse*(1.0-smoothstep(2.2,2.6,r))*0.38);
	ROUGHNESS=0.52; METALLIC=lines*0.45;
}"""
	var disk:=CylinderMesh.new()
	disk.top_radius=2.72
	disk.bottom_radius=2.72
	disk.height=0.035
	disk.radial_segments=96
	var base:=MeshInstance3D.new()
	base.name="SolarMosaic"
	base.mesh=disk
	base.material_override=mosaic
	base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)
	rotor=Node3D.new()
	rotor.name="AwakeningHalo"
	add_child(rotor)
	halo=ShaderMaterial.new()
	halo.shader=Shader.new()
	halo.shader.code="""shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float awake=0.0;
void fragment(){ALBEDO=vec3(1.0,0.64,0.20); ALPHA=awake*0.8; }"""
	var ring:=TorusMesh.new()
	ring.inner_radius=2.29
	ring.outer_radius=2.33
	ring.rings=64
	ring.ring_segments=8
	var ring_node:=MeshInstance3D.new()
	ring_node.mesh=ring
	ring_node.material_override=halo
	ring_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(ring_node)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var gem:=BoxMesh.new()
	gem.size=Vector3(0.12,0.035,0.12)
	mm.mesh=gem
	mm.instance_count=12
	for i in range(12):
		var a:=TAU*float(i)/12.0
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,a+PI*0.25),Vector3(cos(a)*2.39,0,sin(a)*2.39)))
	var gems:=MultiMeshInstance3D.new()
	gems.multimesh=mm
	gems.material_override=halo
	gems.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(gems)
	rotor.visible=false

func set_presence(occupied: bool,delta: float) -> void:
	charge=move_toward(charge,1.0 if occupied else 0.0,delta*(1.35 if occupied else 0.85))
	mosaic.set_shader_parameter("awake",charge)
	halo.set_shader_parameter("awake",charge)
	rotor.visible=charge>0.015
	phase=fmod(phase-delta*0.45,TAU)
	rotor.rotation.y=phase
	rotor.position.y=0.04+charge*0.22
