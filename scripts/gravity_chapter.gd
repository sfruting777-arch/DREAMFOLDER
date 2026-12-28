extends Node3D
# Chapter II: two physically distinct, opposed civilizations. The visual worlds
# rotate together around the central void; traversable colliders are exchanged
# only after the cinematic, so no rotating static body can trap the Dreamer.
const CITY_SHADER = preload("res://shaders/ancient_city.gdshader")
const CLOUD_SHADER = preload("res://shaders/cumulus.gdshader")
const CLOUD_TEXTURES = preload("res://scripts/cloud_sprites.gd")
const SOLAR_SEAL = preload("res://scripts/ascended_seal.gd")
const ISLAND_GROVES = preload("res://scripts/ascended_groves.gd")
const SANCTUARY = preload("res://scripts/consciousness_sanctuary.gd")
const GARDEN = preload("res://scripts/ascended_garden.gd")
const HOURGLASS = preload("res://scripts/chronos_hourglass.gd")
const CHRONOS_GUARDIAN = preload("res://scripts/chronos_guardian.gd")
const CHRONOS_FINALE = preload("res://scripts/chronos_finale.gd")
const DUST_SHADER = preload("res://shaders/abyss_dust.gdshader")
const DARK := Color("#45464a")
const DARK_EDGE := Color("#57585a")
const DARK_BLACK := Color("#292a30")
const GOLD := Color("#b18b53")
const IVORY := Color("#d5c4a2")
const PALE := Color("#eddec4")
const BRONZE := Color("#90734d")
const GREEN := Color("#4d704a")
const GAP_Z: Array[float] = [-12.5,-29.0]
const GAP_LENGTH: Array[float] = [5.0,6.0]
const FLIP_TIME := 8.0
# Temporary A/B switch, only on the web profile; native artwork is unchanged.
const WEB_WATER_TEST_OFF := true
const BLOCK_TIME := 3.6
const RING_TIME := 0.92
const AWAKEN_TIME := 9.0
const PUZZLE_Z := -43.0
const PUZZLE_CENTER := Vector3(0,4.9,PUZZLE_Z)
const PUZZLE_SCALE := 1.24
const ENGINE_CENTER := Vector3(0,8.6,-60.0)
const ENGINE_REST := Vector3(1.5,9.5,-76.0)
# Above the inverted ruins, just beyond the sunlit promenade.
const SOLAR_REST := Vector3(-1.5,44.0,-88.0)
const SOLAR_TARGET := Vector3(0,0,-67.0)
const DARK_LIGHT_ROTATION := Vector3(-39,-32,0)
const PUZZLE_TARGETS: Array[int]=[1,3,2]
# From the player's side: left quarter, right quarter, left half.
# Keep the three existing sockets and align on exactly three actions.
const PUZZLE_TURNS: Array[int]=[1,-1,2]
const PUZZLE_NAMES: Array[String]=["Outer","Middle","Inner"]
const WORLD_HEIGHT := 32.0
# The columns' inward face sits at x = +/-6.2. Keep the decorated
# arch faces visibly in front of it, not coplanar with that masonry.
const SIDE_ARCH_X := 6.08
const SIDE_ARCH_BODY := Vector3(0.70,0.61,0.52)
const SIDE_ARCH_INSET := Vector3(0.17,0.46,0.42)
const SIDE_ARCH_GOLD := Vector3(0.045,0.10,0.35)
const PLAZA_Z := -51.0
const TERRACE_OPENINGS: Array[float]=[-53.0,-66.0]
const TERRACE_HALF_GATE:=1.65
const TERRACE_INNER:=8.0
const TERRACE_OUTER:=17.6
const TERRACE_FRONT:=-49.4
const TERRACE_BACK:=-73.6
const TERRACE_Y:=-0.90
const FINALE_START_Z:=-86.0
const FINALE_LANDING_Z:=-100.4
const FINALE_BACK_Z:=-120.4
const FINALE_CENTER_Z:=-110.4
const FINALE_HEIGHT:=4.08
const FINALE_STAIRS:=24
const FINALE_STAIR_WIDTH:=7.2
const FINALE_WIDTH:=20.0
# Mirrored oracle sites near the marked lateral rails. The central path
# remains clear all the way to the book on the far edge.
const GUARDIAN_LEFT:=Vector3(-6.9,FINALE_HEIGHT,FINALE_CENTER_Z)
const GUARDIAN_RIGHT:=Vector3(6.9,FINALE_HEIGHT,FINALE_CENTER_Z)
const BOOK_LANDING:=Vector3(0.0,FINALE_HEIGHT,FINALE_BACK_Z+2.0)
const RITUAL_END:=HOURGLASS.DURATION+CHRONOS_FINALE.DURATION
const ORBIT_CINEMATIC_EXCLUSION_LAYER:=1<<10
const SHOW_FREE_ORBITS:=false # Temporary FPS A/B test; restore true to re-enable.
const ALLEY_RING_Z:=-79.0
const ALLEY_RING_Y:=16.0
var world_pivot: Node3D
var lower: Node3D
var upper: Node3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var stone_mat: ShaderMaterial
var cyan_mat: StandardMaterial3D
var ruin_mat: ShaderMaterial
var fragment_mat: ShaderMaterial
var fragment_batches: Array[MultiMeshInstance3D]=[]
var fragment_mesh: ArrayMesh
var floor_mat: ShaderMaterial
var floor_mesh: ArrayMesh
var distant_relic_mat: ShaderMaterial
var upper_preview_mat: ShaderMaterial
var ascended_stone_mat: ShaderMaterial
var light_terraces: Node3D
var sky_garden: Node3D
var consciousness_sanctuary: Node3D
var light_seal: Node3D
var night_seal: Node3D
var day_detail_roots: Array[Node3D]=[]
var temple_crystals: Array[MeshInstance3D]=[]
var temple_crystal_mesh: ArrayMesh
var temple_crystal_material: ShaderMaterial
var garden_lantern_sites: Array[Vector3]=[]
var legacy_near_water: Array[Node3D]=[]
var legacy_island_trees: Array[Node3D]=[]
var island_tree_sites: Array[Dictionary]=[]
var island_groves: Node3D
var cascade_material: ShaderMaterial
var cloud_sea: Node3D
var distant_day_city: Node3D
var night_rail_caps: Node3D
var moving_temples: Array[Node3D]=[]
var moving_temple_offsets: Array[float]=[]
var terrace_colliders: Array[CollisionShape3D]=[]
var terrace_visual_records: Array=[]
var upper_distant_batches: Array[MultiMeshInstance3D]=[]
var upper_distant_mode:=false
var lower_skyline_mat: ShaderMaterial
var lower_skyline_batches: Array=[]
var lower_skyline_mode:=false
var summit_budget:=false
var summit_distant_batches: Array[MultiMeshInstance3D]=[]
var shared_rock: ArrayMesh
var rock_variants: Array[ArrayMesh]=[]
var garden_batches: Array[MultiMeshInstance3D]=[]
var ember_mat: StandardMaterial3D
var foliage_mat: StandardMaterial3D
var batches: Dictionary = {}
var blocks: Array[Node3D] = []
var block_colliders: Array[CollisionShape3D] = []
var gap_barriers: Array[CollisionShape3D] = []
var lower_colliders: Array[CollisionShape3D] = []
var upper_colliders: Array[CollisionShape3D] = []
var block_starts: Array[Vector3] = []
var block_angles: Array[Vector3] = []
var floating: Array[Node3D] = []
var floating_origins: Array[Vector3] = []
var floating_rotations: Array[Vector3] = []
var living_rings: Array[Node3D] = []
var finale_root: Node3D
var hourglass: HOURGLASS
var chronos_guardians: Array[CHRONOS_GUARDIAN]=[]
var web_finale_model: PackedScene
var web_finale_prep_delay:=0.0
var guardian_colliders: Array[CollisionShape3D]=[]
var chronos_finale: CHRONOS_FINALE
var finale_old_columns: Node3D
var finale_colliders: Array[CollisionShape3D]=[]
var altar: Node3D
var puzzle: Node3D
var puzzle_rings: Array[Node3D]=[]
var puzzle_markers: Array[StandardMaterial3D]=[]
var puzzle_steps: Array[int]=[0,0,0]
var puzzle_index:=0
var ring_start:=0.0
var engine_root: Node3D
var engine_parts: Array[Node3D]=[]
var engine_starts: Array[Vector3]=[]
var engine_ends: Array[Vector3]=[]
var engine_angles: Array[Vector3]=[]
var engine_gimbals: Array[Node3D]=[]
var engine_light: OmniLight3D
var engine_core: MeshInstance3D
var engine_core_mat: ShaderMaterial
var engine_halo_mat: ShaderMaterial
var engine_halo: MeshInstance3D
var night_amount:=1.0
var charge_front:=4.0
var wake_serial:=0
var dark_lamps: Array[OmniLight3D]=[]
var lamp_base_energy: Array[float]=[]
var lamp_base_color: Array[Color]=[]
var engine_awake:=false
var engine_elapsed:=0.0
var wake_age:=-1.0
var wake_origin:=0.0
var wake_direction:=-1.0
var wake_energy:=0.0
var core_wave_sent:=false
var abyss_mist: Node3D
var abyss_mist_mat: ShaderMaterial
var abyss_dressing: Node3D
var cosmos_dome: MeshInstance3D
var cosmos_mat: ShaderMaterial
var chapter_clouds: Array[MeshInstance3D]=[]
var entrance_floaters: Array[Node3D]=[]
# Whole loose props are captured only while building, before batching.
var collecting_loose:=false
var loose_entries: Array=[]
var loose_groups: Array=[]
var loose_clearance_bounds: Array[AABB]=[]
var elapsed := 0.0
var web_profile := false
var load_complete := false
signal loading_completed
var cosmetic_delta := 0.0
var web_garden_step := 0
var web_prep_delay := 0.0
var web_light_tick := -1
var web_wide_shot := false
var web_flip_pivot: Node3D
var web_flip_lower: Node3D
var web_flip_upper: Node3D
var web_flip_mat: ShaderMaterial
var web_flip_records: Dictionary={}
var web_flip_day_batches: Array[MultiMeshInstance3D]=[]
var web_flip_night_batches: Array[MultiMeshInstance3D]=[]
var web_flip_piece_count:=0
var web_real_piece_count:=0
var web_awakening_proxy:=false
var web_flip_active:=false
var web_flip_restored:=false
var web_destination_materials_ready:=false
var web_upper_swap_cursor:=0
var web_day_reveal_queue: Array[Node3D]=[]
var web_day_reveal_frame:=-1
var web_perf_phase:="turn"
var web_landing_colliders: Array[CollisionShape3D]=[]
var web_landing_frame:=-1
var web_landing_prepared:=false
var web_flip_sky_tick:=-1
var web_cinematic_prepared:=false
var web_warm_queue: Array[Dictionary]=[]
var web_warm_seen: Dictionary={}
var web_warm_running:=false
var web_warm_delay:=0.0
var web_warm_count:=0
var web_detail_index:=0
var stage := 0
var active := -1
var age := 0.0
var flipped := false
var flip_start := Vector3.ZERO

func _ready() -> void:
	name = "GravityChapter"
	stone_mat=ShaderMaterial.new()
	stone_mat.shader=CITY_SHADER
	cyan_mat=StandardMaterial3D.new()
	cyan_mat.albedo_color=Color("#247e9b")
	cyan_mat.emission_enabled=true
	cyan_mat.emission=Color("#36d8ff")
	cyan_mat.emission_energy_multiplier=1.2
	ruin_mat=ShaderMaterial.new()
	ruin_mat.shader=Shader.new()
	# Prebaked seamless mineral noise, mipmapped once, instead of dozens of
	# sin/hash operations per pixel on every visible stone and shadowed face.
	var mineral:=FastNoiseLite.new()
	mineral.seed=3891
	mineral.frequency=0.029
	mineral.fractal_octaves=3
	var mineral_image:=mineral.get_seamless_image(256,256)
	mineral_image.generate_mipmaps()
	var mineral_map:=ImageTexture.create_from_image(mineral_image)
	ruin_mat.shader.code="""shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D mineral_map: filter_linear_mipmap, repeat_enable;
uniform float wake_z=0.0;
uniform float wake_amount=0.0;
uniform float charge_limit=0.0;
uniform float night_amount=0.0;
uniform float sanctuary_glow=0.0;
uniform float sanctuary_z=0.0;
varying vec3 world_pos;
varying float world_z;
varying vec3 local_normal;
varying vec3 metric;
varying vec4 stone_tint;
varying float finish;
void vertex() {
	metric=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_normal=NORMAL; stone_tint=COLOR; finish=INSTANCE_CUSTOM.r;
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_z=world_pos.z;
}
void fragment() {
	vec3 n=abs(local_normal);
	vec2 p=n.y>0.65?metric.xz:vec2(n.x>n.z?metric.z:metric.x,metric.y);
	float broad=texture(mineral_map,p*0.12+vec2(0.17,0.31)).r;
	float grain=texture(mineral_map,p*0.73+vec2(0.31,0.57)).r;
	vec3 col=stone_tint.rgb*(0.68+0.37*broad+0.19*grain);
	float ao=1.0;
	if(finish<0.75) {
		float vein=abs(fract(p.x*0.21+p.y*0.34+(broad-0.5)*0.58+grain*0.055)-0.5);
		float crack=(1.0-smoothstep(0.006,0.013+fwidth(vein),vein))*smoothstep(0.49,0.73,grain);
		if(finish<0.25) {
			vec2 rows=p/vec2(2.1,1.35)+(broad-0.5)*0.08;
			rows.x+=mod(floor(rows.y),2.0)*0.5;
			vec2 e=min(fract(rows),1.0-fract(rows));
			vec2 aa=max(fwidth(rows),vec2(0.001));
			float seam=1.0-min(smoothstep(0.006,0.023+aa.x,e.x),smoothstep(0.006,0.023+aa.y,e.y));
			ao*=1.0-seam*0.32*(1.0-smoothstep(0.12,0.32,max(aa.x,aa.y)));
		}
		ao*=1.0-crack*0.53;
		col*=ao;
	}
	// Weathered slate: avoid amplifying noisy normals into shiny white
	// patches. Keep the actual fracture normals and a restrained grain.
	if(finish>0.40 && finish<0.50) {
		float layers=abs(fract(p.y*0.82+p.x*0.17+(broad-0.5)*0.25)-0.5);
		float strata=1.0-smoothstep(0.022,0.10+fwidth(layers),layers);
		col=stone_tint.rgb*(0.78+0.19*broad+0.09*grain-0.085*strata)*ao;
	}
	ALBEDO=col; AO=ao; ROUGHNESS=finish>0.75?0.76:(finish>0.40 && finish<0.50 ? 0.97 : mix(0.84,0.97,grain));
	METALLIC=finish>0.75?0.16:0.0;
	EMISSION=col*(finish>0.40 && finish<0.50 ? 0.027 : 0.018);
	if(finish>0.75) {
		float lane=(1.0-smoothstep(7.0,9.0,abs(world_pos.x)))*(1.0-smoothstep(12.0,18.0,world_pos.y));
		float charged=smoothstep(charge_limit-1.4,charge_limit+1.4,world_z);
		float wave=(1.0-smoothstep(0.3,3.1,abs(world_z-wake_z)))*wake_amount;
		float seal=(1.0-smoothstep(1.5,5.0,abs(world_z-sanctuary_z)))*sanctuary_glow;
		EMISSION+=vec3(0.98,0.48,0.12)*lane*night_amount*(0.025+charged*0.22+wave*0.92+seal*0.75);
	}
}"""
	ruin_mat.set_shader_parameter("mineral_map",mineral_map)
	# Detached masonry is shaded by its own normals, not the moving
	# camera-dependent shadow atlas (the broad faces showed crawling triangles).
	fragment_mat=ShaderMaterial.new()
	fragment_mat.shader=Shader.new()
	fragment_mat.shader.code=ruin_mat.shader.code.replace("cull_back, diffuse_burley;", "cull_back, diffuse_burley, shadows_disabled;").replace("ao*=1.0-crack*0.53;", "ao*=1.0-crack*0.22*(1.0-smoothstep(0.03,0.12,fwidth(vein)));").replace("ALBEDO=col; AO=ao;", "ALBEDO=col*0.90; AO=ao; SPECULAR=0.18;")
	fragment_mat.set_shader_parameter("mineral_map",mineral_map)
	var mesh_builder=preload("res://scripts/ancient_city.gd").new()
	fragment_mesh=mesh_builder.beveled_box()
	mesh_builder.free()
	# A separate tile material, with a baked fine stone relief and engraved
	# border marks. Two filtered texture reads, just like the wall material.
	var detail:=FastNoiseLite.new()
	detail.seed=21783
	detail.frequency=0.085
	detail.fractal_octaves=3
	var bump:=detail.get_seamless_image(256,256)
	bump.bump_map_to_normal_map(0.65)
	bump.generate_mipmaps()
	var normal_map:=ImageTexture.create_from_image(bump)
	floor_mat=ShaderMaterial.new()
	floor_mat.shader=Shader.new()
	floor_mat.shader.code="""shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D mineral_map: filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_normal: hint_normal, filter_linear_mipmap, repeat_enable;
uniform float wake_z=0.0;
uniform float wake_amount=0.0;
uniform float charge_limit=0.0;
uniform float night_amount=0.0;
uniform float sanctuary_glow=0.0;
uniform float sanctuary_z=0.0;
varying vec3 world_pos;
varying float world_z;
varying vec3 local_normal;
varying vec3 local_pos;
varying vec3 metric;
varying vec4 tint;
varying float pattern;
void vertex() {
	local_pos=VERTEX;
	local_normal=NORMAL;
	metric=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	tint=COLOR;
	pattern=INSTANCE_CUSTOM.r;
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_z=world_pos.z;
}
void fragment() {
	vec2 p=metric.xz;
	float mineral=texture(mineral_map,p*0.29+tint.rg*2.3).r;
	float grain=0.78+0.38*mineral;
	vec3 col=tint.rgb*grain;
	float carved=0.0;
	if(local_normal.y>0.85) {
		// Soft, baked mineral grain; not a glossy or mirror-like surface.
		NORMAL_MAP=texture(stone_normal,p*0.94+tint.rg*3.0).rgb;
		NORMAL_MAP_DEPTH=0.22;
		vec2 q=abs(local_pos.xz);
		float border=max(q.x,q.y);
		float aa=max(fwidth(border),0.001);
		float inset=1.0-smoothstep(0.006,0.009+aa,abs(border-0.443));
		inset*=smoothstep(0.12,0.8,mineral+0.25);
		col*=1.0-inset*0.30;
		if(pattern>0.5) {
			// Recessed diamond frieze in the side slabs, not emissive strips.
			float d=abs(abs(local_pos.x)*1.15+abs(local_pos.z)*0.83-0.22);
			float inner=abs(abs(local_pos.x)*1.15+abs(local_pos.z)*0.83-0.135);
			float a=max(fwidth(d),0.002);
			carved=max(1.0-smoothstep(0.008,0.013+a,d),0.72*(1.0-smoothstep(0.006,0.012+a,inner)));
		} else if(pattern>0.4) {
			float d=abs(abs(local_pos.x)+abs(local_pos.z)*0.64-0.155);
			carved=0.68*(1.0-smoothstep(0.008,0.014+fwidth(d),d));
		}
		col=mix(col,vec3(0.20,0.135,0.075)*(0.65+mineral*0.38),carved*0.72);
	}
	ALBEDO=col;
	ROUGHNESS=mix(0.80,0.93,mineral);
	METALLIC=carved*0.14;
	AO=1.0-carved*0.20;
	EMISSION=col*0.014;
	if(carved>0.0) {
		float charged=smoothstep(charge_limit-1.4,charge_limit+1.4,world_z);
		float wave=(1.0-smoothstep(0.25,3.0,abs(world_z-wake_z)))*wake_amount;
		float seal=(1.0-smoothstep(1.5,5.0,abs(world_z-sanctuary_z)))*sanctuary_glow;
		EMISSION+=vec3(0.94,0.45,0.11)*night_amount*carved*(charged*0.19+wave*0.8+seal*0.65);
	}
}"""
	floor_mat.set_shader_parameter("mineral_map",mineral_map)
	floor_mat.set_shader_parameter("stone_normal",normal_map)
	floor_mesh=bevelled_flagstone_mesh()
	# Lightweight inactive city: one filtered sample, stable masonry seams,
	# no dynamic lighting or shadow work when viewed from the other world.
	upper_preview_mat=ShaderMaterial.new()
	upper_preview_mat.shader=Shader.new()
	upper_preview_mat.shader.code="""shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D mineral_map: filter_linear_mipmap, repeat_enable;
varying vec3 metric;
varying vec3 local_normal;
varying vec3 world_normal;
varying vec4 tint;
varying float finish;
void vertex() {
	metric=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_normal=NORMAL;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=COLOR;
	finish=INSTANCE_CUSTOM.r;
}
void fragment() {
	vec3 n=abs(local_normal);
	vec2 p=n.y>0.65?metric.xz:vec2(n.x>n.z?metric.z:metric.x,metric.y);
	float grain=texture(mineral_map,p*0.21).r;
	float shade=0.19+0.10*abs(world_normal.y)+0.11*max(0.0,dot(world_normal,vec3(-0.45,0.7,0.55)));
	float seam=1.0;
	if(finish<0.25) {
		vec2 q=p/vec2(2.15,1.38);
		q.x+=mod(floor(q.y),2.0)*0.5;
		vec2 e=min(fract(q),1.0-fract(q));
		vec2 aa=max(fwidth(q),vec2(0.002));
		seam=mix(0.8,1.0,min(smoothstep(0.006,0.035+aa.x,e.x),smoothstep(0.006,0.035+aa.y,e.y)));
	}
	ALBEDO=tint.rgb*vec3(0.69,0.79,0.92)*shade*(0.88+grain*0.20)*seam;
}"""
	upper_preview_mat.set_shader_parameter("mineral_map",mineral_map)
	# One filtered mineral sample and coarse seams for distant day masonry.
	# Keep the actual geometry and colors, with sunlight but no shadow sampling.
	lower_skyline_mat=ShaderMaterial.new()
	lower_skyline_mat.shader=Shader.new()
	lower_skyline_mat.shader.code=upper_preview_mat.shader.code.replace("unshaded, cull_back, shadows_disabled","cull_back, shadows_disabled").replace("tint.rgb*vec3(0.69,0.79,0.92)*shade*(0.88+grain*0.20)*seam","tint.rgb*(0.82+grain*0.20)*seam; ROUGHNESS=0.91; SPECULAR=0.12")
	lower_skyline_mat.set_shader_parameter("mineral_map",mineral_map)
	# A separate daylight material: filtered mineral grain, matte ivory
	# rather than harsh derivative-based relief and reflective-looking walls.
	ascended_stone_mat=ShaderMaterial.new()
	ascended_stone_mat.shader=Shader.new()
	ascended_stone_mat.shader.code="""shader_type spatial;
render_mode cull_back;
uniform sampler2D mineral_map: filter_linear_mipmap, repeat_enable;
varying vec3 metric;
varying vec3 local_normal;
varying vec3 local_pos;
varying vec4 tint;
varying float finish;
varying vec3 dimensions;
void vertex(){
	dimensions=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	metric=VERTEX*dimensions;
	local_normal=NORMAL;
	local_pos=VERTEX;
	tint=COLOR;
	finish=INSTANCE_CUSTOM.r;
}
void fragment(){
	vec3 n=abs(normalize(local_normal));
	vec2 p=n.y>0.65?metric.xz:vec2(n.x>n.z?metric.z:metric.x,metric.y);
	float broad=texture(mineral_map,p*0.24+0.37).r;
	float grain=texture(mineral_map,p*2.2).r;
	float vein=texture(mineral_map,p*0.39+vec2(0.5,0.21)).r;
	vec3 col=mix(tint.rgb,vec3(0.61,0.63,0.60),0.34)*0.74;
	col*=0.88+broad*0.19+grain*0.09;
	// Subtle mineral veins instead of dark contour-map lines.
	col=mix(col,col*0.78,(1.0-smoothstep(0.007,0.034,abs(vein-0.49)))*0.22);
	float ao=1.0;
	ROUGHNESS=0.88;
	METALLIC=0.0;
	SPECULAR=0.16;
	if(finish<0.25){
		vec2 rows=p/vec2(2.45,1.32);
		rows.x+=mod(floor(rows.y),2.0)*0.5;
		vec2 ed=min(fract(rows),1.0-fract(rows));
		vec2 aa=max(fwidth(rows),vec2(0.001));
		float joint=min(smoothstep(0.008-aa.x,0.032+aa.x,ed.x),smoothstep(0.008-aa.y,0.027+aa.y,ed.y));
		col*=mix(0.73,1.0,joint);
		ao=mix(0.77,1.0,joint);
	}
	if(finish>=0.41 && finish<0.65 && n.y>0.65){
		// Recessed double-line perimeter, with occasional quiet diamond inlay.
		col*=0.59;
		vec2 q=abs(local_pos.xz);
		float edge=max(q.x,q.y);
		float aa=clamp(fwidth(edge),0.003,0.045);
		float line=1.0-smoothstep(0.009,0.009+aa,abs(edge-0.405));
		if(finish>0.50){
			float d=abs(q.x+q.y-0.22);
			line=max(line,1.0-smoothstep(0.009,0.009+aa,d));
		}
		col=mix(col,vec3(0.32,0.24,0.12),line*0.58);
	}
	// Tall intact pillars carry sun-script diamonds, only in daylight.
	if(finish<0.25 && n.y<0.25 && dimensions.y>4.0 && max(dimensions.x,dimensions.z)<1.8){
		vec2 q=vec2(n.x>n.z?local_pos.z:local_pos.x,local_pos.y);
		float a=abs(q.x)*1.4+abs(q.y-0.24)*5.0;
		float b=abs(q.x)*1.4+abs(q.y+0.24)*5.0;
		float glyph=max(1.0-smoothstep(0.018,0.047,abs(a-0.28)),1.0-smoothstep(0.018,0.047,abs(b-0.28)));
		float spine=(1.0-smoothstep(0.015,0.028,abs(q.x)))*step(abs(q.y),0.15);
		col=mix(col,vec3(0.42,0.30,0.14),max(glyph,spine)*0.87);
	}
	if(finish>=0.65 && finish<0.75){
		// Polished ivory marble, sculpted as a single stone instead of
		// the old coplanar cap. Each nosing has two recessed gold fillets
		// drawn in the surface itself, so neither can z-fight.
		vec2 m=p*vec2(0.82,0.49);
		float marble=texture(mineral_map,m*0.53+vec2(0.13,0.41)).r;
		float fine=texture(mineral_map,m*1.72+vec2(0.73,0.09)).r;
		float trace=abs(fract(m.x*0.17+m.y*0.30+(marble-0.5)*0.73+fine*0.06)-0.5);
		float vein_line=1.0-smoothstep(0.008,0.026+fwidth(trace),trace);
		// Match the already approved promenade exposure. The old
		// direct 0.76 ivory override clipped completely in mobile sunlight.
		col*=0.64*(0.94+marble*0.12+fine*0.045);
		float mineral_vein=1.0-smoothstep(0.006,0.028+fwidth(marble),abs(marble-0.48));
		col*=1.0-max(vein_line*0.26,mineral_vein*0.17);
		ROUGHNESS=0.86;
		SPECULAR=0.13;
		if(n.y>0.65){
			float x=local_pos.x;
			float z=abs(local_pos.z);
			float aa=max(fwidth(x),0.002);
			float line=1.0-smoothstep(0.021,0.021+aa,abs(x-0.434));
			float inner=1.0-smoothstep(0.007,0.007+aa,abs(x-0.369));
			float inlay=max(line,inner*0.80)*(1.0-smoothstep(0.455,0.482,z));
			col=mix(col,vec3(0.36,0.25,0.12),inlay);
			ROUGHNESS=mix(0.86,0.60,inlay);
			METALLIC=inlay*0.35;
		}else{
			// Contrasting risers keep each individual step readable.
			col*=0.69;
		}
	}
	if(finish>0.75){
		col=tint.rgb*(0.78+0.10*broad);
		ROUGHNESS=0.55;
		METALLIC=0.42;
		SPECULAR=0.30;
	}
	ALBEDO=col;
	AO=ao;
}"""
	ascended_stone_mat.set_shader_parameter("mineral_map",mineral_map)
	shared_rock=broken_rock_mesh(0)
	rock_variants=[shared_rock,broken_rock_mesh(1),broken_rock_mesh(2)]
	# The remote mechanism needs silhouettes and glyphs, not close-up stone
	# shading, texture samples, dynamic lights or a shadow-map redraw.
	distant_relic_mat=ShaderMaterial.new()
	distant_relic_mat.shader=Shader.new()
	distant_relic_mat.shader.code="""shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
varying vec4 tint;
varying float inlay;
uniform float relic_charge=0.0;
void vertex() {
	tint=COLOR;
	inlay=INSTANCE_CUSTOM.r;
}
void fragment() {
	float shade=0.48+0.22*abs(NORMAL.z)+0.12*max(NORMAL.y,0.0);
	ALBEDO=tint.rgb*shade;
	if(inlay>0.75) {
		ALBEDO=tint.rgb*0.85;
		EMISSION=vec3(0.95,0.42,0.09)*relic_charge*0.32;
	}
}"""
	ember_mat=StandardMaterial3D.new()
	ember_mat.albedo_color=Color("#ad8959")
	ember_mat.roughness=0.85
	ember_mat.emission_enabled=true
	ember_mat.emission=Color("#bd8c50")
	ember_mat.emission_energy_multiplier=0.34
	foliage_mat=StandardMaterial3D.new()
	foliage_mat.albedo_color=Color.WHITE
	foliage_mat.vertex_color_use_as_albedo=true
	foliage_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	foliage_mat.roughness=0.92
	build_lighting()
	world_pivot=Node3D.new()
	add_child(world_pivot)
	world_pivot.position.y=WORLD_HEIGHT*0.5
	lower=Node3D.new()
	world_pivot.add_child(lower)
	lower.position.y=-WORLD_HEIGHT*0.5
	upper=Node3D.new()
	world_pivot.add_child(upper)
	upper.position.y=WORLD_HEIGHT*0.5
	upper.rotation.z=PI
	build_lower()
	build_gravity_puzzle()
	if web_profile: await get_tree().process_frame
	build_upper()
	if web_profile: await get_tree().process_frame
	# The gardens are invisible in the dark world. Construct them only
	# when the first inversion is requested, not during browser arrival.
	if not web_profile: build_day_gardens()
	build_day_vista(mineral_map)
	build_clouds()
	build_cosmos()
	build_abyss_mist(mineral_map)
	build_abyss_dressing()
	if web_profile: await get_tree().process_frame
	flush_batches()
	if web_profile: build_web_flip_proxy(mineral_map)
	set_light(0.0)
	# Compile the three previously hidden, unshaded materials while the
	# Chapter II loading curtain is still up, not on the last ring.
	if OS.has_feature("web"):
		await warm_web_cinematic_materials()
		# Warm actual day-only geometry/material permutations behind the loading curtain.
		for day_node in day_detail_roots: queue_web_warm_samples(day_node)
		for node in [light_terraces,finale_root,cloud_sea,distant_day_city]: queue_web_warm_samples(node)
		for node in chapter_clouds: queue_web_warm_samples(node)
		for node in garden_batches: queue_web_warm_samples(node)
		await warm_web_day_samples(web_warm_queue.size())
	if web_profile: web_cinematic_prepared=true
	update_wake(0.0)
	load_complete=true
	loading_completed.emit()

func web_water_disabled() -> bool:
	return web_profile and WEB_WATER_TEST_OFF

func build_day_gardens() -> void:
	while web_garden_step<3:
		build_day_garden_step()

func build_day_garden_step() -> void:
	match web_garden_step:
		0:
			sky_garden=GARDEN.new()
			upper.add_child(sky_garden)
			sky_garden.setup(terrace_collision)
			if web_water_disabled():
				# Remove only the water visuals, before collecting shader warmup
				# samples. Keep the basin, gold ornaments, garden and audio.
				for label in ["Water","WaterSource","FlowingJets","FountainSplashDroplets"]:
					var water_node:=sky_garden.get_node_or_null(label)
					if is_instance_valid(water_node):
						sky_garden.remove_child(water_node)
						water_node.queue_free()
			sky_garden.make_rail_lanterns(garden_lantern_sites)
			if web_profile: sky_garden.set_day(0.0)
		1:
			consciousness_sanctuary=SANCTUARY.new()
			upper.add_child(consciousness_sanctuary)
			consciousness_sanctuary.setup(terrace_collision)
			if web_profile: consciousness_sanctuary.set_day(0.0)
		2:
			island_groves=ISLAND_GROVES.new()
			upper.add_child(island_groves)
			island_groves.setup(sky_garden,island_tree_sites)
			if web_profile: island_groves.set_day(0.0)
		_: return
	if OS.has_feature("web"):
		var groups: Array[Node3D]=[sky_garden,consciousness_sanctuary,island_groves]
		queue_web_warm_samples(groups[web_garden_step])
	web_garden_step+=1

func web_prepare_day(delta: float) -> void:
	# Between puzzles, long before the camera pulls back. One builder per
	# quiet interval, never a burst of three builders in the inversion.
	if not web_profile or stage<1 or is_busy(): return
	if web_garden_step<3:
		web_prep_delay+=delta
		if web_prep_delay>=0.8:
			web_prep_delay=0.0
			build_day_garden_step()
			return
	# Garden materials are generated by the individual builders rather than
	# imported with the main scene. Warm them between puzzles, one small pass per frame.
	if OS.has_feature("web") and not web_warm_running and not web_warm_queue.is_empty():
		web_warm_delay+=delta
		if web_warm_delay>=0.15:
			web_warm_delay=0.0
			warm_web_day_samples.call_deferred(4)

# Prepare the hidden ritual in separate quiet intervals on the approach,
# rather than importing both sculptures and generating all effects on tap.
func web_prepare_finale(delta: float, world_pos: Vector3) -> void:
	if not OS.has_feature("web") or not web_profile or not flipped or is_busy(): return
	if is_instance_valid(chronos_finale) or not web_day_reveal_queue.is_empty() or web_warm_running: return
	if to_local(world_pos).z>PLAZA_Z-5.0: return
	web_finale_prep_delay+=minf(delta,0.1)
	if web_finale_prep_delay<0.35: return
	web_finale_prep_delay=0.0
	build_finale_step()

func update_web_shot_budget() -> void:
	if not web_profile: return
	# Wide camera shots cannot benefit from fine near-field shadow maps.
	var wide:=active==2 or active==4 or active==5 or (flipped and summit_budget)
	# The intact overhead city already has a cheap, correctly shaded
	# material. Never substitute lighter silhouettes during solar assembly.
	if wide==web_wide_shot: return
	web_wide_shot=wide
	# Keep the shader permutation stable on WebGL; changing shadow mode
	# can trigger a synchronous compilation of many visible materials.
	# The inversion proxy has no shadow casters of its own.
	# Keep directional shadows enabled throughout the ritual, including
	# the wide shots. The summit already uses a shorter shadow distance.

# Low-detail silhouettes come from the real architecture records, not
# invented replacement buildings. Two static instanced batches per face
# rotate instead of thousands of detailed objects, lights and decorations.
func record_web_flip_batch(data: Array) -> void:
	var parent: Node3D=data[0]
	if parent==engine_root or engine_root.is_ancestor_of(parent) or parent==puzzle or puzzle.is_ancestor_of(parent): return
	for block in blocks:
		if parent==block or block.is_ancestor_of(parent): return
	var face:=lower if parent==lower or lower.is_ancestor_of(parent) else upper
	if parent!=face and not face.is_ancestor_of(parent): return
	var day_only:=parent==light_terraces or light_terraces.is_ancestor_of(parent) or parent==finale_root or finale_root.is_ancestor_of(parent)
	for detail in day_detail_roots:
		if parent==detail or detail.is_ancestor_of(parent):
			day_only=true
			break
	var night_only:=parent==finale_old_columns or finale_old_columns.is_ancestor_of(parent) or parent==night_rail_caps or night_rail_caps.is_ancestor_of(parent)
	var kind: int=data[1]
	if kind==2: return
	var rock: bool=data[3] or kind in [5,8,9]
	var key:=str(0 if face==lower else 1)+":"+str(1 if rock else 0)+":"+("day" if day_only else ("night" if night_only else "both"))
	if not web_flip_records.has(key): web_flip_records[key]=[]
	var relative:=face.global_transform.affine_inverse()*parent.global_transform
	for item in data[2]:
		var tr: Transform3D=item[0]
		var size:=tr.basis.get_scale().abs()
		# Omit subpixel carvings and small trim; retain massive stone,
		# arches, columns, shards and larger golden inlays.
		if size.x*size.y*size.z<0.045 or maxf(size.x,maxf(size.y,size.z))<0.65: continue
		web_flip_records[key].append([relative*tr,item[1]])

func build_web_flip_proxy(mineral_map: Texture2D) -> void:
	web_flip_pivot=Node3D.new()
	web_flip_pivot.name="WebInversionSilhouettes"
	add_child(web_flip_pivot)
	web_flip_pivot.transform=world_pivot.transform
	web_flip_lower=Node3D.new()
	web_flip_upper=Node3D.new()
	web_flip_pivot.add_child(web_flip_lower)
	web_flip_pivot.add_child(web_flip_upper)
	web_flip_lower.transform=lower.transform
	web_flip_upper.transform=upper.transform
	web_flip_mat=ShaderMaterial.new()
	web_flip_mat.shader=Shader.new()
	web_flip_mat.shader.code="""shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled;
uniform float daylight=0.0;
uniform sampler2D mineral_map: filter_linear_mipmap, repeat_enable;
varying vec4 tint;
varying vec3 world_normal;
varying vec2 stone_uv;
void vertex(){
	tint=COLOR;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 metric=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 n=abs(NORMAL);
	stone_uv=n.y>0.5?metric.xz:(n.x>0.5?metric.zy:metric.xy);
}
void fragment(){
	float shade=0.52+0.34*max(0.0,dot(normalize(world_normal),vec3(-0.38,0.83,0.41)));
	vec3 night=tint.rgb*vec3(0.68,0.81,1.0)*shade;
	vec3 day=tint.rgb*(0.65+0.35*shade);
	// One pre-existing mipmapped stone sample, no dynamic lighting.
	float grain=texture(mineral_map,stone_uv*0.24).r;
	float mineral=0.82+0.28*grain;
	ALBEDO=mix(night,day,daylight)*mineral;
}"""
	web_flip_mat.set_shader_parameter("mineral_map",mineral_map)
	var box:=BoxMesh.new()
	for key in web_flip_records:
		var parts: Array=web_flip_records[key]
		if parts.is_empty(): continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=shared_rock if key.split(":")[1]=="1" else box
		mm.instance_count=parts.size()
		for i in range(parts.size()):
			mm.set_instance_transform(i,parts[i][0])
			mm.set_instance_color(i,parts[i][1])
		var instance:=MultiMeshInstance3D.new()
		instance.multimesh=mm
		instance.material_override=web_flip_mat
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(web_flip_lower if key.begins_with("0:") else web_flip_upper).add_child(instance)
		if key.ends_with(":day"): web_flip_day_batches.append(instance)
		if key.ends_with(":night"): web_flip_night_batches.append(instance)
		web_flip_piece_count+=parts.size()
	web_flip_records.clear()
	web_flip_pivot.hide()
	set_web_proxy_day(0.0)

# Tiny private target, one draw per frame. Do not duplicate the full city,
# alter the visible camera or keep another render target alive in gameplay.
func warm_web_cinematic_materials() -> void:
	var viewport:=SubViewport.new()
	viewport.name="CinematicShaderWarmup"
	viewport.size=Vector2i(32,32)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var camera:=Camera3D.new()
	viewport.add_child(camera)
	camera.position=Vector3(0,0,4)
	camera.current=true
	# Match the daylight shader variants: instancing, fog and shadows.
	camera.environment=env
	var warm_sun:=DirectionalLight3D.new()
	warm_sun.rotation_degrees=Vector3(-45,-30,0)
	warm_sun.shadow_enabled=true
	warm_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	warm_sun.directional_shadow_max_distance=52.0
	viewport.add_child(warm_sun)
	var sample:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=BoxMesh.new()
	mm.instance_count=1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	mm.set_instance_color(0,Color.WHITE)
	mm.set_instance_custom_data(0,Color(0.2,0,0,1))
	sample.multimesh=mm
	sample.material_override=web_flip_mat
	sample.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewport.add_child(sample)
	# Compile the destination's heavy stone and vegetation before arrival.
	var instanced_materials: Array[Material]=[web_flip_mat,ascended_stone_mat,lower_skyline_mat,foliage_mat]
	for material in instanced_materials:
		sample.material_override=material
		sample.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if material==ascended_stone_mat else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	sample.hide()
	for material in [engine_core_mat,engine_halo_mat,cascade_material]:
		if material==null or (web_water_disabled() and material==cascade_material): continue
		var mesh:=MeshInstance3D.new()
		mesh.mesh=engine_core.mesh if material==engine_core_mat else (engine_halo.mesh if material==engine_halo_mat else QuadMesh.new())
		mesh.material_override=material
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewport.add_child(mesh)
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		mesh.queue_free()
		await get_tree().process_frame
	viewport.queue_free()

# Collect the real mesh and material combinations, not generic shader stand-ins.
# Identical shader code shares a warm pass per draw/instancing/shadow variant.
func queue_web_warm_samples(root_node: Node3D, local_light: bool=false) -> void:
	if not is_instance_valid(root_node): return
	var visual: Array[Node]=root_node.find_children("*","GeometryInstance3D",true,false)
	if root_node is GeometryInstance3D: visual.append(root_node)
	for obj in visual:
		var source: Mesh
		var instances: MultiMesh
		if obj is MeshInstance3D: source=obj.mesh
		elif obj is MultiMeshInstance3D:
			instances=obj.multimesh
			if instances: source=instances.mesh
		if not source: continue
		for surface in range(source.get_surface_count()):
			var mat: Material=obj.material_override
			if not mat:
				mat=obj.get_active_material(surface) if obj is MeshInstance3D else source.surface_get_material(surface)
			if not mat: continue
			var key: String
			if mat is ShaderMaterial:
				if not mat.shader: continue
				key="shader:"+str(mat.shader.code.hash())
			elif mat is BaseMaterial3D:
				var texture_id: int=mat.albedo_texture.get_instance_id() if mat.albedo_texture else 0
				key="standard:"+str([mat.shading_mode,mat.transparency,mat.cull_mode,mat.vertex_color_use_as_albedo,mat.emission_enabled,mat.normal_enabled,texture_id])
			else: key=str(mat.get_instance_id())
			var colors:=instances.use_colors if instances else false
			var custom:=instances.use_custom_data if instances else false
			var shadow: int=obj.cast_shadow
			key+=":"+str([instances!=null,colors,custom,shadow,local_light])
			if web_warm_seen.has(key): continue
			web_warm_seen[key]=true
			web_warm_queue.append({"mesh":source,"mat":mat,"instanced":instances!=null,"colors":colors,"custom":custom,"shadow":shadow,"local_light":local_light})

func warm_web_day_samples(limit: int) -> void:
	if web_warm_running or web_warm_queue.is_empty() or limit<=0: return
	web_warm_running=true
	var target:=SubViewport.new()
	target.name="DayDetailShaderWarmup"
	target.size=Vector2i(32,32)
	target.own_world_3d=true
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(target)
	var view:=Camera3D.new()
	target.add_child(view)
	view.position=Vector3(0,0,4)
	view.environment=env
	view.current=true
	var warm_sun:=DirectionalLight3D.new()
	warm_sun.rotation_degrees=Vector3(-45,-30,0)
	warm_sun.shadow_enabled=true
	warm_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	warm_sun.directional_shadow_max_distance=52.0
	target.add_child(warm_sun)
	var warm_key:=OmniLight3D.new()
	warm_key.position=Vector3(1.5,1,2)
	warm_key.omni_range=8.0
	warm_key.shadow_enabled=false
	warm_key.hide()
	target.add_child(warm_key)
	for i in range(mini(limit,web_warm_queue.size())):
		# Never compete with a puzzle animation or the inversion itself.
		if load_complete and is_busy(): break
		var data: Dictionary=web_warm_queue.pop_front()
		warm_key.visible=data.get("local_light",false)
		var source: Mesh=data.mesh
		var sample: GeometryInstance3D
		if data.instanced:
			var multi:=MultiMeshInstance3D.new()
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=data.colors
			mm.use_custom_data=data.custom
			mm.mesh=source
			mm.instance_count=1
			mm.set_instance_transform(0,Transform3D.IDENTITY)
			if mm.use_colors: mm.set_instance_color(0,Color.WHITE)
			if mm.use_custom_data: mm.set_instance_custom_data(0,Color(0.2,0,0,1))
			multi.multimesh=mm
			sample=multi
		else:
			var mesh:=MeshInstance3D.new()
			mesh.mesh=source
			sample=mesh
		sample.material_override=data.mat
		sample.cast_shadow=data.shadow
		var bounds:=source.get_aabb()
		var extent:=maxf(0.001,maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z)))
		var factor:=1.4/extent
		sample.scale=Vector3.ONE*factor
		sample.position=-bounds.get_center()*factor
		target.add_child(sample)
		target.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		sample.queue_free()
		web_warm_count+=1
		await get_tree().process_frame
	target.queue_free()
	web_warm_running=false

func set_web_proxy_day(t: float) -> void:
	for batch in web_flip_day_batches: batch.visible=t>0.56
	for batch in web_flip_night_batches: batch.visible=t<=0.56

func start_web_flip() -> void:
	if not web_profile or web_flip_active or not is_instance_valid(web_flip_pivot): return
	web_flip_active=true
	web_flip_restored=false
	web_destination_materials_ready=false
	web_upper_swap_cursor=0
	web_day_reveal_queue.clear()
	web_landing_prepared=false
	web_landing_colliders.clear()
	web_flip_sky_tick=-1
	web_flip_pivot.transform=world_pivot.transform
	web_flip_mat.set_shader_parameter("daylight",1.0-night_amount)
	set_web_proxy_day(1.0-night_amount)
	# Keep the real animated solar heart visible (and its exact geometry).
	# Move it outside the hidden city only for the cinematic.
	engine_root.reparent(self,true)
	for block in blocks: block.reparent(web_flip_lower,false)
	# Rotate the actual intact city, not a pale substitute. Only the
	# ruined face uses the lightweight proxy during the wide shot.
	lower.hide()
	upper.show()
	world_pivot.show()
	web_flip_upper.hide()
	web_flip_lower.show()
	web_flip_pivot.show()
	if is_instance_valid(abyss_mist): abyss_mist.hide()
	if is_instance_valid(cloud_sea): cloud_sea.hide()
	for cloud in chapter_clouds: cloud.hide()

func update_web_flip_light(t: float) -> void:
	apply_world_lighting(t,false)
	web_flip_mat.set_shader_parameter("daylight",t)
	set_web_proxy_day(t)
	if is_instance_valid(cosmos_dome):
		cosmos_mat.set_shader_parameter("daylight",smoothstep(0.08,0.95,t))
		cosmos_dome.visible=t<0.95
	# Only three background changes, not dozens of sky/radiance rebuilds.
	var tick:=floori(t*3.0)
	if tick!=web_flip_sky_tick:
		web_flip_sky_tick=tick
		var dawn:=float(tick)/3.0
		sky_mat.sky_top_color=Color("#141c2a").lerp(Color("#326ca9"),dawn)
		sky_mat.sky_horizon_color=Color("#414c60").lerp(Color("#c0dfed"),dawn)
		sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
		sky_mat.ground_bottom_color=Color("#101a2e").lerp(Color("#9cbcd3"),dawn)

func finish_web_flip() -> void:
	if not web_flip_active: return
	web_flip_active=false
	web_flip_pivot.hide()
	lower.show()
	upper.show()
	world_pivot.show()
	engine_root.reparent(lower,true)
	for block in blocks: block.reparent(lower,false)

func build_lighting() -> void:
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	if web_profile: env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky_mat=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#18334c")
	sky_mat.sky_horizon_color=Color("#7093ae")
	sky_mat.ground_bottom_color=Color("#101a2e")
	sky_mat.ground_horizon_color=Color("#7093ae")
	sky_mat.sun_angle_max=18.0
	env.sky.sky_material=sky_mat
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#91b2dc")
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.fog_sky_affect=0.0
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	add_child(sun)
	# Keep the directional lighting and its existing shadow budget, but
	# suppress the procedural sky's second, unrelated solar disk.
	sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.rotation_degrees=DARK_LIGHT_ROTATION
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=52.0 if web_profile else 125.0
	if web_profile: sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1=0.09
	sun.directional_shadow_split_2=0.26
	sun.directional_shadow_split_3=0.52

func prepare_lower_skyline(t: float) -> void:
	var skyline:=t>0.90
	if skyline!=lower_skyline_mode:
		lower_skyline_mode=skyline
		for record in lower_skyline_batches:
			var mesh: MultiMeshInstance3D=record[0]
			mesh.material_override=lower_skyline_mat if skyline else record[1]
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if skyline else record[2]

func prepare_upper_day_materials(t: float) -> void:
	var distant:=t<0.5
	if distant!=upper_distant_mode:
		upper_distant_mode=distant
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if distant or web_profile else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		for mesh in upper_distant_batches:
			mesh.material_override=upper_preview_mat if distant else ascended_stone_mat
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if distant else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func apply_world_lighting(t: float, update_sky:=true) -> void:
	env.ambient_light_energy=lerpf(0.30,0.50,t)
	env.ambient_light_color=Color("#a0abbc").lerp(Color("#b8d0ef"),t)
	env.fog_light_color=Color("#182237").lerp(Color("#a4c8e2"),t)
	env.fog_density=lerpf(0.010,0.003,t)
	if update_sky:
		sky_mat.sky_top_color=Color("#141c2a").lerp(Color("#326ca9"),t)
		sky_mat.sky_horizon_color=Color("#414c60").lerp(Color("#c0dfed"),t)
		sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
		sky_mat.ground_bottom_color=Color("#101a2e").lerp(Color("#9cbcd3"),t)
	sun.light_color=Color("#a4b4c8").lerp(Color("#fff0da"),t)
	sun.light_energy=lerpf(0.51,0.96,t)
	# In daylight the existing directional source points from the new heart
	# toward the middle of the promenade. Stable direction, no moving shadow jitter.
	var dark_basis:=Basis.from_euler(DARK_LIGHT_ROTATION*PI/180.0)
	var solar_basis:=Basis.looking_at((SOLAR_TARGET-SOLAR_REST).normalized(),Vector3.UP)
	sun.basis=dark_basis.slerp(solar_basis,t)
	sun.shadow_opacity=lerpf(0.83,0.88,t)
	sun.shadow_blur=lerpf(1.20,1.35,t)
	night_amount=1.0-t
	# The lower city only needs nearby detailed shadows. The inverted skyline
	# uses the lite stone shader until it becomes the active world.
	sun.directional_shadow_max_distance=(36.0 if summit_budget else lerpf(32.0,52.0,t)) if web_profile else (55.0 if summit_budget else lerpf(43.0,85.0,t))
	# Give the near path a larger share of the two dark-world shadow splits.
	sun.directional_shadow_split_1=lerpf(0.23,0.09,t)

func set_light(t: float, defer_day_detail:=false) -> void:
	if t<0.95 and summit_budget: set_summit_budget(false)
	prepare_lower_skyline(t)
	apply_world_lighting(t)
	var detail_t:=0.0 if defer_day_detail else t
	if is_instance_valid(light_terraces): light_terraces.visible=t>0.56
	if is_instance_valid(finale_old_columns): finale_old_columns.visible=t<=0.56
	if is_instance_valid(finale_root): finale_root.visible=t>0.56
	if is_instance_valid(sky_garden): sky_garden.set_day(detail_t)
	if is_instance_valid(consciousness_sanctuary): consciousness_sanctuary.set_day(detail_t)
	if is_instance_valid(light_seal): light_seal.visible=t>0.56
	if is_instance_valid(night_seal): night_seal.visible=t<=0.56
	for detail in day_detail_roots: detail.visible=detail_t>0.56
	for old in legacy_near_water: old.visible=t<=0.56
	for old in legacy_island_trees: old.visible=t<=0.56
	if is_instance_valid(island_groves): island_groves.set_day(detail_t)
	if is_instance_valid(cloud_sea): cloud_sea.visible=t>0.65
	if is_instance_valid(distant_day_city): distant_day_city.visible=t>0.65
	if is_instance_valid(night_rail_caps): night_rail_caps.visible=t<=0.56
	for i in range(moving_temples.size()):
		moving_temples[i].position.x=moving_temple_offsets[i]*smoothstep(0.35,0.95,t)
	if is_instance_valid(cosmos_dome):
		cosmos_mat.set_shader_parameter("daylight",smoothstep(0.08,0.95,t))
		cosmos_dome.visible=t<0.95
	for cloud in chapter_clouds:
		cloud.visible=detail_t>0.55
		cloud.material_override.set_shader_parameter("cloud_opacity",smoothstep(0.55,0.95,t))
	if is_instance_valid(abyss_mist):
		abyss_mist.visible=t<0.8
		abyss_mist_mat.set_shader_parameter("mist_strength",1.0-smoothstep(0.35,0.8,t))
	if is_instance_valid(abyss_dressing): abyss_dressing.visible=t<0.72
	# Gardens are dormant while the opposite city hangs overhead. Bring
	# their colour back with the dawn, without altering either world's lights.
	var growth:=smoothstep(0.35,0.92,t)
	foliage_mat.albedo_color=Color("#83858a").lerp(Color("#bacda0"),growth)
	for mesh in garden_batches:
		mesh.visible=detail_t>0.35
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prepare_upper_day_materials(t)

# The upper city stays real throughout the rotation. Bring its actual
# daylight material online in small groups instead of one giant swap.
func advance_web_upper_materials(t: float, progress: float) -> void:
	var distant:=t<0.5
	var target:=ceili(float(upper_distant_batches.size())*clampf(progress,0.0,1.0))
	while web_upper_swap_cursor<target:
		var mesh:=upper_distant_batches[web_upper_swap_cursor]
		mesh.material_override=upper_preview_mat if distant else ascended_stone_mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if distant else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		web_upper_swap_cursor+=1
	if web_upper_swap_cursor>=upper_distant_batches.size():
		upper_distant_mode=distant
		web_destination_materials_ready=true

func queue_web_day_reveal() -> void:
	web_day_reveal_queue.clear()
	web_detail_index=0
	# The promenade, real lighting, sky and distant city are already
	# present. Only side decorations / transparent effects are staggered.
	for detail in day_detail_roots:
		if is_instance_valid(detail): web_day_reveal_queue.append(detail)
	for node in [sky_garden,consciousness_sanctuary,island_groves]:
		if is_instance_valid(node): web_day_reveal_queue.append(node)
	for mesh in garden_batches: web_day_reveal_queue.append(mesh)
	for cloud in chapter_clouds: web_day_reveal_queue.append(cloud)

func advance_web_day_reveal() -> void:
	if web_day_reveal_queue.is_empty(): return
	if OS.has_feature("web"):
		var frame:=Engine.get_process_frames()
		if frame==web_day_reveal_frame: return
		web_day_reveal_frame=frame
	var node: Node3D=web_day_reveal_queue.pop_front()
	if not is_instance_valid(node): return
	web_detail_index+=1
	web_perf_phase="detail%d:%s" % [web_detail_index,str(node.name).left(15)]
	if node in [sky_garden,consciousness_sanctuary,island_groves]: node.set_day(1.0)
	else: node.show()

func add_piece(parent: Node3D,p: Vector3,size: Vector3,tint: Color,finish: float=0.0,rot:=Basis.IDENTITY,kind: int=0,fragment: bool=false) -> void:
	if parent==lower or lower.is_ancestor_of(parent):
		if kind==0: kind=6 if finish>0.75 else 3
		elif kind==1: kind=4
	fragment=fragment or floating.has(parent)
	var key:=str(parent.get_instance_id())+":"+str(kind)
	if fragment: key+=":relief"
	# Smaller spatial batches keep far-off masonry out of the camera/shadow passes.
	if parent==lower or parent==upper or parent==light_terraces:
		key+=":"+str(floori(p.z/22.0))
	if not batches.has(key):
		batches[key]=[parent,kind,[],fragment]
	var item: Array=[Transform3D(rot.scaled_local(size),p),tint,finish]
	batches[key][2].append(item)
	if parent==light_terraces: terrace_visual_records.append(item)
	if collecting_loose:
		loose_entries.append([parent,item])

func flush_batches() -> void:
	var leaf_mesh:=GARDEN.leaf_cluster(723,125,false)
	for data in batches.values():
		if web_profile:
			web_real_piece_count+=data[2].size()
			record_web_flip_batch(data)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		var kind: int=data[1]
		var detached: bool=data[3]
		if detached and kind in [0,3,6]:
			mm.mesh=fragment_mesh
		elif kind==2:
			mm.mesh=leaf_mesh
		elif kind in [5,8,9]:
			mm.mesh=rock_variants[0 if kind==5 else kind-7]
		elif kind in [7,10]:
			mm.mesh=floor_mesh
		else:
			var unit:=BoxMesh.new()
			unit.size=Vector3.ONE
			mm.mesh=unit
		mm.instance_count=data[2].size()
		for i in range(mm.instance_count):
			var item: Array=data[2][i]
			mm.set_instance_transform(i,item[0])
			mm.set_instance_color(i,item[1])
			mm.set_instance_custom_data(i,Color(item[2],0,0,1))
		var mesh:=MultiMeshInstance3D.new()
		mesh.multimesh=mm
		mesh.material_override=cyan_mat if kind==1 else (foliage_mat if kind==2 else (ember_mat if kind==4 else (ruin_mat if kind in [3,5,6,8,9] else stone_mat)))
		if kind==7: mesh.material_override=floor_mat
		if kind==2:
			garden_batches.append(mesh)
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if detached:
			mesh.material_override=fragment_mat
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fragment_batches.append(mesh)
		if kind==1 or kind==4 or kind==6 or floating.has(data[0]):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if (data[0]==puzzle or puzzle.is_ancestor_of(data[0]) or data[0]==engine_root or engine_root.is_ancestor_of(data[0])):
			mesh.material_override=distant_relic_mat
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind in [0,10] and (data[0]==upper or upper.is_ancestor_of(data[0])):
			upper_distant_batches.append(mesh)
		data[0].add_child(mesh)
		if (data[0]==lower or lower.is_ancestor_of(data[0])) and mesh.material_override in [ruin_mat,fragment_mat,floor_mat]:
			lower_skyline_batches.append([mesh,mesh.material_override,mesh.cast_shadow])
	batches.clear()

func tile_quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var verts: Array[Vector3]=[a,b,c,a,c,d]
	var uvs: Array[Vector2]=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]
	for k in range(6):
		st.set_uv(uvs[k])
		st.add_vertex(verts[k])

func bevelled_flagstone_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var top: Array[Vector3]=[]
	var shoulder: Array[Vector3]=[]
	var bottom: Array[Vector3]=[]
	for p in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		top.append(Vector3(p.x*0.476,0.5,p.y*0.476))
		shoulder.append(Vector3(p.x*0.5,0.17,p.y*0.5))
		bottom.append(Vector3(p.x*0.5,-0.5,p.y*0.5))
	tile_quad(st,top[0],top[1],top[2],top[3])
	for i in range(4):
		var j:=(i+1)%4
		tile_quad(st,top[j],top[i],shoulder[i],shoulder[j])
		tile_quad(st,shoulder[j],shoulder[i],bottom[i],bottom[j])
	tile_quad(st,bottom[3],bottom[2],bottom[1],bottom[0])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func broken_rock_mesh(variant: int=0) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var profile: Array[Vector2]=[Vector2(-0.5,-0.22),Vector2(-0.24,-0.5),Vector2(0.36,-0.46),Vector2(0.5,0.06),Vector2(0.18,0.5),Vector2(-0.46,0.35)]
	var top: Array[Vector3]=[]
	var shoulder: Array[Vector3]=[]
	var bottom: Array[Vector3]=[]
	for i in range(profile.size()):
		var v:=profile[i]
		var shift:=float(variant)*1.73
		var a:=float(i)
		v*=0.92+0.08*cos(a*2.1+shift)
		top.append(Vector3(v.x*(0.65+0.20*sin(a*1.6+shift))+0.04,0.34+0.15*sin(a*2.2+shift),v.y*(0.73+0.16*cos(a*1.8+shift))))
		var setback:=0.98 if (i+variant)%3!=1 else 0.70
		shoulder.append(Vector3(v.x*setback,0.03+0.18*sin(a*1.8+shift),v.y*setback))
		bottom.append(Vector3(v.x*(0.70+0.18*cos(a+shift)),-0.35+0.14*cos(a*2.1+shift),v.y*(0.74+0.17*sin(a+shift))))
	for i in range(profile.size()):
		var j:=(i+1)%profile.size()
		for v in [top[i],top[j],Vector3(0.02,0.5,0),bottom[j],bottom[i],Vector3(-0.04,-0.5,0),bottom[i],bottom[j],shoulder[j],bottom[i],shoulder[j],shoulder[i],shoulder[i],shoulder[j],top[j],shoulder[i],top[j],top[i]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func debris(parent: Node3D,p: Vector3,size: Vector3,rotation: Vector3,tint: Color=DARK_EDGE) -> void:
	var variant:=posmod(roundi(p.x*13.0+p.y*17.0+p.z*19.0),3)
	var kind:=5 if variant==0 else 7+variant
	# Charcoal slate has a readable fracture face, even beneath a roof.
	add_piece(parent,p,size,tint.lerp(DARK_EDGE,0.24),0.44,Basis.from_euler(rotation),kind)

func relic_fragment(parent: Node3D,scale_factor: float,variant: int) -> void:
	# Fragments of an actual destroyed building: column capitals, carved slabs
	# and broken acanthus-like geometric arches. Details stay within the batch.
	var z:=0.43*scale_factor
	if variant%3==0:
		# Shattered fluted column shaft with its heavy capital attached.
		add_piece(parent,Vector3.ZERO,Vector3(0.94,2.1,0.94)*scale_factor,DARK,0.30)
		for i in range(4):
			var a:=TAU*float(i)/4.0
			var dir:=Vector3(cos(a),0,sin(a))
			add_piece(parent,dir*0.49*scale_factor,Vector3(0.16,1.82,0.11)*scale_factor,DARK_EDGE,0.30,Basis(Vector3.UP,PI*0.5-a))
		for i in range(3):
			add_piece(parent,Vector3(0,0.98+float(i)*0.21,0)*scale_factor,Vector3(1.22+0.16*float(i),0.23,1.22+0.16*float(i))*scale_factor,DARK_EDGE,0.30)
		debris(parent,Vector3(0,-1.50,0)*scale_factor,Vector3(0.80,0.51,0.76)*scale_factor,Vector3(0.10,0.16,0.14),DARK_BLACK)
		gold(parent,Vector3(0,1.08,0.76)*scale_factor,Vector3(0.89,0.065,0.05)*scale_factor)
	else:
		# Architectural tablet with a torn edge, stepped raised borders and
		# surviving bronze arc / glyph. No modern LED strips.
		add_piece(parent,Vector3(-0.10,0.04,-0.03)*scale_factor,Vector3(1.60,1.91,0.76)*scale_factor,DARK,0.30)
		debris(parent,Vector3(1.04,-0.23,-0.02)*scale_factor,Vector3(0.43,0.68,0.45)*scale_factor,Vector3(0.0,0.08,0.17),DARK_EDGE)
		add_piece(parent,Vector3(-0.10,0.1,z/scale_factor)*scale_factor,Vector3(1.35,1.60,0.13)*scale_factor,DARK_BLACK,0.30)
		for side in [-1.0,1.0]:
			add_piece(parent,Vector3(-0.10,0.10+side*0.72,z/scale_factor+0.10)*scale_factor,Vector3(1.42,0.18,0.14)*scale_factor,DARK_EDGE,0.30)
			gold(parent,Vector3(-0.10,0.10+side*0.72,z/scale_factor+0.19)*scale_factor,Vector3(1.30,0.045,0.04)*scale_factor)
		add_piece(parent,Vector3(-0.72,0.1,z/scale_factor+0.10)*scale_factor,Vector3(0.18,1.35,0.14)*scale_factor,DARK_EDGE,0.30)
		for i in range(8):
			var a:=PI*0.15+PI*1.5*float(i)/8.0
			var pos:=Vector3(-0.09+cos(a)*0.47,0.1+sin(a)*0.47,z/scale_factor+0.115)*scale_factor
			var rot:=Basis(Vector3.BACK,a-PI*0.5)
			add_piece(parent,pos,Vector3(0.28,0.15,0.13)*scale_factor,DARK_EDGE,0.30,rot)
			gold(parent,pos+Vector3(0,0,0.08)*scale_factor,Vector3(0.25,0.042,0.045)*scale_factor,rot)
		gold(parent,Vector3(-0.09,0.1,z/scale_factor+0.17)*scale_factor,Vector3(0.24,0.24,0.08)*scale_factor,Basis(Vector3.BACK,PI*0.25))

func fragment_piece(parent: Node3D,p: Vector3,size: Vector3,tint: Color,finish: float=0.0,rot:=Basis.IDENTITY,kind: int=0) -> void:
	add_piece(parent,p,size,tint,finish,rot,kind,true)

func carved_rubble(p: Vector3,size: Vector3,side: float,variant: int,tilt: float) -> void:
	# A fragment of a wall panel or a stepped cornice rather than a random
	# boulder. The carved face looks toward the path. All pieces are batched.
	var parent:=lower
	# Suspend the whole carved panel, including its inlay, on one pivot.
	if p.z>-1.0:
		var fragment:=Node3D.new()
		fragment.name="EntranceRelief"
		lower.add_child(fragment)
		fragment.position=p
		floating.append(fragment)
		floating_origins.append(p)
		floating_rotations.append(Vector3.ZERO)
		entrance_floaters.append(fragment)
		parent=fragment
		p=Vector3.ZERO
	var basis:=Basis.from_euler(Vector3(0.22, -side*PI*0.5,tilt))
	var w:=size.x
	var h:=size.y
	var d:=size.z
	if variant%2==0:
		fragment_piece(parent,p,size,DARK,0.30,basis)
		fragment_piece(parent,p+basis*Vector3(0,0,d*0.51),Vector3(w*0.78,h*0.76,0.12),DARK_BLACK,0.30,basis)
		for edge in [-1.0,1.0]:
			fragment_piece(parent,p+basis*Vector3(0,edge*h*0.34,d*0.51+0.075),Vector3(w*0.83,0.13,0.14),DARK_EDGE,0.30,basis)
		# An interrupted diamond and worn bronze relief, distinct from puzzle runes.
		var mark_size:=minf(w,h)*0.24
		var face_z:=d*0.51+0.084
		for stroke in range(3):
			var a:=PI*0.25+float(stroke)*PI*0.5
			var mark:=Vector3(cos(a)*mark_size*0.52,sin(a)*mark_size*0.52,face_z)
			fragment_piece(parent,p+basis*mark,Vector3(mark_size*0.78,0.032,0.032),BRONZE.darkened(0.22),0.30,basis*Basis(Vector3.BACK,a+PI*0.5))
		for chip in range(2):
			var mark:=Vector3(-w*0.27+float(chip)*w*0.12,-h*0.17,face_z)
			fragment_piece(parent,p+basis*mark,Vector3(w*0.08,0.028,0.026),DARK_EDGE,0.30,basis*Basis(Vector3.BACK,0.7))
		# The break is a coarse, irregular wedge on one edge.
		fragment_piece(parent,p+basis*Vector3(w*0.66+0.14,-h*0.13,-d*0.04),Vector3(w*0.24,h*0.47,d*0.64),DARK_EDGE,0.33,basis,5)
	else:
		fragment_piece(parent,p,Vector3(w,h*0.68,d),DARK,0.30,basis)
		for j in range(3):
			var f:=1.10+float(j)*0.12
			fragment_piece(parent,p+basis*Vector3(0,h*(0.37+float(j)*0.095),0),Vector3(w*f,h*0.11,d*f),DARK_EDGE,0.30,basis)
		for j in range(3):
			fragment_piece(parent,p+basis*Vector3(w*(float(j)-1.0)*0.27,0,d*0.50),Vector3(w*0.08,h*0.58,0.08),DARK_EDGE,0.30,basis)

func dark_rune(parent: Node3D,center: Vector3,r: float,flat: bool) -> void:
	# Stone tablets and interrupted bronze inlays, not a luminous tube.
	var count:=24 if flat else 32
	if flat: center.y-=0.016
	for i in range(count):
		var a:=TAU*(float(i)+0.5)/float(count)
		var pos:=Vector3(cos(a)*r,0,sin(a)*r) if flat else Vector3(cos(a)*r,sin(a)*r,0)
		var rot:=Basis(Vector3.UP,-a-PI*0.5) if flat else Basis(Vector3.BACK,a-PI*0.5)
		var size:=Vector3(TAU*r/float(count)*0.90,0.014,0.065) if flat else Vector3(TAU*r/float(count)*0.85,0.19,0.16)
		gold(parent,center+pos,size,rot)
		if i%4==0:
			var offset:=Vector3(0,0.004,0) if flat else Vector3(0,0,0.10)
			var mark:=Vector3(0.10,0.016,0.10) if flat else Vector3(0.13,0.13,0.12)
			cyan(parent,center+pos+offset,mark,rot)

func gold(parent: Node3D,p: Vector3,size: Vector3,rot:=Basis.IDENTITY) -> void:
	add_piece(parent,p,size,GOLD,1.0,rot)

func cyan(parent: Node3D,p: Vector3,size: Vector3,rot:=Basis.IDENTITY) -> void:
	add_piece(parent,p,size,Color.WHITE,1.0,rot,1)

func ring(parent: Node3D,center: Vector3,r: float,width: float,flat: bool,lit: bool=false,arc: float=TAU) -> void:
	var count:=maxi(12,int(arc*r/0.58))
	for i in range(count):
		var a:=arc*(float(i)+0.5)/float(count)
		var pos:=Vector3(cos(a)*r,0,sin(a)*r) if flat else Vector3(cos(a)*r,sin(a)*r,0)
		var rot:=Basis(Vector3.UP,-a-PI*0.5) if flat else Basis(Vector3.BACK,a-PI*0.5)
		var size:=Vector3(arc*r/float(count)*1.06,0.025,width) if flat else Vector3(arc*r/float(count)*1.06,width,0.14)
		if flat and (parent==lower or lower.is_ancestor_of(parent)):
			size.y=0.013
			pos.y-=0.016
		if lit: cyan(parent,center+pos,size,rot)
		else: gold(parent,center+pos,size,rot)

func collision(pos: Vector3,size: Vector3,layer: int=1,disabled: bool=false) -> CollisionShape3D:
	var body:=StaticBody3D.new()
	body.collision_layer=layer
	body.collision_mask=0
	add_child(body)
	body.position=pos
	var shape:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=size
	shape.shape=b
	shape.disabled=disabled
	body.add_child(shape)
	return shape

func path_segment(parent: Node3D,a: float,b: float,width: float,light: bool,solid: bool=true) -> void:
	var center:=(a+b)*0.5
	var length:=a-b
	var tint:=IVORY if light else DARK
	# Both cities share the same tile height and collision surface. Recess the
	# base under the tiles in BOTH worlds: when inverted their coplanar top
	# surfaces were seen from below as a flickering ceiling.
	add_piece(parent,Vector3(0,-0.5525,center),Vector3(width,0.975,length),tint if light else DARK_BLACK)
	if light:
		for i in range(int(ceil(length/1.7))):
			var z: float=a-(float(i)+0.5)*length/ceilf(length/1.7)
			for k in range(3):
				add_piece(parent,Vector3((float(k)-1)*width/3.0,-0.045,z),Vector3(width/3.0-0.015,0.09,length/ceil(length/1.7)-0.015),tint.lerp(PALE,float((i+2*k)%4)*0.11),0.44 if k==1 else 0.54,Basis.IDENTITY,10)
	else:
		# Central processional lane and narrower, staggered ornamental sides.
		var row:=length/ceilf(length/1.8)
		for lane in range(3):
			var center_lane:=lane==1
			var w:=width*0.50 if center_lane else width*0.25
			var x:=0.0 if center_lane else (float(lane)-1.0)*width*0.375
			var offset:=0.0 if center_lane else row*0.5
			for i in range(int(ceil(length/row))+1):
				var front:=minf(a,a+offset-float(i)*row)
				var back:=maxf(b,a+offset-float(i+1)*row)
				var span:=front-back
				if span<0.12: continue
				var tone:=DARK.lerp(DARK_EDGE,float((i*7+lane*3)%7)*0.044)
				var pattern:=0.55 if not center_lane else (0.44 if i%4==1 else 0.30)
				add_piece(parent,Vector3(x,-0.045,(front+back)*0.5),Vector3(w-0.027,0.09,span-0.028),tone,pattern,Basis.IDENTITY,7)
	for side in [-1.0,1.0]:
		if light:
			for span in terrace_rail_spans(a,b):
				var mid:=(span.x+span.y)*0.5
				var rail_len:=span.x-span.y
				add_piece(parent,Vector3(side*(width*0.5-0.13),0.11,mid),Vector3(0.26,0.22,rail_len),BRONZE,0.30)
				gold(parent,Vector3(side*(width*0.5-0.13),0.23,mid),Vector3(0.05,0.02,rail_len))
				if solid: upper_colliders.append(collision(Vector3(side*width*0.5,1.0,mid),Vector3(0.25,4.0,rail_len),2,true))
			# Preserve the ceiling's uninterrupted silhouette in the dark world.
			for z in TERRACE_OPENINGS:
				if z+TERRACE_HALF_GATE<a and z-TERRACE_HALF_GATE>b:
					add_piece(night_rail_caps,Vector3(side*(width*0.5-0.13),0.11,z),Vector3(0.26,0.22,2.0*TERRACE_HALF_GATE),BRONZE,0.30)
					gold(night_rail_caps,Vector3(side*(width*0.5-0.13),0.23,z),Vector3(0.05,0.02,2.0*TERRACE_HALF_GATE))
		else:
			add_piece(parent,Vector3(side*(width*0.5-0.13),0.11,center),Vector3(0.26,0.22,length),DARK_BLACK,0.30)
			for j in range(int(length/1.4)):
				if j%4!=2:
					gold(parent,Vector3(side*(width*0.5-0.13),0.23,a-0.65-float(j)*1.4),Vector3(0.07,0.02,1.0))
	if solid:
		var list:=upper_colliders if light else lower_colliders
		list.append(collision(Vector3(0,-0.52,center),Vector3(width,1.04,length),1,light))
		if not light:
			for side in [-1.0,1.0]:
				list.append(collision(Vector3(side*width*0.5,1.0,center),Vector3(0.25,4.0,length),2,false))

func terrace_rail_spans(front: float,back: float) -> Array[Vector2]:
	var spans: Array[Vector2]=[]
	var cursor:=front
	for z in TERRACE_OPENINGS:
		var hi:=z+TERRACE_HALF_GATE
		var lo:=z-TERRACE_HALF_GATE
		if hi>=front or lo<=back: continue
		if cursor-hi>0.04: spans.append(Vector2(cursor,hi))
		cursor=lo
	if cursor-back>0.04: spans.append(Vector2(cursor,back))
	return spans

func illuminate(parent: Node3D,p: Vector3,color: Color,energy: float,reach: float) -> void:
	var lamp:=OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position=p
	lamp.light_color=color
	lamp.light_energy=energy
	lamp.omni_range=reach
	lamp.omni_attenuation=1.2
	if parent==lower:
		dark_lamps.append(lamp)
		lamp_base_energy.append(energy)
		lamp_base_color.append(color)

# The column shaft must end inside the capital and start inside the plinth.
# Previously the shaft and the wider capital both ended at exactly h, so
# their visible horizontal top faces occupied the same plane (z-fighting).
# Keep the exterior footprint identical, with just 2 cm of buried overlap.
func pillar_shaft_span(h: float) -> Vector2:
	return Vector2(0.88,h-0.78)

func pillar(parent: Node3D,p: Vector3,h: float,w: float,light: bool) -> void:
	var tint:=IVORY if light else DARK
	var trim:=BRONZE if light else DARK_EDGE
	add_piece(parent,p+Vector3(0,0.45,0),Vector3(w*1.55,0.9,w*1.55),trim)
	var span:=pillar_shaft_span(h)
	add_piece(parent,p+Vector3(0,(span.x+span.y)*0.5,0),Vector3(w,span.y-span.x,w),tint)
	for offset in [-0.36,0.36]:
		add_piece(parent,p+Vector3(w*offset,h*0.52,w*0.51),Vector3(w*0.12,h*0.84,0.12),trim,0.30)
	add_piece(parent,p+Vector3(0,h-0.4,0),Vector3(w*1.45,0.8,w*1.45),trim)
	gold(parent,p+Vector3(0,h-0.87,w*0.51),Vector3(w*0.88,0.09,0.10))
	if not light:
		for j in range(3):
			var y:=h*(0.32+0.17*float(j))
			var relief_pos:=p+Vector3(0,y,w*0.54)
			add_piece(parent,relief_pos,Vector3(w*0.44,w*0.44,0.16),DARK_BLACK,0.30,Basis(Vector3.BACK,PI*0.25))
			gold(parent,relief_pos+Vector3(0,0,0.09),Vector3(w*0.20,w*0.20,0.05),Basis(Vector3.BACK,PI*0.25))

func inward_relief(p: Vector3,side: float,h: float,variant: int) -> void:
	var basis:=Basis(Vector3.UP,-side*PI*0.5)
	var center:=p+Vector3(-side*1.045,h*0.56,0)
	add_piece(lower,center,Vector3(1.02,1.78,0.10),DARK_BLACK,0.30,basis)
	add_piece(lower,center+basis*Vector3(0,0,0.075),Vector3(0.78,1.52,0.11),DARK,0.30,basis)
	for side_edge in [-1.0,1.0]:
		add_piece(lower,center+basis*Vector3(side_edge*0.46,0,0.12),Vector3(0.09,1.66,0.11),DARK_EDGE,0.30,basis)
		add_piece(lower,center+basis*Vector3(0,side_edge*0.80,0.12),Vector3(0.98,0.11,0.11),DARK_EDGE,0.30,basis)
	if variant%2==0:
		for i in range(8):
			var a:=TAU*(float(i)+0.5)/8.0
			var pos:=center+basis*Vector3(cos(a)*0.29,sin(a)*0.43,0.17)
			gold(lower,pos,Vector3(0.23,0.051,0.035),basis*Basis(Vector3.BACK,a-PI*0.5))
		gold(lower,center+basis*Vector3(0,0,0.17),Vector3(0.18,0.18,0.055),basis*Basis(Vector3.BACK,PI*0.25))
	else:
		for i in range(3):
			gold(lower,center+basis*Vector3(0,(float(i)-1.0)*0.44,0.17),Vector3(0.23,0.23,0.05),basis*Basis(Vector3.BACK,PI*0.25))

func temple(parent: Node3D,p: Vector3,w: float,h: float,d: float,light: bool,variant: int) -> void:
	var tint:=IVORY if light else DARK
	var trim:=PALE if light else DARK_EDGE
	for i in range(3):
		add_piece(parent,p+Vector3(0,-1.0+float(i)*0.76,0),Vector3(w-float(i)*0.7,0.8,d-float(i)*0.6),tint)
	for side in [-1.0,1.0]:
		for j in range(3):
			var column_pos:=p+Vector3(w*side*0.36,0.7,(float(j)-1.0)*d*0.33)
			if light:
				pillar(parent,column_pos,h,1.15,true)
			else:
				var ruined:=((j+variant+(1 if side>0 else 0))%4==0)
				pillar(parent,column_pos,h*0.46 if ruined else h,1.55,false)
				if ruined:
					debris(parent,column_pos+Vector3(0,h*0.8,0.35),Vector3(1.7,h*0.35,1.8),Vector3(0.18,0.2,side*0.41))
	for i in range(3):
		if light:
			add_piece(parent,p+Vector3(0,h+0.9+float(i)*0.62,0),Vector3(w-float(i)*0.54,0.64,d-float(i)*0.44),trim)
		else:
			for side in [-1.0,1.0]:
				if (i+variant)%3==1 and side>0: continue
				debris(parent,p+Vector3(side*w*0.27,h+0.9+float(i)*0.69,0),Vector3(w*0.49,0.8,d-float(i)*0.44),Vector3(0.04*side,0.03,0.08*side),trim)
	if light:
		gold(parent,p+Vector3(0,h+1.1,d*0.50),Vector3(w*0.86,0.11,0.13))
	if light:
		# Slender stepped crown, open courtyards, and gardens rather than houses.
		var tower:=Vector3(w*0.22,1.0,d*0.28)
		for i in range(5):
			var f:=1.0-float(i)*0.13
			add_piece(parent,p+Vector3(0,h+3.0+float(i)*1.45,0),Vector3(tower.x*f,1.55,tower.z*f),tint,0.35)
			gold(parent,p+Vector3(0,h+3.7+float(i)*1.45,tower.z*f*0.51),Vector3(tower.x*f,0.09,0.12))
		var legacy:=Node3D.new()
		legacy.name="InvertedIslandTrees"
		parent.add_child(legacy)
		legacy_island_trees.append(legacy)
		var sites: Array[Vector3]=[]
		for side in [-1.0,1.0]:
			var garden:=p+Vector3(w*0.34*side,0.9,d*0.57)
			add_piece(parent,garden,Vector3(2.4,0.55,2.2),trim)
			# Keep the former silhouette during the inverted/dark sequence.
			add_piece(legacy,garden+Vector3(0,0.95,0),Vector3(0.25,1.6,0.25),BRONZE,0.4)
			add_piece(legacy,garden+Vector3(0,2.12,0),Vector3(1.58,2.0,1.5),GREEN,0.0,Basis.IDENTITY,2)
			add_piece(legacy,garden+Vector3(-0.56,1.85,0.12),Vector3(1.23,1.45,1.28),GREEN,0.0,Basis(Vector3.BACK,0.28),2)
			add_piece(legacy,garden+Vector3(0.48,1.96,-0.19),Vector3(1.44,1.65,1.38),GREEN,0.0,Basis(Vector3.BACK,-0.22),2)
			sites.append(garden+Vector3.UP*0.275)
		island_tree_sites.append({"parent":parent,"positions":sites})
	elif variant%2==0:
		# Ruined lintels and displaced roof sections.
		add_piece(parent,p+Vector3(w*0.25,h+2.7,0),Vector3(w*0.38,0.8,d*0.7),DARK_EDGE,0.0,Basis(Vector3.FORWARD,0.19))

func side_arch_layers(z: float,side: float,variation: int) -> Array[Array]:
	# Place the ruined gallery on the inner face of the columns. At x=6.65
	# the old trim plane coincided exactly with the column face at x=6.2.
	# Stagger depth for all three layers and leave gaps between voussoirs.
	var layers: Array[Array]=[]
	var radius:=2.55
	for i in range(13):
		if (variation%2==0 and i in [5,6,7]) or (variation%2==1 and i in [2,3,10]): continue
		var a:=PI*(float(i)+0.5)/13.0
		var pos:=Vector3(side*SIDE_ARCH_X,3.35+sin(a)*radius,z+cos(a)*radius)
		var basis:=Basis(Vector3.RIGHT,-PI*0.5-a)
		layers.append([pos,SIDE_ARCH_BODY,DARK_EDGE,0.30,basis])
		layers.append([pos-Vector3(side*0.40,0,0),SIDE_ARCH_INSET,DARK_BLACK,0.30,basis])
		if i%2==0:
			layers.append([pos-Vector3(side*0.49,0,0),SIDE_ARCH_GOLD,GOLD,1.0,basis])
	# The base blocks and diamonds use the same shadow-stable material.
	for edge in [-1.0,1.0]:
		var p:=Vector3(side*SIDE_ARCH_X,2.95,z+edge*radius)
		layers.append([p,Vector3(0.95,0.55,0.94),DARK_EDGE,0.30,Basis.IDENTITY])
		var face:=p-Vector3(side*0.49,0,0)
		layers.append([face,Vector3(0.05,0.25,0.25),GOLD,1.0,Basis(Vector3.RIGHT,PI*0.25)])
	return layers

func shattered_side_arch(z: float,side: float,variation: int) -> void:
	for layer in side_arch_layers(z,side,variation):
		fragment_piece(lower,layer[0],layer[1],layer[2],layer[3],layer[4])

func begin_loose_prop() -> void:
	collecting_loose=true
	loose_entries=[]

func end_loose_prop() -> void:
	collecting_loose=false
	if not loose_entries.is_empty():
		loose_groups.append(loose_entries)
	loose_entries=[]

func loose_prop_bounds(entries: Array) -> AABB:
	# All loose meshes fit in a unit cube before their instance transforms.
	var unit:=AABB(Vector3(-0.5,-0.5,-0.5),Vector3.ONE)
	var parent: Node3D=entries[0][0]
	var local:=AABB()
	for i in range(entries.size()):
		var tr: Transform3D=entries[i][1][0]
		var part:=tr*unit
		local=part if i==0 else local.merge(part)
	if parent==lower: return local.grow(0.07)
	# Sample the full permitted Euler-angle cube at build time, then
	# inflate by a conservative bound on between-sample rotational error.
	# This is tighter than a spherical margin and preserves the large
	# visible reliefs instead of unnecessarily moving them off-screen.
	var relief:=entrance_floaters.has(parent)
	var amplitude:=Vector3(0.10,0.18,0.18 if relief else 0.07)
	var bound:=parent.transform*local
	for ax in [-1.0,-0.5,0.0,0.5,1.0]:
		for ay in [-1.0,-0.5,0.0,0.5,1.0]:
			for az in [-1.0,-0.5,0.0,0.5,1.0]:
				var angles:=parent.rotation+amplitude*Vector3(ax,ay,az)
				var pose:=Transform3D(Basis.from_euler(angles),parent.position)
				bound=bound.merge(pose*local)
	var radius:=Vector3(maxf(absf(local.position.x),absf(local.end.x)),maxf(absf(local.position.y),absf(local.end.y)),maxf(absf(local.position.z),absf(local.end.z))).length()
	var rotational_pad:=radius*(amplitude.x+amplitude.y+amplitude.z)*0.25
	var motion:=Vector3(0.10,0.53 if relief else 0.32,0.12)+Vector3.ONE*(rotational_pad+0.07)
	return AABB(bound.position-motion,bound.size+motion*2.0)

func shift_loose_prop(entries: Array,offset: Vector3) -> void:
	var parent: Node3D=entries[0][0]
	if parent==lower:
		for record in entries:
			var tr: Transform3D=record[1][0]
			tr.origin+=offset
			record[1][0]=tr
	else:
		parent.position+=offset
		var index:=floating.find(parent)
		if index>=0: floating_origins[index]=parent.position

func shrink_loose_prop(entries: Array,factor: float) -> void:
	var parent: Node3D=entries[0][0]
	var origin:=loose_prop_bounds(entries).get_center() if parent==lower else Vector3.ZERO
	# Scale actual batched parts, not the animated pivot's scale; advance()
	# continues to use its original, independent translation and rotation.
	for record in entries:
		var tr: Transform3D=record[1][0]
		tr.origin=origin+(tr.origin-origin)*factor
		tr.basis=tr.basis.scaled(Vector3.ONE*factor)
		record[1][0]=tr

func resolve_loose_props() -> void:
	# At low/medium height the free corridor is between x=2.4 (walkway)
	# and x=5.59 (the closest face of the carved wall arches).
	const INNER:=2.65
	const OUTER:=5.48
	var occupied: Array[AABB]=[]
	# Reserve the resting volumes of the two heavy puzzle slabs as well.
	for i in range(block_starts.size()):
		var p:=block_starts[i]
		var extent:=Vector3(2.9,1.5,GAP_LENGTH[i]*0.5+0.8)
		occupied.append(AABB(p-extent,extent*2.0))
	for entries in loose_groups:
		var bound:=loose_prop_bounds(entries)
		var side: float=-1.0 if bound.get_center().x<0.0 else 1.0
		# Rare wide props are reduced only enough to remain in the air lane.
		for attempt in range(8):
			if bound.size.x<=OUTER-INNER: break
			shrink_loose_prop(entries,0.90)
			bound=loose_prop_bounds(entries)
		var cx:=clampf(absf(bound.get_center().x),INNER+bound.size.x*0.5,OUTER-bound.size.x*0.5)
		var dx:=side*cx-bound.get_center().x
		var best:=Vector3(dx,0,0)
		var best_score:=INF
		for y in [0.0,-0.65,0.65,-1.3,1.3,-1.95,1.95,-2.6,2.6,-3.25,3.25,-4.0,4.0,-5.0,5.0,-6.0,6.0,-7.0,7.0,-8.0,8.0]:
			for z in [0.0,-0.55,0.55,-1.1,1.1,-1.65,1.65,-2.2,2.2,-2.75,2.75,-3.3,3.3,-3.85,3.85]:
				var shift:=Vector3(dx,y,z)
				var trial:=AABB(bound.position+shift,bound.size)
				var clear:=true
				for existing in occupied:
					if trial.intersects(existing):
						clear=false
						break
				var score:=absf(y)*1.6+absf(z)
				if clear and score<best_score:
					best=shift
					best_score=score
		# The lane is open vertically; fall back to the empty lower abyss
		# rather than accepting an intersection in a crowded bay.
		if is_inf(best_score):
			best=Vector3(dx,-9.0,0)
			while true:
				var trial:=AABB(bound.position+best,bound.size)
				var clear:=true
				for existing in occupied:
					if trial.intersects(existing):
						clear=false
						break
				if clear: break
				best.y-=1.0
		shift_loose_prop(entries,best)
		var placed:=loose_prop_bounds(entries)
		occupied.append(placed)
		loose_clearance_bounds.append(placed)
	loose_groups.clear()

func build_lower() -> void:
	path_segment(lower,3.0,-10.0,4.8,false)
	path_segment(lower,-15.0,-26.0,4.8,false)
	path_segment(lower,-32.0,-46.0,4.8,false)
	path_segment(lower,-46.0,-56.0,8.0,false)
	lower_colliders.append(collision(Vector3(0,1,3.0),Vector3(5.2,4,0.30),2))
	lower_colliders.append(collision(Vector3(0,1,-56.0),Vector3(8.3,4,0.30),2))
	# The fractured abyss: ancient masonry with missing roof bays, exposed sky and suspended debris.
	var rng:=RandomNumberGenerator.new()
	rng.seed=48271
	for i in range(7):
		var z:=2.0-float(i)*6.5
		for side in [-1.0,1.0]:
			var p:=Vector3(side*7.2,-1.8,z)
			var broken:=((i+(1 if side>0 else 0))%3==1)
			for k in range(4):
				if broken and k>=2: continue
				add_piece(lower,p+Vector3(side*2.7,0.4+float(k)*3.15,0),Vector3(4.9,3.10,5.82),DARK_BLACK.lerp(DARK,0.14*float(k)))
			pillar(lower,p,6.9 if broken else 12.0,2.0,false)
			inward_relief(p,side,6.9 if broken else 12.0,i)
			if broken:
				# The torn-off upper shaft remains suspended over its broken capital.
				var shaft:=Node3D.new()
				lower.add_child(shaft)
				shaft.position=Vector3(side*4.05,6.65,z+0.45)
				shaft.rotation=Vector3(0.17,-side*PI*0.5,side*0.31)
				floating.append(shaft)
				floating_origins.append(shaft.position)
				floating_rotations.append(shaft.rotation)
				begin_loose_prop()
				relic_fragment(shaft,0.95,0)
				end_loose_prop()
				debris(lower,Vector3(side*5.0,10.3,z-0.65),Vector3(4.7,1.2,3.0),Vector3(0.14,0.12,side*0.23),DARK_BLACK)
			else:
				add_piece(lower,p+Vector3(side*1.2,11.2,0),Vector3(5.2,0.82,5.0),DARK_EDGE)
				debris(lower,Vector3(side*5.1,10.5,z),Vector3(5.7,1.25,5.5),Vector3(0.045*side,0.04,0.08),DARK_BLACK)
			for j in range(3):
				var pos:=Vector3(side*rng.randf_range(3.45,5.3),rng.randf_range(-1.2,1.2),z+rng.randf_range(-2.5,2.5))
				var size:=Vector3(rng.randf_range(0.55,1.45),rng.randf_range(0.6,1.7),rng.randf_range(0.5,1.4))
				var rotation:=Vector3(rng.randf_range(-0.8,0.8),rng.randf_range(-PI,PI),rng.randf_range(-0.8,0.8))
				begin_loose_prop()
				if j<2:
					carved_rubble(pos,size,side,j+i,rotation.z)
				else:
					debris(lower,pos,size*0.66,rotation)
				end_loose_prop()
			if i%2==0 and side==(-1.0 if i%4==0 else 1.0):
				illuminate(lower,Vector3(side*3.8,3.0,z),Color("#baa07b"),0.75,6.5)
	# A few asymmetric ruined galleries, instead of identical repeating bays.
	for i in range(4):
		shattered_side_arch(-1.25-float(i)*9.5,-1.0 if i%2==0 else 1.0,i)
	for i in range(2):
		var z:=GAP_Z[i]
		var length:=GAP_LENGTH[i]
		var side:=-1.0 if i==0 else 1.0
		var block:=Node3D.new()
		lower.add_child(block)
		block.position=Vector3(side*4.25,3.1,z)
		block.rotation=Vector3(0.25,side*0.22,side*0.19)
		blocks.append(block)
		block_starts.append(block.position)
		block_angles.append(block.rotation)
		add_piece(block,Vector3(0,-0.025,0),Vector3(4.8,0.87,length),DARK_EDGE)
		add_piece(block,Vector3(0,-0.63,0),Vector3(3.9,0.42,length-0.55),DARK_BLACK)
		add_piece(block,Vector3(0,0.415,0),Vector3(4.7,0.09,length-0.1),DARK,0.34,Basis.IDENTITY,7)
		ring(block,Vector3(0,0.49,0),1.45,0.075,true)
		dark_rune(block,Vector3(0,0.49,0),1.2,true)
		for s in [-1.0,1.0]:
			gold(block,Vector3(s*2.15,0.49,0),Vector3(0.07,0.025,length-0.3))
			for j in range(3):
				gold(block,Vector3(s*2.41,-0.11,(float(j)-1.0)*1.1),Vector3(0.046,0.19,0.19),Basis(Vector3.RIGHT,PI*0.25))
		var slab:=collision(Vector3(0,-0.46,z),Vector3(4.8,0.92,length),1,true)
		block_colliders.append(slab)
		lower_colliders.append(slab)
		var barrier:=collision(Vector3(0,1.0,z+length*0.5),Vector3(5.1,4,0.24),2)
		gap_barriers.append(barrier)
		lower_colliders.append(barrier)
		dark_rune(lower,Vector3(0,0.025,z+length*0.5+2.25),1.12,true)
	# Ruined city around the open altar, with suspended fragments.
	for i in range(6):
		for side in [-1.0,1.0]:
			var p:=Vector3(side*(11.0+float(i%3)*5.0),-3.8-float(i%2)*2.0,-48.0-float(i)*10.5)
			temple(lower,p,9.0+float(i%2)*2.0,8.5+float(i%3)*2.0,8.0,false,i)
	for i in range(18):
		var f:=Node3D.new()
		lower.add_child(f)
		var side:=-1.0 if i%2==0 else 1.0
		var z:=-4.5-float(i)*4.3
		# Keep the whole animated silhouette in free air, not inside the
		# column rows at x=+/-7.2 or the outer buildings near the sanctuary.
		if z>-42.0:
			f.position=Vector3(side*4.15,2.4+float(i%3)*1.65,z)
		elif z>-59.0:
			f.position=Vector3(side*4.55,8.7+float(i%2)*0.65,z)
		else:
			f.position=Vector3(side*(9.5+float(i%2)*2.1),16.7+float(i%2)*1.2,z)
		f.rotation=Vector3(0.12*float(i%3),-side*PI*0.5+0.22*float(i%3),0.18*side)
		floating.append(f)
		floating_origins.append(f.position)
		floating_rotations.append(f.rotation)
		var scale_factor:=0.72+float(i%3)*0.10 if z>-59.0 else 1.0+float(i%3)*0.18
		if z>-42.0: begin_loose_prop()
		if i%4!=3:
			relic_fragment(f,scale_factor,i)
		else:
			debris(f,Vector3.ZERO,Vector3(1.5,1.8,1.25)*scale_factor,Vector3.ZERO)
		if i%4==3:
			debris(f,Vector3(1.29,-0.95,0.12)*scale_factor,Vector3(0.68,0.78,0.65)*scale_factor,Vector3(0.21,0.55,0.12),DARK_BLACK)
		if z>-42.0: end_loose_prop()
	# Adjust complete props, including the full envelope of their drift.
	resolve_loose_props()
	altar=Node3D.new()
	lower.add_child(altar)
	altar.position=Vector3(0,0,PLAZA_Z)
	ring(altar,Vector3(0,0.025,0),2.7,0.075,true)
	dark_rune(altar,Vector3(0,0.025,0),2.43,true)
	for i in range(31):
		if i in [4,5,16,24]: continue
		var a:=TAU*(float(i)+0.5)/31.0
		var pos:=Vector3(cos(a)*3.7,5.6+sin(a)*3.7,-4.2)
		debris(altar,pos,Vector3(0.96,0.82,0.82),Vector3(0.04*sin(a),0,a-PI*0.5),DARK_EDGE)
	dark_rune(altar,Vector3(0,5.6,-3.72),3.37,false)
	illuminate(lower,Vector3(0,4.4,PLAZA_Z-3.0),Color("#c8a16c"),1.3,11.0)

func puzzle_marker(parent: Node3D,p: Vector3,size: Vector3,color: Color,energy: float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.75
	mat.emission_enabled=true
	mat.emission=color
	mat.emission_energy_multiplier=energy
	var cube:=BoxMesh.new()
	cube.size=size
	var mesh:=MeshInstance3D.new()
	mesh.mesh=cube
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override=mat
	parent.add_child(mesh)
	mesh.position=p
	mesh.rotation.z=PI*0.25
	return mat

func build_gravity_puzzle() -> void:
	# A single astronomical lock. The moving diamond must match its fixed
	# amber socket. Outer, middle and inner are engaged one at a time.
	puzzle=Node3D.new()
	lower.add_child(puzzle)
	puzzle.position=PUZZLE_CENTER
	puzzle.scale=Vector3.ONE*PUZZLE_SCALE
	for i in range(3):
		var r:=2.12-float(i)*0.65
		var wheel:=Node3D.new()
		puzzle.add_child(wheel)
		wheel.position.z=-float(i)*0.12
		puzzle_rings.append(wheel)
		var n:=maxi(12,int(TAU*r/0.55))
		for j in range(n):
			var a:=TAU*(float(j)+0.5)/float(n)
			var pos:=Vector3(cos(a)*r,sin(a)*r,0)
			add_piece(wheel,pos,Vector3(TAU*r/float(n)*0.94,0.26,0.38),DARK_EDGE,0.30,Basis(Vector3.BACK,a-PI*0.5))
			if j%3==0:
				gold(wheel,pos+Vector3(0,0,0.21),Vector3(0.11,0.09,0.035),Basis(Vector3.BACK,a-PI*0.5))
		# Rotating pearl-gold diamond, fixed hollow gold socket at target.
		var marker:=puzzle_marker(wheel,Vector3(0,r,0.26),Vector3(0.29,0.29,0.12),Color("#d4b174"),0.85 if i==0 else 0.08)
		puzzle_markers.append(marker)
		var a:=PI*0.5+float(PUZZLE_TARGETS[i])*PI*0.5
		var socket:=Vector3(cos(a)*r,sin(a)*r,0.40-float(i)*0.12)
		var radial:=Vector3(cos(a),sin(a),0)
		# Four separate bars make an empty socket, leaving the moving gem visible.
		for j in range(4):
			var angle:=PI*0.25+float(j)*PI*0.5
			var at:=socket+Vector3(cos(angle),sin(angle),0)*0.28
			gold(puzzle,at,Vector3(0.42,0.075,0.08),Basis(Vector3.BACK,angle+PI*0.5))
		puzzle_marker(puzzle,socket+radial*0.36,Vector3(0.10,0.10,0.08),Color("#c59254"),0.58)
	# The greater engine lies below the city beyond the next gap, with its
	# individual stone segments displaced. Its finished ring never blocks the walk.
	engine_root=Node3D.new()
	lower.add_child(engine_root)
	engine_root.position=Vector3(ENGINE_CENTER.x,-8.5,ENGINE_CENTER.z)
	engine_root.hide()
	for i in range(16):
		var a:=TAU*(float(i)+0.5)/16.0
		var radial:=Vector3(cos(a),sin(a),0)
		var piece:=Node3D.new()
		engine_root.add_child(piece)
		var end:=radial*4.05
		var start:=radial*(5.9+float(i%3)*0.55)+Vector3(0,-float(i%4)*0.55,1.3*sin(a*3.0))
		var angles:=Vector3(0.24*sin(a*3.0),0.32*cos(a*2.0),a-PI*0.5+0.25*cos(a))
		piece.position=start
		piece.rotation=angles
		engine_parts.append(piece)
		engine_starts.append(start)
		engine_ends.append(end)
		engine_angles.append(angles)
		add_piece(piece,Vector3.ZERO,Vector3(1.48,0.94,1.05),DARK_EDGE,0.0)
		add_piece(piece,Vector3(0,0,0.58),Vector3(1.37,0.66,0.18),DARK_BLACK,0.30)
		gold(piece,Vector3(0,0,0.69),Vector3(0.40,0.40,0.08),Basis(Vector3.BACK,PI*0.25))
		gold(piece,Vector3(0,0.35,0.57),Vector3(1.36,0.07,0.10))
		gold(piece,Vector3(0,-0.35,0.57),Vector3(1.36,0.07,0.10))
	for i in range(2):
		var g:=Node3D.new()
		engine_root.add_child(g)
		engine_gimbals.append(g)
		g.rotation=Vector3(0.25+float(i)*0.8,float(i)*0.6,0)
		var radius:=2.9-float(i)*0.80
		for j in range(20):
			var a:=TAU*(float(j)+0.5)/20.0
			var pos:=Vector3(cos(a)*radius,sin(a)*radius,0)
			add_piece(g,pos,Vector3(TAU*radius/20.0*0.98,0.30,0.46),DARK_EDGE,0.30,Basis(Vector3.BACK,a-PI*0.5))
			if j%2==0:
				gold(g,pos+Vector3(0,0,0.26),Vector3(0.25,0.09,0.06),Basis(Vector3.BACK,a-PI*0.5))
	var core:=MeshInstance3D.new()
	engine_core=core
	var stone:=SphereMesh.new()
	stone.radius=1.02
	stone.height=2.04
	stone.radial_segments=40
	stone.rings=20
	core.mesh=stone
	core.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	engine_core_mat=ShaderMaterial.new()
	engine_core_mat.shader=Shader.new()
	engine_core_mat.shader.code="""shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float charge=0.0;
uniform float daylight=0.0;
void fragment(){
	// A uniform solar disk, not textured molten stone. The glow alone breathes.
	float light_up=smoothstep(0.0,0.78,charge);
	vec3 solar=mix(vec3(1.0,0.96,0.56),vec3(1.0,0.99,0.85),daylight);
	ALBEDO=mix(vec3(0.15,0.105,0.065),solar,light_up);
	EMISSION=solar*light_up*mix(0.45,1.9,daylight);
}"""
	core.material_override=engine_core_mat
	engine_root.add_child(core)
	engine_halo=MeshInstance3D.new()
	engine_halo.name="HeartRadiance"
	var halo_quad:=QuadMesh.new()
	halo_quad.size=Vector2(5.8,5.8)
	engine_halo.mesh=halo_quad
	engine_halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	engine_halo_mat=ShaderMaterial.new()
	engine_halo_mat.shader=Shader.new()
	engine_halo_mat.shader.code="""shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float charge=0.0;
uniform float daylight=0.0;
void vertex(){
	vec4 center=VIEW_MATRIX*MODEL_MATRIX[3];
	POSITION=PROJECTION_MATRIX*(center+vec4(VERTEX.xy*mix(1.0,3.2,daylight),0.0,0.0));
}
void fragment(){
	float r=length(UV*2.0-1.0);
	float aura=exp(-r*r*7.4)*(1.0-smoothstep(0.72,1.0,r));
	vec3 tint=mix(vec3(1.0,0.91,0.50),vec3(0.90,0.47,0.11),r);
	tint=mix(tint,mix(vec3(1.0,0.99,0.91),vec3(1.0,0.78,0.32),r),daylight);
	ALBEDO=tint;
	ALPHA=aura*charge*mix(0.46,0.93,daylight);
}"""
	engine_halo.material_override=engine_halo_mat
	engine_halo.extra_cull_margin=12.0
	engine_root.add_child(engine_halo)
	engine_halo.hide()

	engine_light=OmniLight3D.new()
	engine_root.add_child(engine_light)
	engine_light.light_color=Color("#f2bb70")
	engine_light.light_energy=0.0
	engine_light.omni_range=8.0

func build_abyss_mist(mineral_map: Texture2D) -> void:
	abyss_mist=Node3D.new()
	abyss_mist.name="LowAbyssMist"
	lower.add_child(abyss_mist)
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D mist_texture: filter_linear_mipmap, repeat_enable;
uniform float mist_strength=1.0;
void fragment() {
	vec2 p=UV*2.0-1.0;
	float edge=(1.0-smoothstep(0.48,1.0,abs(p.x)))*(1.0-smoothstep(0.15,1.0,abs(p.y)));
	float cloud=texture(mist_texture,UV*vec2(1.25,0.8)+vec2(TIME*0.009,TIME*0.003)).r;
	float drift=smoothstep(0.23,0.80,cloud);
	ALBEDO=mix(vec3(0.065,0.10,0.18),vec3(0.17,0.26,0.37),drift);
	ALPHA=edge*drift*0.42*mist_strength;
}"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("mist_texture",mineral_map)
	abyss_mist_mat=mat
	for i in range(7):
		var side:=-1.0 if i%2==0 else 1.0
		var mist:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(22.0,7.5) if i<6 else Vector2(32.0,8.0)
		mist.mesh=quad
		mist.material_override=mat
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		abyss_mist.add_child(mist)
		mist.position=Vector3(side*(7.0+float(i%3)*1.8),-4.6-float(i%2)*1.2,-7.0-float(i)*9.0) if i<6 else Vector3(0,-5.8,-65.0)
		mist.rotation_degrees=Vector3(-66.0,side*8.0,0.0)

func build_abyss_dressing() -> void:
	# Decorative only: bounded batches under the lower world, no colliders,
	# extra lights or shadow passes. Gaps preserve the altar's sightline.
	abyss_dressing=Node3D.new()
	abyss_dressing.name="DarkWorldDressing"
	lower.add_child(abyss_dressing)
	var rng:=RandomNumberGenerator.new()
	rng.seed=79107
	# Reuse Chapter I's actual monumental city generator and mesh library.
	var vista:=DarkVista.new()
	vista.name="AncientAbyssCity"
	# Distant masonry must not sample moving shadows or subpixel seams.
	vista.vista_mat=ShaderMaterial.new()
	vista.vista_mat.shader=Shader.new()
	vista.vista_mat.shader.code=ruin_mat.shader.code.replace("cull_back, diffuse_burley;", "cull_back, diffuse_burley, shadows_disabled;").replace("rows.x+=mod(floor(rows.y),2.0)*0.5;", "vec2 footprint=max(fwidth(rows),vec2(0.001));\n\t\t\trows.x+=mod(floor(rows.y),2.0)*0.5;").replace("vec2 aa=max(fwidth(rows),vec2(0.001));", "vec2 aa=footprint;").replace("smoothstep(0.12,0.32,max(aa.x,aa.y))", "smoothstep(0.035,0.14,max(aa.x,aa.y))").replace("ao*=1.0-crack*0.53;", "ao*=1.0-crack*0.53*(1.0-smoothstep(0.018,0.075,length(fwidth(p))));")
	vista.vista_mat.set_shader_parameter("mineral_map",ruin_mat.get_shader_parameter("mineral_map"))
	abyss_dressing.add_child(vista)

	var mote:=ArrayMesh.new()
	var vertices:=PackedVector3Array([Vector3(-0.54,-0.31,0),Vector3(0.4,0.12,0),Vector3(-0.12,0.47,0),Vector3(0.02,-0.35,-0.37),Vector3(0.02,0.13,0.33)])
	var faces:=PackedInt32Array([0,1,2,0,2,3,2,1,3,1,0,3,0,4,1,0,2,4,2,1,4])
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=faces
	mote.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var dust_mat:=ShaderMaterial.new()
	dust_mat.shader=DUST_SHADER
	for zone in range(3):
		var parts: Array[Transform3D]=[]
		var tints: Array[Color]=[]
		for i in range(32):
			var side:=-1.0 if i%2==0 else 1.0
			var p:=Vector3(side*rng.randf_range(1.8,4.6),rng.randf_range(0.8,5.8),-float(zone)*18.0-rng.randf_range(-2,18))
			var size:=rng.randf_range(0.035,0.075) if i%4!=0 else rng.randf_range(0.075,0.11)
			var rot:=Basis.from_euler(Vector3(rng.randf()*TAU,rng.randf()*TAU,rng.randf()*TAU))
			parts.append(Transform3D(rot.scaled_local(Vector3(size,size*0.75,size)),p))
			tints.append(Color("#384555").lerp(Color("#747d85"),rng.randf()))
		add_abyss_batch("StoneDust%d" % zone,mote,dust_mat,parts,tints,true,rng)

func add_abyss_batch(label: String,mesh: Mesh,mat: Material,parts: Array[Transform3D],tints: Array[Color],animated: bool=false,rng: RandomNumberGenerator=null) -> void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=animated
	mm.mesh=mesh
	mm.instance_count=parts.size()
	for i in range(parts.size()):
		mm.set_instance_transform(i,parts[i])
		mm.set_instance_color(i,tints[i])
		if animated: mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0,1))
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=mm
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if animated: node.extra_cull_margin=0.5
	abyss_dressing.add_child(node)

func wake_wave(local_z: float,strength: float=1.0,direction: float=-1.0) -> void:
	wake_origin=global_position.z+local_z
	wake_direction=direction
	wake_energy=strength
	wake_age=0.0
	wake_serial+=1

func update_wake(delta: float) -> void:
	var target:=4.0
	if stage>=2: target=PLAZA_Z-5.0
	elif stage==1: target=-15.0-float(puzzle_index)*9.0
	charge_front=move_toward(charge_front,target,delta*11.0)
	var amount:=0.0
	var z:=wake_origin
	if wake_age>=0.0:
		wake_age+=delta
		amount=wake_energy*smoothstep(0.0,0.14,wake_age)*(1.0-smoothstep(2.25,3.4,wake_age))
		z=wake_origin+wake_direction*wake_age*14.0
		if wake_age>=3.4: wake_age=-1.0
	var seal:=0.0
	if active==2 and not flipped:
		seal=smoothstep(0.0,1.45,age)*(1.0-smoothstep(3.1,5.6,age))
	for mat in [ruin_mat,floor_mat,fragment_mat]:
		mat.set_shader_parameter("wake_z",z)
		mat.set_shader_parameter("wake_amount",amount)
		mat.set_shader_parameter("charge_limit",global_position.z+charge_front)
		mat.set_shader_parameter("night_amount",night_amount)
		mat.set_shader_parameter("sanctuary_glow",seal)
		mat.set_shader_parameter("sanctuary_z",global_position.z+PLAZA_Z)
	var relic_charge:=night_amount*(0.13+float(puzzle_index)*0.19)
	distant_relic_mat.set_shader_parameter("relic_charge",relic_charge)
	for i in range(dark_lamps.size()):
		var lamp:=dark_lamps[i]
		var charge:=smoothstep(charge_front-3.0,charge_front+3.0,lamp.position.z)
		var pulse:=amount*(1.0-smoothstep(0.5,5.5,abs(lamp.global_position.z-z)))
		var warm:=clampf(charge+pulse+seal*0.6,0.0,1.0)
		lamp.light_color=Color("#829bbd").lerp(lamp_base_color[i],warm)
		lamp.light_energy=lamp_base_energy[i]*(0.78+0.32*warm)*night_amount

func set_core_charge(charge: float) -> void:
	# The same lit heart survives the inversion and becomes the only sun.
	var daylight:=1.0-night_amount
	var level:=clampf(charge,0.0,1.0)
	engine_core_mat.set_shader_parameter("charge",level)
	engine_core_mat.set_shader_parameter("daylight",daylight)
	engine_halo_mat.set_shader_parameter("charge",level*lerpf(0.90+0.10*sin(elapsed*1.25),0.98,daylight))
	engine_halo_mat.set_shader_parameter("daylight",daylight)
	engine_halo.visible=level>0.01

func update_solar_pose() -> void:
	# Interpolate in chapter space so the mechanism rises independently of
	# the rotating masonry. Convert back to the original parent; no clone.
	var daylight:=1.0-night_amount
	var drift:=Vector3(0.12*sin(engine_elapsed*0.22),0.28*sin(engine_elapsed*0.32),0)
	var dark_pos: Vector3=(web_flip_lower if web_flip_active else lower).to_global(ENGINE_REST+drift)
	var solar_pos:=to_global(SOLAR_REST+drift*0.15)
	engine_root.global_position=dark_pos.lerp(solar_pos,daylight)
	engine_root.scale=Vector3.ONE*lerpf(1.0,1.42,daylight)
	engine_core.scale=Vector3.ONE*lerpf(1.0,1.32,daylight)

func puzzle_available() -> bool:
	return stage==1 and puzzle_index<3

func awakening() -> bool:
	return active==4

func seat_block(i: int) -> void:
	blocks[i].position=Vector3(0,-0.46,GAP_Z[i])
	blocks[i].rotation=Vector3.ZERO
	block_colliders[i].set_deferred("disabled",false)
	gap_barriers[i].set_deferred("disabled",true)
	for side in [-1.0,1.0]:
		lower_colliders.append(collision(Vector3(side*2.4,1,GAP_Z[i]),Vector3(0.25,4,GAP_LENGTH[i]),2))
	stage+=1
	wake_wave(GAP_Z[i]+1.0,0.92 if i==0 else 1.25)
	active=-1

func animate_awakening() -> void:
	# First the ancient mass rises, then the pieces fold inward sequentially.
	# At the climax the core lights, the gimbals begin orbiting and the bridge seats.
	engine_root.show()
	var rise:=smoothstep(0.65,5.0,age)
	var retreat:=smoothstep(6.55,AWAKEN_TIME,age)
	engine_root.position=Vector3(ENGINE_CENTER.x,lerpf(-8.5,ENGINE_CENTER.y,rise),ENGINE_CENTER.z).lerp(ENGINE_REST,retreat)
	engine_root.rotation.y=0.38*retreat
	for i in range(engine_parts.size()):
		var delay:=float(i%4)*0.22
		var t:=smoothstep(2.0+delay,5.45+delay,age)
		engine_parts[i].position=engine_starts[i].lerp(engine_ends[i],t)
		var a:=TAU*(float(i)+0.5)/16.0
		engine_parts[i].rotation=engine_angles[i].lerp(Vector3(0,0,a-PI*0.5),t)
	var light_up:=smoothstep(5.0,6.5,age)
	set_core_charge(light_up)
	if age>=5.35 and not core_wave_sent:
		core_wave_sent=true
		wake_wave(ENGINE_CENTER.z,1.3,1.0)
	engine_light.light_energy=0.0 if web_profile else light_up*1.4*(1.0-retreat*0.65)
	# The small control seal folds into the distant heart during assembly.
	var join:=smoothstep(0.0,5.5,age)
	puzzle.position=PUZZLE_CENTER.lerp(ENGINE_CENTER,join)
	puzzle.scale=Vector3.ONE*lerpf(PUZZLE_SCALE,0.035,smoothstep(2.6,5.55,age))
	if age>=5.55: puzzle.hide()
	for i in range(engine_gimbals.size()):
		var speed:=maxf(0.0,age-4.5)*0.16
		engine_gimbals[i].rotation=Vector3(0.25+float(i)*0.8+speed,float(i)*0.6-speed*0.8,speed*0.45)
	var t:=smoothstep(5.2,8.55,age)
	blocks[1].position=block_starts[1].lerp(Vector3(0,-0.46,GAP_Z[1]),t)+Vector3.UP*(sin(t*PI)*1.15)
	blocks[1].rotation=block_angles[1].lerp(Vector3.ZERO,t)
	if age>=AWAKEN_TIME:
		engine_awake=true
		seat_block(1)
		update_web_shot_budget()

# Water falls toward the foundation in each city's local gravity. The
# same animated strips therefore appear to run upward before the inversion.
func water_stream(parent: Node3D,p: Vector3,height: float,width: float,mat: ShaderMaterial) -> void:
	if web_water_disabled(): return
	for a in [0.0,PI*0.5]:
		var quad:=QuadMesh.new()
		quad.size=Vector2(width,height)
		var mesh:=MeshInstance3D.new()
		mesh.mesh=quad
		mesh.material_override=mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mesh)
		mesh.position=p
		mesh.rotation.y=a

func terrace_collision(p: Vector3,size: Vector3,layer: int=1,angle: float=0.0) -> CollisionShape3D:
	var shape:=collision(p,size,layer,true)
	(shape.get_parent() as StaticBody3D).rotation.z=angle
	upper_colliders.append(shape)
	terrace_colliders.append(shape)
	return shape

func terrace_rail(a: Vector3,b: Vector3) -> void:
	var mid:=(a+b)*0.5
	var along:=(b-a)
	var length:=along.length()
	var rot:=Basis(Vector3.UP,-atan2(along.z,along.x))
	add_piece(light_terraces,mid+Vector3.UP*0.13,Vector3(length,0.26,0.20),PALE,0.30,rot)
	gold(light_terraces,mid+Vector3.UP*0.275,Vector3(length,0.04,0.12),rot)
	# Carved balustrade posts make the edge readable without blocking the view.
	for j in range(int(floor(length/1.9))):
		var p:=a.lerp(b,(float(j)+0.5)/maxf(1.0,floor(length/1.9)))
		add_piece(light_terraces,p+Vector3.UP*0.45,Vector3(0.19,0.63,0.19),IVORY,0.35)
		gold(light_terraces,p+Vector3.UP*0.79,Vector3(0.23,0.055,0.23))
		if p.x<0.0 and j%3==1: garden_lantern_sites.append(p+Vector3.UP*0.8175)
	# Safety rails are deliberately independent of the camera's floor mask.
	var span:=Vector3(length,4.0,0.20) if absf(along.x)>absf(along.z) else Vector3(0.20,4.0,length)
	terrace_collision(mid+Vector3.UP*1.0,span,2)

func build_terrace_stairs(side: float,z: float,edge: float) -> void:
	var run:=TERRACE_INNER-edge
	var width:=2.0*TERRACE_HALF_GATE
	var steps:=6
	var tread:=run/float(steps)
	var drop:=-TERRACE_Y/float(steps)
	for i in range(steps):
		var y:=-drop*(float(i)+0.5)
		var x:=side*(edge+(float(i)+0.5)*tread)
		# One solid tread. The old cap and main body shared exactly the
		# same Y plane, producing z-fighting across all four staircases.
		# Rotate the left stones so the shader-engraved nosing faces downhill.
		var facing:=Basis.IDENTITY if side>0.0 else Basis(Vector3.UP,PI)
		add_piece(light_terraces,Vector3(x,y-0.31,z),Vector3(tread-0.012,0.62,width),IVORY.lerp(PALE,0.22+float(i%3)*0.07),0.68,facing)
	# The walking surface is a continuous slope beneath the visual treads:
	# CharacterBody3D walks both ways without step-climbing or jump input.
	var a:=atan(TERRACE_Y/(side*run))
	var normal:=Basis(Vector3.BACK,a)*Vector3.UP
	var mid:=Vector3(side*(edge+TERRACE_INNER)*0.5,TERRACE_Y*0.5,z)-normal*0.15
	terrace_collision(mid,Vector3(sqrt(run*run+TERRACE_Y*TERRACE_Y),0.30,width),1,a)
	for border in [-1.0,1.0]:
		var side_z: float=z+border*(TERRACE_HALF_GATE-0.05)
		var rail_mid:=Vector3(side*(edge+TERRACE_INNER)*0.5,TERRACE_Y*0.5+0.27,side_z)
		var rot:=Basis(Vector3.BACK,a)
		var length:=sqrt(run*run+TERRACE_Y*TERRACE_Y)
		add_piece(light_terraces,rail_mid,Vector3(length,0.26,0.18),PALE,0.30,rot)
		gold(light_terraces,rail_mid+Vector3.UP*0.145,Vector3(length,0.045,0.09),rot)
		terrace_collision(Vector3(rail_mid.x,0.75,side_z),Vector3(run,4.0,0.20),2)

func build_light_terraces() -> void:
	var width:=TERRACE_OUTER-TERRACE_INNER
	var length:=TERRACE_FRONT-TERRACE_BACK
	var zmid:=(TERRACE_FRONT+TERRACE_BACK)*0.5
	var y:=TERRACE_Y
	for side in [-1.0,1.0]:
		var xmid: float=side*(TERRACE_INNER+TERRACE_OUTER)*0.5
		# Solid floating foundations, layered cornices and actual tiled floors.
		for tier in range(3):
			var inset:=float(tier)*0.54
			add_piece(light_terraces,Vector3(xmid,y-0.43-float(tier)*0.68,zmid),Vector3(width-inset,0.68,length-inset),IVORY,0.0)
		for i in range(14):
			for j in range(5):
				var t:=IVORY.lerp(PALE,float((i*7+j*3)%5)*0.08)
				var x: float=side*(TERRACE_INNER+(float(j)+0.5)*width/5.0)
				var z:=TERRACE_FRONT-(float(i)+0.5)*length/14.0
				add_piece(light_terraces,Vector3(x,y-0.045,z),Vector3(width/5.0-0.016,0.09,length/14.0-0.016),t,0.44 if j in [1,2,3] else 0.54,Basis.IDENTITY,10)
		terrace_collision(Vector3(xmid,y-0.50,zmid),Vector3(width,1.0,length))
		var inner: float=side*TERRACE_INNER
		var outer: float=side*TERRACE_OUTER
		terrace_rail(Vector3(outer,y,TERRACE_FRONT),Vector3(outer,y,TERRACE_BACK))
		for z in [TERRACE_FRONT,TERRACE_BACK]:
			terrace_rail(Vector3(inner,y,z),Vector3(outer,y,z))
		for span in terrace_rail_spans(TERRACE_FRONT,TERRACE_BACK):
			terrace_rail(Vector3(inner,y,span.x),Vector3(inner,y,span.y))
		for i in range(TERRACE_OPENINGS.size()):
			build_terrace_stairs(side,TERRACE_OPENINGS[i],4.0 if i==0 else 3.6)
		# Small inlaid central medallion reserves the garden/observatory focus.
		var focal:=Vector3(xmid,y+0.024,-60.0)
		# The fountain garden supplies its own full-width animated runic
		# bands; keep the opposite terrace's original static circles.
		if side>0.0:
			ring(light_terraces,focal,2.7,0.065,true)
			ring(light_terraces,focal,2.42,0.035,true)
		for j in range(8):
			var a:=TAU*float(j)/8.0
			gold(light_terraces,focal+Vector3(cos(a)*2.56,0,sin(a)*2.56),Vector3(0.16,0.025,0.16),Basis(Vector3.UP,a+PI*0.25))

# A shared, transparent animated water material for all cliff edges.
func make_cascade_material() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment(){
	float x=UV.x;
	float y=UV.y;
	float stripe=0.5+0.5*sin(x*27.0+sin(x*11.0)*2.0+sin(y*12.0-TIME*1.9)*0.5);
	float fine=0.5+0.5*sin(x*78.0+sin(x*22.0)*2.0);
	float flow=0.5+0.5*sin(y*70.0-TIME*8.0+sin(x*18.0)*2.0);
	float foam=exp(-y*22.0);
	float fade=1.0-smoothstep(0.65,1.0,y);
	ALBEDO=mix(vec3(0.14,0.55,0.69),vec3(0.83,0.98,1.0),stripe*0.65+flow*0.22+foam*0.12);
	ALPHA=fade*(0.10+0.16*stripe+0.10*fine*flow+foam*0.16);
}"""
	if web_profile:
		# Large translucent waterfalls cover half the viewport during the
		# reveal. Preserve their layers, color and motion with fewer per-pixel
		# transcendental operations; the shape and native shader are unchanged.
		mat.shader.code=mat.shader.code.replace("sin(x*27.0+sin(x*11.0)*2.0+sin(y*12.0-TIME*1.9)*0.5)","sin(x*36.0+y*5.0-TIME*1.9)").replace("sin(x*78.0+sin(x*22.0)*2.0)","sin(x*78.0)").replace("sin(y*70.0-TIME*8.0+sin(x*18.0)*2.0)","sin(y*70.0-TIME*8.0+x*18.0)").replace("exp(-y*22.0)","1.0-smoothstep(0.0,0.16,y)")
	return mat

func day_detail(parent: Node3D,label: String) -> Node3D:
	var detail:=Node3D.new()
	detail.name=label
	parent.add_child(detail)
	day_detail_roots.append(detail)
	return detail

func append_curtain(st: SurfaceTool,corners: Array[Vector3],height: float,closed: bool) -> void:
	var u:=0.0
	for i in range(corners.size() if closed else corners.size()-1):
		var a:=corners[i]
		var b:=corners[(i+1)%corners.size()]
		var next_u:=u+a.distance_to(b)
		var c:=b-Vector3.UP*height
		var d:=a-Vector3.UP*height
		var verts: Array[Vector3]=[a,b,c,a,c,d]
		var uv: Array[Vector2]=[Vector2(u,0),Vector2(next_u,0),Vector2(next_u,1),Vector2(u,0),Vector2(next_u,1),Vector2(u,1)]
		for j in range(6):
			st.set_uv(uv[j])
			st.add_vertex(verts[j])
		u=next_u

func finish_curtain(parent: Node3D,st: SurfaceTool) -> void:
	if web_water_disabled(): return
	st.generate_normals()
	var sheet:=MeshInstance3D.new()
	sheet.name="EdgeCascade"
	sheet.mesh=st.commit()
	sheet.material_override=cascade_material
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sheet)

func water_curtain(parent: Node3D,corners: Array[Vector3],height: float,closed: bool) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	append_curtain(st,corners,height,closed)
	finish_curtain(parent,st)

func trim_rectangle(parent: Node3D,p: Vector3,w: float,d: float,h: float,tint: Color,finish: float) -> void:
	for side: float in [-1.0,1.0]:
		add_piece(parent,p+Vector3(0,0,side*(d*0.5+0.025)),Vector3(w+0.10,h,0.10),tint,finish)
		add_piece(parent,p+Vector3(side*(w*0.5+0.025),0,0),Vector3(0.10,h,d-0.02),tint,finish)

# Faceted golden crystal shared by the sixteen sunlit temple crowns.
func make_temple_crystal() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(8):
		var a:=TAU*float(i)/8.0
		var b:=TAU*float(i+1)/8.0
		var top:=Vector3.UP*0.62
		var bottom:=Vector3.DOWN*0.54
		var v0:=Vector3(cos(a)*0.34,0.09,sin(a)*0.34)
		var v1:=Vector3(cos(b)*0.34,0.09,sin(b)*0.34)
		var v2:=Vector3(cos(a)*0.26,-0.14,sin(a)*0.26)
		var v3:=Vector3(cos(b)*0.26,-0.14,sin(b)*0.26)
		var faceted:=Color("#fff0b7").lerp(Color("#bd8136"),float(i%4)/4.0)
		for v in [top,v0,v1,v0,v2,v3,v0,v3,v1,bottom,v3,v2]:
			st.set_color(faceted)
			st.add_vertex(v)
	st.generate_normals()
	temple_crystal_mesh=st.commit()
	temple_crystal_material=ShaderMaterial.new()
	temple_crystal_material.shader=Shader.new()
	temple_crystal_material.shader.code="""shader_type spatial;
render_mode cull_disabled,shadows_disabled;
void vertex(){
	float phase=TIME*0.32+MODEL_MATRIX[3].x*0.08+MODEL_MATRIX[3].z*0.03;
	float c=cos(phase),s=sin(phase);
	mat2 turn=mat2(vec2(c,s),vec2(-s,c));
	VERTEX.xz=turn*VERTEX.xz;
	NORMAL.xz=turn*NORMAL.xz;
	VERTEX.y+=0.075*sin(TIME*1.3+MODEL_MATRIX[3].x*0.17);
}
void fragment(){
	ALBEDO=COLOR.rgb*vec3(0.76,0.52,0.17);
	EMISSION=vec3(1.0,0.68,0.24)*(0.30+0.12*sin(TIME*1.1));
	METALLIC=0.38; ROUGHNESS=0.30;
}"""

func temple_crystal(parent: Node3D,p: Vector3) -> void:
	var crystal:=MeshInstance3D.new()
	crystal.name="FloatingSunCrystal"
	crystal.mesh=temple_crystal_mesh
	crystal.material_override=temple_crystal_material
	crystal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crystal.position=p
	crystal.extra_cull_margin=0.18
	parent.add_child(crystal)
	temple_crystals.append(crystal)

# Continuous face inlays avoid coplanar joints and keep the arch stone intact.
func enrich_sun_arch(z: float) -> void:
	var detail:=day_detail(upper,"SolarArchInlay")
	var enamel:=Color("#3e8490")
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0,1.0]:
		for spec in [[4.39,4.44,GOLD],[4.44,4.76,enamel],[4.76,4.81,GOLD]]:
			for i in range(48):
				var a:=PI*float(i)/48.0
				var b:=PI*float(i+1)/48.0
				var points: Array[Vector3]=[
					Vector3(cos(a)*spec[0],5.1+sin(a)*spec[0],side*0.535),
					Vector3(cos(b)*spec[0],5.1+sin(b)*spec[0],side*0.535),
					Vector3(cos(b)*spec[1],5.1+sin(b)*spec[1],side*0.535),
					Vector3(cos(a)*spec[1],5.1+sin(a)*spec[1],side*0.535)]
				for k in ([0,1,2,0,2,3] if side>0.0 else [0,2,1,0,3,2]):
					st.set_normal(Vector3(0,0,side))
					st.set_color(spec[2])
					st.add_vertex(points[k])
		for i in range(11):
			var a:=PI*(float(i)+0.5)/11.0
			var pos:=Vector3(cos(a)*4.6,5.1+sin(a)*4.6,z+side*0.57)
			gold(detail,pos,Vector3(0.15,0.15,0.045),Basis(Vector3.BACK,a-PI*0.25))
	var strip:=MeshInstance3D.new()
	strip.name="ContinuousEnamelAndGold"
	strip.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.56
	mat.metallic=0.12
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	strip.material_override=mat
	strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.add_child(strip)
	strip.position.z=z

func enrich_sun_temple(parent: Node3D,p: Vector3,w: float,h: float,d: float) -> void:
	var detail:=day_detail(parent,"SolarTempleDetails")
	var enamel:=Color("#3e8490")
	for side: float in [-1.0,1.0]:
		for j in range(3):
			var c:=p+Vector3(w*side*0.36,0.7,(float(j)-1.0)*d*0.33)
			trim_rectangle(detail,c+Vector3.UP*0.83,1.15*1.55,1.15*1.55,0.10,GOLD,0.84)
			trim_rectangle(detail,c+Vector3.UP*(h-0.17),1.15*1.45,1.15*1.45,0.13,GOLD,0.85)
			for k in range(4):
				var b:=Basis(Vector3.UP,float(k)*PI*0.5)
				var pos:=c+Vector3.UP*(h*0.53)+b*Vector3(0,0,0.66)
				add_piece(detail,pos,Vector3(0.34,h*0.54,0.055),GOLD,0.82,b)
				add_piece(detail,pos+b*Vector3(0,0,0.036),Vector3(0.22,h*0.50,0.035),enamel,0.48,b)
				gold(detail,pos+b*Vector3(0,0,0.07),Vector3(0.39,0.39,0.045),b*Basis(Vector3.BACK,PI*0.25))
				add_piece(detail,pos+b*Vector3(0,0,0.10),Vector3(0.23,0.23,0.03),enamel,0.48,b*Basis(Vector3.BACK,PI*0.25))
	for i in range(3):
		var rw:=w-float(i)*0.54
		var rd:=d-float(i)*0.44
		var center:=p+Vector3.UP*(h+0.9+float(i)*0.62)
		trim_rectangle(detail,center+Vector3.UP*0.25,rw,rd,0.10,GOLD,0.84)
		if i==1:
			trim_rectangle(detail,center,rw,rd,0.20,enamel,0.43)
			for k in range(4):
				var b:=Basis(Vector3.UP,float(k)*PI*0.5)
				var span:=rw if k%2==0 else rd
				var depth:=rd if k%2==0 else rw
				for j in range(7):
					var pos:=center+b*Vector3((float(j)-3.0)*span/8.0,0,depth*0.5+0.10)
					gold(detail,pos,Vector3(0.16,0.16,0.055),b*Basis(Vector3.BACK,PI*0.25))
	for i in range(5):
		var f:=1.0-float(i)*0.13
		trim_rectangle(detail,p+Vector3.UP*(h+3.7+float(i)*1.45),w*0.22*f,d*0.28*f,0.11,GOLD,0.84)
	var tip:=p+Vector3.UP*(h+9.55)
	add_piece(detail,tip,Vector3(0.52,0.52,0.52),enamel,0.54,Basis(Vector3.BACK,PI*0.25))
	gold(detail,tip+Vector3.UP*0.43,Vector3(0.17,0.50,0.17))
	temple_crystal(detail,tip+Vector3.UP*1.50)
	temple_cascade(detail,p)

func temple_cascade(detail: Node3D,p: Vector3) -> void:
	# Water starts immediately beneath the outermost foundation lip.
	var y:=-5.24
	var corners: Array[Vector3]=[Vector3(p.x-5.80,y,p.z-5.25),Vector3(p.x+5.80,y,p.z-5.25),Vector3(p.x+5.80,y,p.z+5.25),Vector3(p.x-5.80,y,p.z+5.25)]
	water_curtain(detail,corners,8.3,true)

func build_terrace_cascades() -> void:
	for side: float in [-1.0,1.0]:
		var detail:=day_detail(upper,"TerraceWaterCurtains")
		var y:=TERRACE_Y-0.76
		var corners: Array[Vector3]=[Vector3(side*TERRACE_INNER,y,TERRACE_FRONT+0.035),Vector3(side*(TERRACE_OUTER+0.04),y,TERRACE_FRONT+0.035),Vector3(side*(TERRACE_OUTER+0.04),y,TERRACE_BACK-0.035),Vector3(side*TERRACE_INNER,y,TERRACE_BACK-0.035)]
		# Preserve the three approved outer edges; add the missing inside
		# edge in the gaps between stair openings, plus both stair flanks.
		water_curtain(detail,corners,6.3,false)
		var inner:=day_detail(upper,"InnerTerraceCascades")
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for span in terrace_rail_spans(TERRACE_FRONT,TERRACE_BACK):
			var edge: Array[Vector3]=[Vector3(side*(TERRACE_INNER-0.04),y,span.x),Vector3(side*(TERRACE_INNER-0.04),y,span.y)]
			append_curtain(st,edge,6.3,false)
		for i in range(TERRACE_OPENINGS.size()):
			var entrance:=TERRACE_OPENINGS[i]
			var edge:=4.0 if i==0 else 3.6
			for flank: float in [-1.0,1.0]:
				var z:=entrance+flank*(TERRACE_HALF_GATE+0.035)
				var stair: Array[Vector3]=[Vector3(side*edge,-0.62,z),Vector3(side*TERRACE_INNER,TERRACE_Y-0.62,z)]
				append_curtain(st,stair,6.3,false)
		# The central promenade itself also overhangs the void. Keep the
		# stair passages clear by splitting the curtains at each opening.
		for piece in [Vector3(-46.0,-56.0,4.0),Vector3(-56.0,-86.0,3.6)]:
			for span in terrace_rail_spans(piece.x,piece.y):
				var edge: Array[Vector3]=[Vector3(side*(piece.z+0.035),-1.04,span.x),Vector3(side*(piece.z+0.035),-1.04,span.y)]
				append_curtain(st,edge,6.3,false)
		finish_curtain(inner,st)

func set_summit_budget(enabled: bool) -> void:
	if enabled==summit_budget: return
	summit_budget=enabled
	sun.directional_shadow_max_distance=(36.0 if enabled else lerpf(32.0,52.0,1.0-night_amount)) if web_profile else (55.0 if enabled else lerpf(43.0,85.0,1.0-night_amount))
	if enabled:
		# Only entire batches at least 25m behind the summit entrance.
		# Never replace the arches nearby, the ritual, or the player's floor.
		for mesh in upper_distant_batches:
			var bounds: AABB=mesh.global_transform*mesh.multimesh.get_aabb()
			if bounds.position.z>global_position.z-75.0:
				summit_distant_batches.append(mesh)
				mesh.material_override=lower_skyline_mat
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		for mesh in summit_distant_batches:
			mesh.material_override=ascended_stone_mat if not upper_distant_mode else upper_preview_mat
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not upper_distant_mode else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		summit_distant_batches.clear()

func update_light_seal(world_pos: Vector3,delta: float) -> void:
	var z:=to_local(world_pos).z
	set_summit_budget(flipped and active!=2 and z<(FINALE_LANDING_Z+2.0 if not summit_budget else FINALE_LANDING_Z+5.0))
	if is_instance_valid(consciousness_sanctuary) and (not web_profile or not web_wide_shot): consciousness_sanctuary.update_presence(world_pos,delta)
	if is_instance_valid(light_seal):
		light_seal.set_presence(flipped and (can_act(world_pos) or active==2),delta)

# Light-only ceremonial ascent and a clear stage for the next iteration.
func finale_collision(p: Vector3,size: Vector3,layer: int=1,angle: float=0.0) -> CollisionShape3D:
	var shape:=collision(p,size,layer,true)
	(shape.get_parent() as StaticBody3D).rotation.x=angle
	upper_colliders.append(shape)
	finale_colliders.append(shape)
	return shape

func finale_rail(a: Vector3,b: Vector3) -> void:
	var delta:=b-a
	var mid:=(a+b)*0.5
	var length:=delta.length()
	var rot:=Basis(Vector3.UP,-atan2(delta.z,delta.x))
	add_piece(finale_root,mid+Vector3.UP*0.18,Vector3(length,0.36,0.26),IVORY,0.35,rot)
	gold(finale_root,mid+Vector3.UP*0.38,Vector3(length,0.045,0.18),rot)
	var count:=maxi(1,ceili(length/2.3))
	for i in range(count):
		var p:=a.lerp(b,(float(i)+0.5)/float(count))
		add_piece(finale_root,p+Vector3.UP*0.43,Vector3(0.24,0.78,0.24),PALE,0.35)
		gold(finale_root,p+Vector3.UP*0.85,Vector3(0.32,0.055,0.32))
	var size:=Vector3(length,4.0,0.25) if absf(delta.x)>absf(delta.z) else Vector3(0.25,4.0,length)
	finale_collision(mid+Vector3.UP, size,2)

func build_finale_vista() -> void:
	finale_root=Node3D.new()
	finale_root.name="ChronosAscent"
	upper.add_child(finale_root)
	var run:=FINALE_START_Z-FINALE_LANDING_Z
	var tread:=run/float(FINALE_STAIRS)
	var rise:=FINALE_HEIGHT/float(FINALE_STAIRS)
	var zm:=(FINALE_START_Z+FINALE_LANDING_Z)*0.5
	var angle:=atan(FINALE_HEIGHT/run)
	var rot:=Basis(Vector3.RIGHT,angle)
	var normal:=rot*Vector3.UP
	var length:=sqrt(run*run+FINALE_HEIGHT*FINALE_HEIGHT)
	# Visual treads have a recessed single-body nosing; the actual walkable
	# surface meets both level floors exactly, with no jump required.
	add_piece(finale_root,Vector3(0,FINALE_HEIGHT*0.5,zm)-normal*0.84,Vector3(FINALE_STAIR_WIDTH,1.05,length),IVORY,0.0,rot)
	for i in range(FINALE_STAIRS):
		var y:=rise*(float(i)+0.5)
		var z:=FINALE_START_Z-tread*(float(i)+0.5)
		add_piece(finale_root,Vector3(0,y-0.31,z),Vector3(tread-0.012,0.62,FINALE_STAIR_WIDTH-0.12),IVORY.lerp(PALE,0.28+float(i%3)*0.06),0.68,Basis(Vector3.UP,-PI*0.5))
	finale_collision(Vector3(0,FINALE_HEIGHT*0.5,zm)-normal*0.15,Vector3(FINALE_STAIR_WIDTH,0.30,length),1,angle)
	for side in [-1.0,1.0]:
		var x:float=side*(FINALE_STAIR_WIDTH*0.5-0.13)
		add_piece(finale_root,Vector3(x,FINALE_HEIGHT*0.5,zm)+normal*0.30,Vector3(0.26,0.60,length),IVORY,0.35,rot)
		gold(finale_root,Vector3(x,FINALE_HEIGHT*0.5,zm)+normal*0.62,Vector3(0.17,0.045,length-0.02),rot)
		finale_collision(Vector3(x,FINALE_HEIGHT*0.5,zm)+normal,Vector3(0.25,4.0,length),2,angle)
		for i in range(6):
			var f:=(float(i)+0.5)/6.0
			var p:=Vector3(x,FINALE_HEIGHT*f,lerpf(FINALE_START_Z,FINALE_LANDING_Z,f))
			add_piece(finale_root,p+Vector3.UP*0.48,Vector3(0.30,0.91,0.30),PALE,0.35)
			gold(finale_root,p+Vector3.UP*0.965,Vector3(0.37,0.06,0.37))
	# Floating foundation and open, square-tiled summit. Leave the middle
	# clear for the hourglass, guardian and book portal, not a roof.
	var center:=Vector3(0,FINALE_HEIGHT,FINALE_CENTER_Z)
	hourglass=HOURGLASS.new()
	finale_root.add_child(hourglass)
	hourglass.position=center
	hourglass.setup()
	if not web_profile: build_finale_ritual()
	var depth:=FINALE_LANDING_Z-FINALE_BACK_Z
	for tier in range(4):
		var inset:=float(tier)*1.1
		add_piece(finale_root,center+Vector3.DOWN*(0.68+float(tier)*1.05),Vector3(FINALE_WIDTH-inset,1.20 if tier==0 else 1.05,depth-inset),IVORY,0.0)
	for i in range(10):
		for j in range(10):
			var p:=center+Vector3((float(j)-4.5)*FINALE_WIDTH/10.0,-0.045,(float(i)-4.5)*depth/10.0)
			add_piece(finale_root,p,Vector3(FINALE_WIDTH/10.0-0.018,0.09,depth/10.0-0.018),IVORY.lerp(PALE,float((i*7+j*3)%5)*0.055),0.44 if j in [3,4,5,6] else 0.54,Basis.IDENTITY,10)
	finale_collision(center+Vector3.DOWN*0.52,Vector3(FINALE_WIDTH,1.04,depth))
	for side in [-1.0,1.0]:
		var x:float=side*FINALE_WIDTH*0.5
		finale_rail(Vector3(x,FINALE_HEIGHT,FINALE_LANDING_Z),Vector3(x,FINALE_HEIGHT,FINALE_BACK_Z))
		finale_rail(Vector3(side*FINALE_STAIR_WIDTH*0.5,FINALE_HEIGHT,FINALE_LANDING_Z),Vector3(x,FINALE_HEIGHT,FINALE_LANDING_Z))
	finale_rail(Vector3(-FINALE_WIDTH*0.5,FINALE_HEIGHT,FINALE_BACK_Z),Vector3(FINALE_WIDTH*0.5,FINALE_HEIGHT,FINALE_BACK_Z))
	# Low, separated inlays sketch the future ritual circle; no opaque
	# monument, particles, interaction or portal until the finale is agreed.
	var inlay:=StandardMaterial3D.new()
	inlay.albedo_color=GOLD
	inlay.metallic=0.42
	inlay.roughness=0.55
	for spec in [Vector2(5.0,0.09),Vector2(4.65,0.055)]:
		var torus:=TorusMesh.new()
		torus.inner_radius=spec.x-spec.y*0.5
		torus.outer_radius=spec.x+spec.y*0.5
		torus.rings=100
		torus.ring_segments=6
		var band:=MeshInstance3D.new()
		band.mesh=torus
		band.material_override=inlay
		band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		finale_root.add_child(band)
		band.position=center+Vector3.UP*0.028
		band.scale.y=0.24
	for i in range(8):
		var a:=TAU*float(i)/8.0
		var p:=center+Vector3(cos(a)*4.82,0.031,sin(a)*4.82)
		gold(finale_root,p,Vector3(0.18,0.035,0.18),Basis(Vector3.UP,-a+PI*0.25))

func build_finale_ritual() -> void:
	while not is_instance_valid(chronos_finale):
		build_finale_step()

func build_finale_step() -> void:
	if is_instance_valid(chronos_finale): return
	if chronos_guardians.size()<2:
		if not web_finale_model: web_finale_model=load(CHRONOS_GUARDIAN.MODEL_PATH)
		var side: float=-1.0 if chronos_guardians.is_empty() else 1.0
		var guardian:=CHRONOS_GUARDIAN.new()
		finale_root.add_child(guardian)
		guardian.setup(GUARDIAN_LEFT if side<0.0 else GUARDIAN_RIGHT,side,FINALE_WIDTH*0.5,web_finale_model)
		chronos_guardians.append(guardian)
		if OS.has_feature("web"):
			queue_web_warm_samples(guardian.model,true)
			queue_web_warm_samples(guardian.dust)
		return
	web_finale_model=null
	chronos_finale=CHRONOS_FINALE.new()
	finale_root.add_child(chronos_finale)
	chronos_finale.setup(BOOK_LANDING,FINALE_BACK_Z)
	if OS.has_feature("web"): queue_web_warm_samples(chronos_finale)

func build_upper() -> void:
	night_rail_caps=Node3D.new()
	night_rail_caps.name="NightPromenadeRails"
	upper.add_child(night_rail_caps)
	light_terraces=Node3D.new()
	light_terraces.name="AscendedSideTerraces"
	upper.add_child(light_terraces)
	# Upper architecture has distinct, intact proportions, not duplicated ruins.
	var flow_shader:=Shader.new()
	flow_shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float edge=smoothstep(0.0,0.17,UV.x)*(1.0-smoothstep(0.83,1.0,UV.x));
	float stream=0.48+0.52*sin(UV.x*48.0+sin(UV.y*16.0-TIME*3.0)*0.9);
	float ripples=0.55+0.45*sin(UV.y*65.0-TIME*5.0+UV.x*7.0);
	float mist=1.0-smoothstep(0.72,1.0,UV.y);
	ALBEDO=mix(vec3(0.30,0.61,0.76),vec3(0.82,0.96,1.0),stream*ripples);
	ALPHA=edge*mist*(0.28+0.45*stream);
}"""
	var flow_mat:=ShaderMaterial.new()
	flow_mat.shader=flow_shader
	cascade_material=make_cascade_material()
	make_temple_crystal()
	path_segment(upper,-46.0,-56.0,8.0,true)
	path_segment(upper,-56.0,-86.0,7.2,true)
	upper_colliders.append(collision(Vector3(0,1,-46.0),Vector3(8.3,4,0.26),2,true))
	build_finale_vista()
	for i in range(8):
		for side in [-1.0,1.0]:
			var x: float=side*(9.5+float(i%3)*5.5)
			var z:=-24.0-float(i)*10.0
			var temple_parent:=upper
			if i in [3,4,5]:
				# Keep the old inverted skyline, but clear the accessible
				# terraces of columns and masonry when the world awakens.
				temple_parent=Node3D.new()
				upper.add_child(temple_parent)
				moving_temples.append(temple_parent)
				moving_temple_offsets.append(side*(27.0+float(i-3)*1.5)-x)
			temple(temple_parent,Vector3(x,-2.7-float(i%2)*1.5,z),10.0+float(i%3)*1.7,7.0+float(i%3)*2.0,9.4,true,i)
			enrich_sun_temple(temple_parent,Vector3(x,-2.7-float(i%2)*1.5,z),10.0+float(i%3)*1.7,7.0+float(i%3)*2.0,9.4)
			if i%2==0:
				# Replace isolated daytime streams with full perimeter water;
				# keep the original narrow jets in the inverted silhouette.
				var water_parent:=Node3D.new()
				temple_parent.add_child(water_parent)
				legacy_near_water.append(water_parent)
				water_stream(water_parent,Vector3(x-side*3.5,-5.8,z+4.95),8.8,1.08,flow_mat)
			# Floating terraced foundations support the gardens.
			for k in range(3):
				add_piece(temple_parent,Vector3(x,-4.6-float(k)*1.4,z),Vector3(11.5-float(k)*2.4,1.35,10.4-float(k)*2.0),IVORY)
	finale_old_columns=Node3D.new()
	finale_old_columns.name="InvertedTerminalColumns"
	upper.add_child(finale_old_columns)
	for i in range(5):
		var z:=-62.0-float(i)*7.3
		var support:=finale_old_columns if i==4 else upper
		for side in [-1.0,1.0]:
			pillar(support,Vector3(side*4.6,-0.2,z),5.5,0.8,true)
			gold(support,Vector3(side*4.6,5.55,z),Vector3(1.3,0.15,1.3))
	# Tall, intact arches announce the Ascended promenade.
	for z in [-62.0,-76.6]:
		for i in range(21):
			var a:=PI*(float(i)+0.5)/21.0
			var p:=Vector3(cos(a)*4.6,5.1+sin(a)*4.6,z)
			add_piece(upper,p,Vector3(0.77,0.75,1.0),PALE,0.0,Basis(Vector3.BACK,a-PI*0.5))
		ring(night_rail_caps,Vector3(0,5.1,z+0.52),4.6,0.12,false,false,PI)
		enrich_sun_arch(z)
	# Entire swept bounds clear the stone arch (including its gold trim).
	# Continuous metal bands also avoid overlapping segmented ring faces.
	var band_mat:=StandardMaterial3D.new()
	band_mat.albedo_color=GOLD
	band_mat.metallic=0.62
	band_mat.roughness=0.38
	for i in range(3):
		var relic:=Node3D.new()
		relic.name="FreeOrbit%d" % i
		upper.add_child(relic)
		relic.position=Vector3(0,ALLEY_RING_Y+float(i)*0.6,ALLEY_RING_Z)
		living_rings.append(relic)
		relic.visible=SHOW_FREE_ORBITS
		var r:=3.6+float(i)*1.05
		var torus:=TorusMesh.new()
		torus.inner_radius=r-0.07
		torus.outer_radius=r+0.07
		torus.rings=96
		torus.ring_segments=8
		var band:=MeshInstance3D.new()
		band.mesh=torus
		band.material_override=band_mat
		band.rotation.x=PI*0.5
		band.layers=ORBIT_CINEMATIC_EXCLUSION_LAYER
		band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		relic.add_child(band)
	# An arrival seal matching the lower one, but with a warm intact inlay.
	night_seal=Node3D.new()
	night_seal.name="DormantArrivalSeal"
	upper.add_child(night_seal)
	ring(night_seal,Vector3(0,0.025,PLAZA_Z),2.7,0.075,true)
	ring(night_seal,Vector3(0,0.025,PLAZA_Z),2.43,0.055,true)
	light_seal=SOLAR_SEAL.new()
	upper.add_child(light_seal)
	light_seal.position=Vector3(0,0.023,PLAZA_Z)
	light_seal.setup()
	build_light_terraces()
	build_terrace_cascades()

# A single inward-facing panorama, not hundreds of star meshes or lights.
# The same sky wraps underneath the bridge: no artificial sea horizon.
func build_cosmos() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=61348
	# Most stars are fine pinpoints; only the brightest have soft optical
	# halos, rather than identical blurry white pixels across the sky.
	var w:=1536 if web_profile else 3072
	var h:=768 if web_profile else 1536
	var img:=Image.create(w,h,false,Image.FORMAT_RGB8)
	img.fill(Color.BLACK)
	for i in range(4700 if web_profile else 9400):
		var x:=rng.randi_range(0,w-1)
		var y:=clampi(roundi((asin(rng.randf_range(-1.0,1.0))/PI+0.5)*float(h-1)),3,h-4)
		var strength:=pow(rng.randf(),3.0)
		var tint:=Color("#b0ceff").lerp(Color("#fff0d7"),rng.randf()*0.85)
		var brightness:=lerpf(0.10,0.96,strength)
		var core:=tint*brightness
		core.a=1.0
		img.set_pixel(x,y,img.get_pixel(x,y).lerp(core,1.0))
		if strength>0.77:
			var radius:=2 if strength>0.94 else 1
			for dy in range(-radius,radius+1):
				for dx in range(-radius,radius+1):
					if dx==0 and dy==0: continue
					var dist:=Vector2(dx,dy).length()
					var falloff:=exp(-dist*dist*0.92)*0.34
					var q:=Vector2i(posmod(x+dx,w),y+dy)
					var c:=img.get_pixelv(q)
					img.set_pixelv(q,Color(maxf(c.r,core.r*falloff),maxf(c.g,core.g*falloff),maxf(c.b,core.b*falloff)))
		# A handful of prominent stars have extremely restrained diffraction.
		if i%173==0:
			img.set_pixel(x,y,Color("#f0f5ff"))
			for d in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
				var q:=Vector2i(posmod(x+d.x,w),y+d.y)
				img.set_pixelv(q,img.get_pixelv(q).lerp(Color("#8aa9d5"),0.65))
				var far_q:=Vector2i(posmod(x+d.x*2,w),y+d.y*2)
				img.set_pixelv(far_q,img.get_pixelv(far_q).lerp(Color("#304d76"),0.50))
	img.generate_mipmaps()
	# One small repeatable cloud texture gives a slowly flowing cosmic haze
	# in world directions, with no extra transparent particle layers.
	var nebula:=FastNoiseLite.new()
	nebula.seed=42386
	nebula.frequency=0.018
	nebula.fractal_octaves=4
	var haze_img:=nebula.get_seamless_image(256,256)
	haze_img.generate_mipmaps()
	cosmos_mat=ShaderMaterial.new()
	cosmos_mat.shader=Shader.new()
	cosmos_mat.shader.code="""shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
uniform sampler2D star_map: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D haze_map: filter_linear_mipmap, repeat_enable;
uniform float daylight=0.0;
varying vec3 sky_position;
void vertex(){
	sky_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec3 d=normalize(sky_position-CAMERA_POSITION_WORLD);
	vec2 uv=vec2(atan(d.z,d.x)/6.2831853+0.5,asin(clamp(d.y,-1.0,1.0))/3.14159265+0.5);
	float drift=TIME*0.0015;
	float wide=texture(haze_map,d.xz*0.72+d.y*0.34+vec2(drift,-drift*0.6)).r;
	float detail=texture(haze_map,d.zy*1.65+d.x*0.28+vec2(-drift*0.5,drift*0.8)).r;
	float plane=dot(d,vec3(0.43,0.80,0.42));
	float band=exp(-plane*plane*5.0);
	float wisps=smoothstep(0.20,0.72,wide*0.74+detail*0.26);
	float haze=band*wisps;
	vec3 night=vec3(0.025,0.036,0.065);
	vec3 nebula=mix(vec3(0.070,0.110,0.175),vec3(0.095,0.145,0.205),detail);
	float twinkle=0.92+0.08*sin(TIME*0.9+dot(d,vec3(91.0,63.0,127.0)));
	vec3 stars=texture(star_map,uv).rgb*twinkle*(1.0-0.25*haze);
	ALBEDO=night+nebula*haze+stars;
	ALPHA=1.0-daylight;
}"""
	cosmos_mat.set_shader_parameter("star_map",ImageTexture.create_from_image(img))
	cosmos_mat.set_shader_parameter("haze_map",ImageTexture.create_from_image(haze_img))
	cosmos_mat.render_priority=-100
	cosmos_dome=MeshInstance3D.new()
	cosmos_dome.name="StarAbyss360"
	var dome:=SphereMesh.new()
	dome.radius=400.0
	dome.height=800.0
	dome.radial_segments=48
	dome.rings=24
	cosmos_dome.mesh=dome
	cosmos_dome.material_override=cosmos_mat
	cosmos_dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cosmos_dome)
	cosmos_dome.position=Vector3(0,16,-25)

func build_day_vista(mineral_map: Texture2D) -> void:
	cloud_sea=Node3D.new()
	cloud_sea.name="DayCloudOcean"
	add_child(cloud_sea)
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
uniform sampler2D noise_map: filter_linear_mipmap,repeat_enable;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=wp.xz*0.013+vec2(TIME*0.0014,TIME*0.0007);
	float n=texture(noise_map,p).r*0.62+texture(noise_map,p*2.7+0.21).r*0.26+texture(noise_map,p*6.0-0.12).r*0.12;
	float rounded=smoothstep(0.27,0.69,n);
	float offset=texture(noise_map,p+vec2(-0.022,0.018)).r;
	float light=clamp(0.48+rounded*0.51+(n-offset)*1.4,0.0,1.0);
	vec3 col=mix(vec3(0.38,0.54,0.68),vec3(0.91,0.88,0.80),light);
	float dist=length(wp.xz-CAMERA_POSITION_WORLD.xz);
	ALBEDO=mix(col,vec3(0.60,0.76,0.84),smoothstep(80.0,340.0,dist));
}"""
	m.set_shader_parameter("noise_map",mineral_map)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(880,880)
	var ocean:=MeshInstance3D.new()
	ocean.mesh=plane
	ocean.material_override=m
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud_sea.add_child(ocean)
	ocean.position=Vector3(0,-26,-65)
	# Real baked cloud impostors above the undercast, staggered rather
	# than one opaque wall; the lower banks use the same texture set.
	distant_day_city=Node3D.new()
	distant_day_city.name="FarSunlitSanctuaries"
	upper.add_child(distant_day_city)
	for i in range(6):
		var side: float=-1.0 if i%2==0 else 1.0
		var p:=Vector3(side*(42.0+float(i/2)*14.0),-12.0+float(i%3)*2.1,-62.0-float(i)*19.0)
		var w:=12.0+float(i%3)*2.0
		for tier in range(4):
			add_piece(distant_day_city,p+Vector3(0,-1.0-float(tier)*1.5,0),Vector3(w-float(tier)*1.6,1.5,11.0-float(tier)*1.5),IVORY,0.0)
		for x: float in [-0.34,0.34]:
			for z: float in [-3.7,0.0,3.7]:
				pillar(distant_day_city,p+Vector3(x*w,0,z),6.2+float(i%3),0.95,true)
		var h:=6.2+float(i%3)
		add_piece(distant_day_city,p+Vector3.UP*(h+0.32),Vector3(w,0.65,10.6),PALE)
		add_piece(distant_day_city,p+Vector3.UP*(h+0.95),Vector3(w-1.1,0.60,9.5),IVORY)
		gold(distant_day_city,p+Vector3(0,h+0.49,5.3),Vector3(w-0.7,0.09,0.07))
		for j in range(4):
			add_piece(distant_day_city,p+Vector3.UP*(h+1.4+float(j)*0.92),Vector3(6.0-float(j)*1.28,0.92,5.6-float(j)*1.2),IVORY)

func build_clouds() -> void:
	var textures:=CLOUD_TEXTURES.make_textures()
	if textures.is_empty(): return
	var materials: Array[ShaderMaterial]=[]
	var chapter_cloud_shader:=Shader.new()
	chapter_cloud_shader.code=CLOUD_SHADER.code.replace("uniform sampler2D cloud_texture", "uniform float cloud_opacity=0.0;\nuniform sampler2D cloud_texture").replace("ALPHA=t.a;", "ALPHA=t.a*cloud_opacity;")
	for texture in textures:
		var mat:=ShaderMaterial.new()
		mat.shader=chapter_cloud_shader
		mat.set_shader_parameter("cloud_texture",texture)
		materials.append(mat)
	for i in range(14):
		var side:=-1.0 if i%2==0 else 1.0
		var cloud:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(31.0+float(i%4)*5.0,13.0+float(i%3)*3.0)
		cloud.mesh=quad
		cloud.material_override=materials[i%materials.size()]
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		chapter_clouds.append(cloud)
		cloud.position=Vector3(side*(23.0+float(i%4)*17.0),5.0+float(i%3)*7.0,-105.0-float(i)*5.1)
		cloud.extra_cull_margin=35.0

	# Beneath the terraces, soft clouds overlap the distant undercast.
	var lower_shader:=Shader.new()
	lower_shader.code=chapter_cloud_shader.code.replace("forward.y=0.0;", "forward.y=max(forward.y,0.001);").replace("vec4(0.0,1.0,0.0,0.0)", "vec4(normalize(cross(forward,right)),0.0)").replace("vec3(0.19,0.23,0.32)", "vec3(0.44,0.56,0.68)").replace("vec3(0.30,0.25,0.28)", "vec3(0.51,0.56,0.63)").replace("vec3(1.0,0.73,0.37)", "vec3(1.0,0.91,0.75)")
	var lower_materials: Array[ShaderMaterial]=[]
	for texture in textures:
		var mat:=ShaderMaterial.new()
		mat.shader=lower_shader
		mat.set_shader_parameter("cloud_texture",texture)
		lower_materials.append(mat)
	for i in range(24):
		if web_profile and i%2==1: continue
		var angle:=TAU*float(i)/24.0
		var radius:=36.0+float(i%3)*12.0
		var cloud:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(37.0+float(i%3)*8.0,18.0+float(i%4)*3.0)
		cloud.mesh=quad
		cloud.material_override=lower_materials[i%lower_materials.size()]
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		chapter_clouds.append(cloud)
		cloud.position=Vector3(cos(angle)*radius,-16.5-float(i%3)*2.4,-62.0+sin(angle)*radius)
		cloud.extra_cull_margin=35.0

func can_awaken_time(world_pos: Vector3) -> bool:
	if not flipped or active!=-1 or not is_instance_valid(hourglass) or hourglass.finished: return false
	var p:=to_local(world_pos)
	var offset:=Vector2(p.x,p.z-FINALE_CENTER_Z)
	if absf(p.y-FINALE_HEIGHT-0.87)>=0.85 or offset.y<2.7: return false
	# Keep the original safe casting area, but connect it to the final
	# stair tread and the entire central approach to the ritual circle.
	var tread:=(FINALE_START_Z-FINALE_LANDING_Z)/float(FINALE_STAIRS)
	var on_approach:=p.z<=FINALE_LANDING_Z+tread+0.04 and absf(p.x)<=FINALE_STAIR_WIDTH*0.5-0.30
	return on_approach or offset.length()<=5.3

func can_act(world_pos: Vector3) -> bool:
	if active!=-1: return false
	if can_awaken_time(world_pos): return true
	var p:=to_local(world_pos)
	if stage<2:
		if absf(p.x)>2.1: return false
		var lip:=GAP_Z[stage]+GAP_LENGTH[stage]*0.5
		return p.z<lip+5.5 and p.z>lip-0.5
	# Matching circular seals on both faces of the world are reusable.
	return Vector2(p.x,p.z-PLAZA_Z).length()<=2.8 and absf(p.y-0.87)<0.8

func action_anchor() -> Vector3:
	if active==5: return to_global(Vector3(0,FINALE_HEIGHT+HOURGLASS.WORK_HEIGHT,FINALE_CENTER_Z))
	if stage==1: return to_global(Vector3(0,2.2,-27.0))
	if stage==0: return to_global(Vector3(0,1.7,GAP_Z[0]+GAP_LENGTH[0]*0.5-0.2))
	return to_global(Vector3(0,2.5,PLAZA_Z-2.6))

func begin(world_pos: Vector3) -> bool:
	if not can_act(world_pos): return false
	if can_awaken_time(world_pos):
		build_finale_ritual()
		if not hourglass.begin(): return false
		active=5
		age=0.0
		update_web_shot_budget()
		return true
	active=mini(stage,2)
	age=0.0
	if active==1:
		active=3
		ring_start=puzzle_rings[puzzle_index].rotation.z
	elif active==0:
		block_starts[active]=blocks[active].position
		block_angles[active]=blocks[active].rotation
	else:
		flip_start=to_local(world_pos)
		if not flipped:
			build_day_gardens()
			wake_wave(PLAZA_Z,0.85,1.0)
		for c in lower_colliders: c.set_deferred("disabled",true)
		for c in upper_colliders: c.set_deferred("disabled",true)
		if web_profile: start_web_flip()
	update_web_shot_budget()
	return true

func is_busy() -> bool:
	return active>=0

func cinematic() -> bool:
	return active==2

func cinematic_blend() -> float:
	if active==4: return smoothstep(0.0,1.4,age)*(1.0-smoothstep(7.0,AWAKEN_TIME,age))
	if active!=2: return 0.0
	return smoothstep(0.0,1.35,age)*(1.0-smoothstep(6.5,FLIP_TIME,age))

func player_cinematic_position() -> Vector3:
	# Lift the Dreamer into the central void as the opposed cities exchange
	# their places, then lower onto the intact corresponding upper seal.
	var lift:=smoothstep(0.7,2.6,age)*(1.0-smoothstep(4.9,6.3,age))
	var align:=smoothstep(0.0,1.3,age)
	return to_global(Vector3(lerpf(flip_start.x,0.0,align),0.87+12.4*lift,lerpf(flip_start.z,PLAZA_Z,align)))

func advance(delta: float) -> void:
	web_perf_phase="turn" if cinematic() else "settle"
	elapsed+=delta
	if web_profile: advance_web_day_reveal()
	if flipped and is_instance_valid(hourglass): hourglass.advance(delta)
	update_web_shot_budget()
	var web_ritual:=web_profile and active==5
	if not web_flip_active and not web_ritual: update_wake(delta)
	cosmetic_delta+=delta
	if not web_flip_active and not web_ritual and (not web_profile or cosmetic_delta>=1.0/30.0-0.00001):
		if not web_profile or not web_wide_shot:
			if is_instance_valid(sky_garden): sky_garden.advance(cosmetic_delta)
			if is_instance_valid(consciousness_sanctuary): consciousness_sanctuary.advance(cosmetic_delta)
			if is_instance_valid(island_groves): island_groves.advance(cosmetic_delta)
		cosmetic_delta=0.0
		for i in range(floating.size()):
			var relief:=entrance_floaters.has(floating[i])
			var lift:=0.53 if relief else 0.32
			floating[i].position=floating_origins[i]+Vector3(0.10*sin(elapsed*0.48+i),lift*sin(elapsed*0.57+i),0.12*cos(elapsed*0.35+i))
			floating[i].rotation=floating_rotations[i]+Vector3(0.10*sin(elapsed*0.21+i),0.18*sin(elapsed*0.19+i),(0.18 if relief else 0.07)*sin(elapsed*0.31+i))
		for i in range(living_rings.size() if SHOW_FREE_ORBITS else 0):
			living_rings[i].rotation=Vector3(elapsed*0.13+float(i)*0.85,elapsed*0.10+float(i)*0.68,elapsed*0.045)
	for i in range(blocks.size()):
		if i>=stage and i!=active and not (i==1 and active==4):
			var side:=-1.0 if i==0 else 1.0
			blocks[i].position=Vector3(side*4.25,3.1+0.20*sin(elapsed*0.9+i),GAP_Z[i])
			blocks[i].rotation=Vector3(0.25,side*0.22,side*0.19+0.025*sin(elapsed*0.63+i))
	# The heart remains a permanent landmark. Keep its silhouette front-facing
	# with a gentle yaw, while the two internal gimbals rotate continuously.
	if engine_awake:
		engine_elapsed+=delta
		update_solar_pose()
		engine_root.rotation=Vector3(0.08*sin(engine_elapsed*0.30),0.38+0.24*sin(engine_elapsed*0.22),engine_elapsed*0.045)
		set_core_charge(0.90+0.10*sin(elapsed*1.2))
		engine_light.light_energy=0.0
		for i in range(engine_gimbals.size()):
			engine_gimbals[i].rotation+=Vector3(0.16,-0.128,0.072)*delta
	if active<0:
		if flipped and is_instance_valid(chronos_finale) and chronos_finale.portal_ready:
			for guardian in chronos_guardians:
				guardian.set_charge(1.0,elapsed,1.0)
		return
	age+=delta
	if active==5:
		web_perf_phase="glass"
		if hourglass.finished:
			var ritual_time:=age-HOURGLASS.DURATION
			if ritual_time<CHRONOS_FINALE.SOLAR_START: web_perf_phase="guardians"
			elif ritual_time<CHRONOS_FINALE.RETURN_START: web_perf_phase="sun-rays"
			elif ritual_time<CHRONOS_FINALE.BOOK_RISE: web_perf_phase="return-rays"
			elif ritual_time<CHRONOS_FINALE.BOOK_OPEN: web_perf_phase="book-rise"
			else: web_perf_phase="book-open"
			var signs: Array[Vector3]=[]
			var sigil_power:=smoothstep(CHRONOS_FINALE.SOLAR_ARRIVE-0.25,CHRONOS_FINALE.RETURN_START,ritual_time)
			for guardian in chronos_guardians:
				guardian.advance(ritual_time)
				guardian.set_charge(sigil_power,elapsed,smoothstep(CHRONOS_FINALE.BOOK_OPEN,CHRONOS_FINALE.BOOK_READY,ritual_time))
				signs.append(guardian.forehead_world())
			if chronos_guardians[0].landed and guardian_colliders.is_empty():
				for site in [GUARDIAN_LEFT,GUARDIAN_RIGHT]:
					var barrier:=finale_collision(site+Vector3.UP*1.45,Vector3(4.45,2.9,3.9),2)
					guardian_colliders.append(barrier)
					barrier.set_deferred("disabled",false)
			var clock_world:=hourglass.rotor.global_position
			chronos_finale.advance(ritual_time,engine_core.global_position,signs,clock_world)
			var clock_power:=smoothstep(CHRONOS_FINALE.RETURN_START,CHRONOS_FINALE.RETURN_ARRIVE,ritual_time)
			hourglass.glow.emission_energy_multiplier=1.35+2.2*clock_power*(1.0-smoothstep(CHRONOS_FINALE.BOOK_OPEN,CHRONOS_FINALE.BOOK_READY,ritual_time))
			if ritual_time>=CHRONOS_FINALE.SOLAR_START and ritual_time<CHRONOS_FINALE.BOOK_READY:
				set_core_charge(1.0)
			if age>=RITUAL_END:
				active=-1
				update_web_shot_budget()
		return
	if active==3:
		var wheel:=puzzle_rings[puzzle_index]
		var turn:=float(PUZZLE_TURNS[puzzle_index])*PI*0.5
		wheel.rotation.z=lerpf(ring_start,ring_start+turn,smoothstep(0.04,RING_TIME,age))
		puzzle_markers[puzzle_index].emission_energy_multiplier=0.85+0.70*sin(PI*clampf(age/RING_TIME,0.0,1.0))
		if age>=RING_TIME:
			puzzle_steps[puzzle_index]=posmod(puzzle_steps[puzzle_index]+PUZZLE_TURNS[puzzle_index],4)
			wheel.rotation.z=ring_start+turn
			if puzzle_steps[puzzle_index]==PUZZLE_TARGETS[puzzle_index]:
				puzzle_markers[puzzle_index].emission_energy_multiplier=1.65
				wake_wave(GAP_Z[1]+3.0,0.66+float(puzzle_index)*0.20)
				puzzle_index+=1
				if puzzle_index==3:
					active=4
					age=0.0
					block_starts[1]=blocks[1].position
					block_angles[1]=blocks[1].rotation
					return
				puzzle_markers[puzzle_index].emission_energy_multiplier=0.85
			active=-1
		return
	if active==4:
		animate_awakening()
		return
	if active==0:
		var i:=active
		var t:=smoothstep(0.10,BLOCK_TIME,age)
		blocks[i].position=block_starts[i].lerp(Vector3(0,-0.46,GAP_Z[i]),t)+Vector3.UP*(sin(t*PI)*1.05)
		blocks[i].rotation=block_angles[i].lerp(Vector3.ZERO,t)
		if age>=BLOCK_TIME:
			seat_block(i)
	else:
		var turn:=smoothstep(1.35,5.7,age)
		# Reverse the approved motion when returning from the light world.
		var light_mix:=smoothstep(2.0,5.9,age)
		var rotation_z:=PI*(1.0-turn if flipped else turn)
		world_pivot.rotation.z=rotation_z
		if web_flip_active: web_flip_pivot.rotation.z=rotation_z
		# Lower face remains hidden, while the real upper face gradually
		# receives its final material as the camera traverses the void.
		if web_flip_active and not web_destination_materials_ready:
			if age>=1.5: prepare_lower_skyline(0.0 if flipped else 1.0)
			if age>=3.15: advance_web_upper_materials(0.0 if flipped else 1.0,smoothstep(3.15,5.30,age))
		# Restore the full world after rotation and light blending, before landing.
		if web_flip_active and age>=5.9:
			web_perf_phase="restore"
			world_pivot.rotation.z=0.0 if flipped else PI
			set_light(0.0 if flipped else 1.0,not flipped)
			finish_web_flip()
			if not flipped: queue_web_day_reveal()
			web_flip_restored=true
			update_wake(0.0)
			# Prepare destination physics while cinematic movement is still active.
			if OS.has_feature("web"):
				web_landing_colliders.clear()
				web_landing_prepared=true
				for c in (lower_colliders if flipped else upper_colliders):
					if not flipped or not gap_barriers.has(c): web_landing_colliders.append(c)
		if OS.has_feature("web") and not web_landing_colliders.is_empty():
			var frame:=Engine.get_process_frames()
			if frame!=web_landing_frame:
				web_landing_frame=frame
				if web_perf_phase=="turn": web_perf_phase="physics"
				for i in range(mini(24,web_landing_colliders.size())):
					web_landing_colliders.pop_back().set_deferred("disabled",false)
		var light_tick:=floori(age*15.0)
		if not web_flip_restored and (not web_profile or light_tick!=web_light_tick):
			web_light_tick=light_tick
			if web_flip_active: update_web_flip_light(1.0-light_mix if flipped else light_mix)
			else:
				set_light(1.0-light_mix if flipped else light_mix)
				update_wake(0.0)
		if engine_awake:
			update_solar_pose()
			set_core_charge(0.90+0.10*sin(elapsed*1.2))
		if age>=FLIP_TIME:
			web_perf_phase="landing"
			flipped=not flipped
			world_pivot.rotation.z=PI if flipped else 0.0
			finish_web_flip()
			if not web_flip_restored: set_light(1.0 if flipped else 0.0)
			web_flip_restored=false
			update_wake(0.0)
			if engine_awake:
				update_solar_pose()
				set_core_charge(0.90+0.10*sin(elapsed*1.2))
			# Preserve previously solved stones; only the active world's
			# floor and side rails are live. Do not re-close either gap.
			if OS.has_feature("web") and web_landing_prepared:
				for c in web_landing_colliders: c.set_deferred("disabled",false)
				web_landing_colliders.clear()
			else:
				for c in lower_colliders:
					c.set_deferred("disabled",flipped or gap_barriers.has(c))
				for c in upper_colliders:
					c.set_deferred("disabled",not flipped)
			stage=3 if flipped else 2
			active=-1
			update_web_shot_budget()

# Development-only direct arrival. Exercise the same state machine rather
# than inventing a fake daylight scene: all puzzle/bridge/teleport state is real.
func prepare_light_preview() -> bool:
	if stage!=0 or active!=-1: return false
	if not begin(to_global(Vector3(0,0.87,GAP_Z[0]+GAP_LENGTH[0]*0.5+2.0))): return false
	advance(BLOCK_TIME+0.05)
	var ring_pos:=to_global(Vector3(0,0.87,GAP_Z[1]+GAP_LENGTH[1]*0.5+2.0))
	for i in range(PUZZLE_TARGETS.size()):
		if not begin(ring_pos): return false
		advance(RING_TIME+0.05)
	if not awakening(): return false
	advance(AWAKEN_TIME+0.05)
	if not begin(to_global(Vector3(0,0.87,PLAZA_Z))): return false
	advance(FLIP_TIME+0.05)
	# The player arrives after the cinematic; no leftover activation cue.
	charge_front=PLAZA_Z-5.0
	wake_age=-1.0
	wake_energy=0.0
	wake_serial=0
	update_wake(0.0)
	return flipped and stage==3 and not is_busy()

func checkpoint() -> Vector3:
	if flipped: return to_global(Vector3(0,0.87,PLAZA_Z))
	var z:=1.0 if stage==0 else (-18.0 if stage==1 else -35.0)
	return to_global(Vector3(0,0.87,z))

func hint_text(world_pos: Vector3) -> String:
	if active==5:
		if hourglass.finished:
			var t:=age-HOURGLASS.DURATION
			if t<CHRONOS_FINALE.SOLAR_START: return "The guardians arrive..."
			if t<CHRONOS_FINALE.RETURN_START: return "The sun awakens the oracles..."
			if t<CHRONOS_FINALE.BOOK_RISE: return "The hourglass receives the light..."
			return "The book of dreams unfolds..."
		return "Time is awakening..." if not hourglass.joined else "Time remembers its course..."
	if can_awaken_time(world_pos): return "Awaken the hourglass"
	if active==2: return "Gravity is turning..."
	if active==4: return "The ancient engine awakens..."
	if active==3: return "The seal is turning..."
	if stage==1:
		if can_act(world_pos): return "%s ring: align the diamond with its socket  (%d/3)" % [PUZZLE_NAMES[puzzle_index],puzzle_index]
		return "Find the three-ring gravity seal"
	if active>=0: return "Stone remembers its weight..."
	if can_act(world_pos):
		return "Bind the floating stone" if stage<2 else ("Return to the Fallen world" if flipped else "Ascend to the world of Light")
	if flipped:
		var p:=to_local(world_pos)
		if p.z<FINALE_LANDING_Z:
			if hourglass.finished: return "The portal awaits..."
			return "CHAPTER II  ·  THE SANCTUARY OF TIME"
		if p.z<-82.0: return "Ascend to the sanctuary"
		return "CHAPTER II  ·  THE INVERTED REALM"
	return "Follow the ancient passage" if stage<2 else "Reach the gravity sanctuary"


# Chapter I geometry, recoloured for the dead world. Static, batched, no
# shadow or energy passes: the silhouette is real architecture, not proxies.
class DarkVista extends "res://scripts/ancient_city.gd":
	var vista_mat: ShaderMaterial
	var vista_meshes: Dictionary={}
	var sector:=0

	func _ready() -> void:
		# Connected islands at different heights/depths, with open skyline
		# around the sanctuary and the player's route.
		island(Vector3(-28,-23,56),Vector3(49,3,27),-12.0)
		site(Vector3(-39,-21,57),164,0.92,0,0)
		site(Vector3(-15,-21,57),174,0.68,4,1)
		island(Vector3(34,-25,72),Vector3(53,3,30),17.0)
		site(Vector3(22,-23,69),182,0.80,2,1)
		site(Vector3(48,-23,76),160,0.92,3,2)
		flush_batches()
		island(Vector3(-60,-32,-22),Vector3(31,4,57),-9.0)
		site(Vector3(-59,-29,-8),92,0.88,4,1)
		site(Vector3(-65,-29,-36),83,1.03,0,2)
		flush_batches()
		island(Vector3(63,-29,-41),Vector3(32,3,56),-12.0)
		site(Vector3(62,-27,-27),-83,0.86,3,0)
		site(Vector3(61,-27,-54),-100,0.96,2,2)
		flush_batches()
		island(Vector3(-36,-30,-132),Vector3(50,3,28),8.0)
		site(Vector3(-48,-28,-130),15,1.02,2,0)
		site(Vector3(-24,-28,-134),-12,0.74,4,1)
		island(Vector3(47,-35,-158),Vector3(51,4,35),-13.0)
		site(Vector3(35,-32,-156),-16,0.92,0,0)
		site(Vector3(61,-32,-160),10,0.92,3,2)
		flush_batches()
		set_process(false)

	# Keep the original upper silhouette, but bury the foundation's top
	# halfway into the wider cornice. The 2.3 m archive slabs previously
	# had just 1 mm of separation before site scaling.
	func slab_heights(y: float, thickness: float) -> Vector3:
		var top:=maxf(y+thickness*0.5,y+thickness*0.43+0.16)
		return Vector3(y-thickness*0.5,top-0.16,top)

	func slab(y: float, width: float, depth: float, thickness: float) -> void:
		var h:=slab_heights(y,thickness)
		box(Vector3(0,(h.x+h.y)*0.5,0),Vector3(width,h.y-h.x,depth),STONE)
		box(Vector3(0,h.z-0.16,0),Vector3(width+0.65,0.32,depth+0.65),IVORY)
		for side in [-1.0,1.0]:
			gold(Vector3(0,y+thickness*0.28,side*(depth*0.5+0.1)),Vector3(width*0.95,0.17,0.14))

	func island(pos: Vector3, size: Vector3, heading: float) -> void:
		group=Transform3D(Basis(Vector3.UP,deg_to_rad(heading)),pos)
		box(Vector3.ZERO,size,STONE,0.0)
		box(Vector3(0,-2.3,0),Vector3(size.x*0.92,1.9,size.z*0.92),SAND,0.35)
		piece(PYRAMID,Vector3(0,-7.0,0),Vector3(size.x*0.85,8.0,size.z*0.80),DARK,0.35,Basis(Vector3.RIGHT,PI))
		for side in [-1.0,1.0]:
			box(Vector3(0,1.0,side*size.z*0.49),Vector3(size.x*0.96,0.6,0.6),IVORY,0.35)
			for i in range(5):
				var x:=size.x*(float(i)/4.0-0.5)*0.84
				box(Vector3(x,0.2,side*size.z*0.50),Vector3(1.3,1.6,0.85),SAND,0.35)
		# Tectonic fractures: staggered platforms and detached slabs below
		# the cut edges; preserve real depth in the silhouettes.
		for i in range(4):
			var sign_x: float=-1.0 if i%2==0 else 1.0
			var z:=size.z*(0.19 if i<2 else -0.32)
			var offset:=Vector3(sign_x*(size.x*0.5+2.3+float(i)*0.6),-2.0-float(i)*1.1,z)
			piece(BOX,offset,Vector3(4.1-float(i)*0.45,1.6,5.2),STONE,0.35,Basis.from_euler(Vector3(0.18*sign_x,0.3,0.23*sign_x)))
			piece(PYRAMID,offset+Vector3(0,-1.8,0),Vector3(3.4,3.1,4.0),DARK,0.35,Basis(Vector3.RIGHT,PI+0.21*sign_x))

	func piece(kind: int, p: Vector3, size: Vector3, color: Color, finish := 0.0, rotation := Basis.IDENTITY, _motion := 0) -> void:
		var lum:=color.get_luminance()
		var tint:=Color("#353e4b").lerp(Color("#8b929d"),clampf(lum*1.35,0.0,1.0))
		if color==GOLD or finish>0.75:
			tint=Color("#94774d")
			finish=0.80
		super.piece(kind,p,size,tint,finish,rotation,0)

	func flush_batches() -> void:
		# Separate opposite views: don't submit all the rear monuments
		# when facing the gravity seal (or all the front ones facing back).
		for kind in batches:
			var entries: Array=batches[kind]
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=true
			mm.use_custom_data=true
			if not vista_meshes.has(kind):
				vista_meshes[kind]=mesh_for(kind)
			mm.mesh=vista_meshes[kind]
			mm.instance_count=entries.size()
			for i in range(entries.size()):
				mm.set_instance_transform(i,entries[i][0])
				mm.set_instance_color(i,entries[i][1])
				mm.set_instance_custom_data(i,Color(entries[i][2],0,0,1))
			var node:=MultiMeshInstance3D.new()
			node.name="AncientAbyssStone_%s_%s" % [sector,kind]
			node.multimesh=mm
			node.material_override=vista_mat
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
		batches.clear()
		motion_groups.clear()
		energy_paths.clear()
		sector+=1
