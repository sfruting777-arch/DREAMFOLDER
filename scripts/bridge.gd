extends Node3D

const STONE = preload("res://shaders/stone.gdshader")
const BRIDGE_MOSAIC = preload("res://shaders/bridge_mosaic.gdshader")
const SKY = preload("res://shaders/dream_sky.gdshader")
const CLOUDS = preload("res://shaders/clouds.gdshader")
const CLOUD_SPRITES = preload("res://scripts/cloud_sprites.gd")
const CUMULUS = preload("res://shaders/cumulus.gdshader")
const GUARDIAN_01 = "res://assets/statues/guardian_01.glb"
const GUARDIAN_02 = "res://assets/statues/guardian_02.glb"
const GUARDIAN_03 = "res://assets/statues/guardian_03.glb"
const GUARDIAN_04 = "res://assets/statues/guardian_04.glb"
const NOMAD = preload("res://assets/hero/nomad.gltf")
const NOMAD_EXTRA_MOVES = preload("res://assets/hero/nomad_extra_moves.tres")
const FOLD_SEAL = preload("res://scripts/fold_seal.gd")
const FOLD_MAGIC = preload("res://scripts/fold_magic.gd")
const RUNE_STEP = preload("res://scripts/rune_step.gd")
const TIME_GATE = preload("res://scripts/time_gate.gd")
const GRAVITY_CHAPTER = preload("res://scripts/gravity_chapter.gd")
const ANCIENT_CITY = preload("res://scripts/ancient_city.gd")
const SCENE_AUDIO = preload("res://scripts/scene_audio.gd")
var scene_audio: Node
var fold_magic: Node3D
var magic_deck_materials: Array[ShaderMaterial] = []
var rune_step := RUNE_STEP.new()
var time_gate: TIME_GATE
var gate_cast := false
var gate_camera_blend := 0.0
var portal_fade: ColorRect
var exit_fade := 0.0
# Both physical portals face +Z. Finish the body's crossing before fading.
var portal_entry_kind := 0
var portal_entry_plane_z := 0.0
var portal_entry_done := false
var room_loading := false
const PORTAL_CLEARANCE := 0.86
const PORTAL_WALK_SPEED := 1.75
var gravity: GRAVITY_CHAPTER
var gravity_loading := false
@export var force_web_loading := false
var web_loading_profile := false
var chapter_one_released := false
var loading_label: Label
@export var start_in_gravity := false
# Temporary artwork preview. Only the direct developer entry uses this.
@export var start_in_light_preview := false
var chapter_one_button: Button
var original_world: WorldEnvironment
var original_environment: Environment
var chapter_hidden: Array[Node3D] = []
var chapter_process_modes: Array[int] = []
var chapter_spell_bounds := AABB()


var stone: ShaderMaterial
var dark_stone: ShaderMaterial
var player: CharacterBody3D
var camera: Camera3D
var chronos_camera: Camera3D
var chronos_intro_pose:=Transform3D.IDENTITY
var chronos_intro_fov:=72.0
var camera_pivot: Node3D
var hero: Node3D
var hero_animation: AnimationPlayer
var hero_facing := PI
var hero_state := ""
const HERO_HEIGHT := 1.70
const WALK_SPEED := 1.45475
const WALK_NATIVE_SPEED := 1.21
const CAMERA_DISTANCE := 3.6
const GATE_CAMERA_FOV := 83.0
const GATE_CAMERA_PITCH := 0.11
const GATE_CAMERA_RISE := 3.6
const IDLE_CLIP := "Long_Breathe_and_Look_Around"
const WALK_CLIP := "walking_2_inplace"
const CAST_CLIP := "mage_soell_cast_2"
# Detached panel, rotating around its own center (not a hinge).
var hinge: AnimatableBody3D
var panel_collider: CollisionShape3D
# Separate collision layer so invisible safety rails never block camera rays.
const SAFETY_LAYER := 2
var gap_rails: Array[CollisionShape3D] = []
const PANEL_HIDDEN_Y := -6.3
const PANEL_RAISED_Y := 1.0
const PANEL_FINAL_Y := -0.4
const FOLD_LIFT_TIME := 1.35
const FOLD_TURN_TIME := 1.25
const FOLD_SETTLE_TIME := 0.65
const FOLD_DURATION := FOLD_LIFT_TIME + FOLD_TURN_TIME + FOLD_SETTLE_TIME
var fold_progress := 0.0
var bridge_ready := false
var pitch := -0.22
var yaw := -0.16
var opened := false
var finished := false
var fold_angle := PI * 0.5
const WEB_TOUCH = preload("res://scripts/web_touch_controls.gd")
var web_touch = WEB_TOUCH.new()
var move_id := -1
var look_id := -1
var fold_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var fold_origin := Vector2.ZERO
var hint: Label
var fold_label: Control
var title_label: Label
var camera_debug: Label
var debug_timer := 0.0
var elapsed := 0.0
var cloud_bank: Node3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	web_loading_profile=OS.has_feature("web") or force_web_loading
	if OS.has_feature("web"):
		web_touch.configure()
		get_window().size_changed.connect(clear_touch_state)
	if start_in_gravity and web_loading_profile:
		chapter_one_released=true
	else:
		build_first_chapter()
	build_player()
	build_hud()
	scene_audio = SCENE_AUDIO.new()
	add_child(scene_audio)
	fold_magic = FOLD_MAGIC.new()
	add_child(fold_magic)
	fold_magic.setup(hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D, magic_deck_materials)
	if get_tree().has_meta("dreamfolder_intro_arrival") and not start_in_gravity:
		get_tree().remove_meta("dreamfolder_intro_arrival")
		portal_fade.color.a=1.0
		create_tween().tween_property(portal_fade,"color:a",0.0,.65)
		var guide = preload("res://scripts/intro_controls_hint.gd").new()
		guide.name="IntroGestureGuide"
		add_child(guide)
	if start_in_gravity: start_gravity_test.call_deferred(start_in_light_preview)

func build_first_chapter() -> void:
	rng.seed=7105
	stone=material(Color("#a38b6d"))
	dark_stone=material(Color("#66584c"))
	fold_angle=PI*0.5
	build_environment()
	build_bridge()
	build_statues()
	chapter_one_released=false
	if is_instance_valid(fold_magic): fold_magic.deck_materials=magic_deck_materials

func release_first_chapter() -> void:
	if chapter_one_released: return
	if is_instance_valid(time_gate): time_gate.preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	fold_magic.reset_spell()
	for child in get_children():
		if child is WorldEnvironment or (child is Node3D and child!=player and child!=fold_magic and child!=chronos_camera):
			if child is Node3D: child.hide()
			child.process_mode=Node.PROCESS_MODE_DISABLED
			child.queue_free()
	gap_rails.clear()
	magic_deck_materials.clear()
	fold_magic.deck_materials.clear()
	stone=null
	dark_stone=null
	time_gate=null
	hinge=null
	panel_collider=null
	cloud_bank=null
	original_world=null
	original_environment=null
	chapter_hidden.clear()
	chapter_process_modes.clear()
	chapter_one_released=true

func set_web_loading_caption(message: String) -> void:
	if not web_loading_profile: return
	if not is_instance_valid(loading_label):
		loading_label=Label.new()
		loading_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		loading_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		loading_label.add_theme_font_size_override("font_size",28)
		loading_label.add_theme_color_override("font_color",Color("#e7c88d"))
		loading_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		portal_fade.get_parent().add_child(loading_label)
		loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_label.text=message
	loading_label.visible=not message.is_empty()
	if OS.has_feature("web"):
		var checkpoint:=message if not message.is_empty() else "Chapter II ready"
		JavaScriptBridge.eval("try { sessionStorage.setItem('dreamfolder_diag_stage', " + JSON.stringify(checkpoint) + "); } catch(e) {}")

func material(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE
	m.set_shader_parameter("stone_color", color)
	return m

func bridge_material(center_z: float, folding := false, rim := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = BRIDGE_MOSAIC
	mat.set_shader_parameter("origin_z", center_z)
	mat.set_shader_parameter("folding_panel", folding)
	mat.set_shader_parameter("rim", rim)
	if rim:
		mat.set_shader_parameter("stone_base", Color("#655747"))
	else:
		magic_deck_materials.append(mat)
	return mat

func box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, solid := false) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.position = pos
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat
	holder.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		holder.add_child(body)
		var collision := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		collision.shape = b
		body.add_child(collision)
	return holder

func build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#aa7757")
	# A real inside-facing dome instead of the sky background, which was
	# obscured by fog in the initial Xogot Compatibility playtest.
	var dome := MeshInstance3D.new()
	dome.name = "SunsetDome"
	var sphere := SphereMesh.new()
	sphere.radius = 640.0
	sphere.height = 1280.0
	sphere.radial_segments = 48
	sphere.rings = 24
	dome.mesh = sphere
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY
	dome.material_override = sky_mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a5b6d2")
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#b18d74")
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3(36,12,-92), Vector3.ZERO)
	sun.light_color = Color("#ffcf8f")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	# Keep near cascade distances while extending the last cascade to the city.
	sun.directional_shadow_max_distance = 175.0
	sun.directional_shadow_split_1 = 0.055
	sun.directional_shadow_split_2 = 0.109
	sun.directional_shadow_split_3 = 0.272
	var cloud := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400,1400)
	cloud.mesh = plane
	var cm := ShaderMaterial.new()
	cm.shader = CLOUDS
	var cloud_noise := FastNoiseLite.new()
	cloud_noise.seed = 7105
	cloud_noise.frequency = 0.075
	cloud_noise.fractal_octaves = 3
	var noise_volume := NoiseTexture3D.new()
	noise_volume.width = 64
	noise_volume.height = 64
	noise_volume.depth = 64
	noise_volume.seamless = true
	noise_volume.noise = cloud_noise
	cm.set_shader_parameter("volume_noise", noise_volume)
	cloud.material_override = cm
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)
	cloud.position = Vector3(0,-24,-120)
	build_cloud_banks()
	cloud.extra_cull_margin = 12.0
	# Ornate distant skyline, batched into four mesh groups for mobile.
	var city := ANCIENT_CITY.new()
	city.name = "AncientCloudCity"
	add_child(city)

func build_cloud_banks() -> void:
	cloud_bank = Node3D.new()
	cloud_bank.name = "CumulusBanks"
	add_child(cloud_bank)
	var textures := CLOUD_SPRITES.make_textures()
	if textures.is_empty():
		push_warning("Cloud textures were not decoded; using distant mist only.")
		return
	var mats: Array[ShaderMaterial] = []
	for texture in textures:
		var m := ShaderMaterial.new()
		m.shader = CUMULUS
		m.set_shader_parameter("cloud_texture", texture)
		mats.append(m)
	var crng := RandomNumberGenerator.new()
	crng.seed = 5421
	# Broad near banks sit beside, not across, the traversable bridge.
	for side in [-1.0, 1.0]:
		for lane in range(4):
			for row in range(11):
				var x: float = side * (24.0 + lane * 32.0 + crng.randf_range(-3.0, 5.0))
				var z := 24.0 - row * 23.0 + crng.randf_range(-7.0, 7.0)
				var w := crng.randf_range(26.0, 38.0) + lane * 7.0
				var h := w * crng.randf_range(0.48, 0.61)
				var y := -10.5 - lane * 1.5 + crng.randf_range(-3.0, 2.0)
				var puff := MeshInstance3D.new()
				var quad := QuadMesh.new()
				quad.size = Vector2(w,h)
				puff.mesh = quad
				puff.material_override = mats[crng.randi_range(0,mats.size()-1)]
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cloud_bank.add_child(puff)
				puff.position = Vector3(x,y,z)
				puff.extra_cull_margin = w
	# The cloud deck stretches to the horizon; all banks drift together slowly.

func build_bridge() -> void:
	# Deck surface at y = 0. Eight metre gap from z=-32 to z=-40.
	deck(4.0,-32.0)
	deck(-40.0,-86.0)
	# Cap the rear edge between the two existing side copings. Rotate the
	# same rim mesh/material so its gold inset follows the transverse edge.
	var rear_rim := box(self,Vector3(0,0.12,3.83),Vector3(0.34,0.24,8.32),bridge_material(0.0,false,true),true)
	rear_rim.name = "StartStoneRim"
	rear_rim.rotation.y = PI*0.5
	build_safety_rails()
	hinge = AnimatableBody3D.new()
	hinge.name = "FoldableBridge"
	hinge.sync_to_physics = false
	add_child(hinge)
	hinge.position = Vector3(0,PANEL_HIDDEN_Y,-36)
	box(hinge, Vector3.ZERO,Vector3(9.0,0.80,8.0),bridge_material(-36.0, true))
	panel_collider = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(9,0.8,8)
	panel_collider.shape = shape
	panel_collider.disabled = true
	hinge.add_child(panel_collider)
	# The raised fold should not obscure the nearby guardian's face.
	for part in hinge.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hinge.rotation.x = fold_angle
	# Final landmark: the physical Gates of Time.
	time_gate = TIME_GATE.new()
	time_gate.position = Vector3(0,0,-81)
	add_child(time_gate)

# Invisible, player-only boundaries along the actual deck silhouette.
func safety_rail(label: String, pos: Vector3, size: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = SAFETY_LAYER
	body.collision_mask = 0
	add_child(body)
	body.position = pos
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return collision

func build_safety_rails() -> void:
	# The deck spans x +/-4.5, z +4 to -86. Include the movable span.
	for side in [-1, 1]:
		safety_rail("BridgeSideRail", Vector3(side*4.65,1.0,-41.0), Vector3(0.3,4.0,90.6))
	safety_rail("StartRail", Vector3(0,1.0,3.83), Vector3(9.6,4.0,0.34))
	safety_rail("EndRail", Vector3(0,1.0,-86.15), Vector3(9.6,4.0,0.3))
	# Both lips of the gap stay protected until the slab is fully settled.
	gap_rails.append(safety_rail("NearGapRail", Vector3(0,1.0,-32.15), Vector3(9.6,4.0,0.3)))
	gap_rails.append(safety_rail("FarGapRail", Vector3(0,1.0,-39.85), Vector3(9.6,4.0,0.3)))

func set_gap_rails(enabled: bool) -> void:
	for rail in gap_rails:
		rail.set_deferred("disabled", not enabled)

func deck(start_z: float, end_z: float) -> void:
	var length := start_z-end_z
	var center := (start_z+end_z)*0.5
	box(self,Vector3(0,-0.65,center),Vector3(9,1.3,length),bridge_material(center),true)
	for side in [-1,1]:
		box(self,Vector3(side*4.33,0.12,center),Vector3(0.34,0.24,length),bridge_material(center, false, true),true)
	var count := int(length/3.0)
	for i in range(count):
		var z := start_z-3.0*i-1.5
		if i % 3 == 0:
			box(self,Vector3(0,-3.1,z),Vector3(7.5,4.0,1.0),dark_stone)

func build_statues() -> void:
	# Four unique guardians at a 20 m interval.
	var models: Array[PackedScene] = [load(GUARDIAN_01) as PackedScene, load(GUARDIAN_02) as PackedScene, load(GUARDIAN_03) as PackedScene, load(GUARDIAN_04) as PackedScene]
	var names := ["Guardian01_Gravity", "Guardian02_Time", "Guardian03_Space", "Guardian04_Infinity"]
	for i in range(models.size()):
		var base := Node3D.new()
		add_child(base)
		base.position = Vector3(-10.8,-1.1,-7.0-i*20.0)
		base.rotation.y = deg_to_rad(78.0)
		box(base,Vector3(0,-0.8,0),Vector3(8,1.6,6.7),dark_stone)
		# Meshy models share +Z face direction and identical normalized height.
		var guardian := models[i].instantiate() as Node3D
		guardian.name = names[i]
		base.add_child(guardian)
		var model_scale := 11.5 / 0.999512
		guardian.scale = Vector3.ONE * model_scale
		guardian.position.y = 0.499756 * model_scale
		if i >= 2:
			stabilize_guardian_shadows(guardian, i)

func stabilize_guardian_shadows(guardian: Node3D, guardian_index: int) -> void:
	# Use static, baked sun visibility in the direct-light shader, rather than
	# the renderer's camera-dependent shadow maps or ambient-occlusion channel.
	var visibility: Texture2D = preload("res://assets/statues/guardian_03_sun_visibility.png") if guardian_index == 2 else preload("res://assets/statues/guardian_04_sun_visibility.png")
	var meshes := guardian.find_children("*", "MeshInstance3D", true, false)
	if guardian is MeshInstance3D:
		meshes.push_front(guardian)
	for part in meshes:
		var mesh_instance := part as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface in range(mesh_instance.mesh.get_surface_count()):
			var original := mesh_instance.get_active_material(surface) as BaseMaterial3D
			if original == null:
				continue
			var fixed_sun := ShaderMaterial.new()
			fixed_sun.shader = preload("res://shaders/guardian_static_sun.gdshader")
			fixed_sun.set_shader_parameter("stone_albedo", original.albedo_texture)
			fixed_sun.set_shader_parameter("stone_orm", original.roughness_texture)
			fixed_sun.set_shader_parameter("stone_normal", original.normal_texture)
			fixed_sun.set_shader_parameter("sun_visibility_map", visibility)
			mesh_instance.set_surface_override_material(surface, fixed_sun)

func build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Dreamer"
	player.collision_mask = 1 | SAFETY_LAYER
	add_child(player)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.72
	collider.shape = capsule
	player.add_child(collider)
	# The imported model has 1.75 m height, with its origin at the feet.
	hero = Node3D.new()
	hero.name = "SunlitNomad"
	player.add_child(hero)
	hero.position.y = -capsule.height*0.5
	var model := NOMAD.instantiate() as Node3D
	model.scale = Vector3.ONE*(HERO_HEIGHT/1.75)
	hero.add_child(model)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	hero_animation = players[0] as AnimationPlayer
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	tune_hero_animations(skeleton)
	hero_animation.get_animation(IDLE_CLIP).loop_mode = Animation.LOOP_LINEAR
	hero_animation.get_animation(WALK_CLIP).loop_mode = Animation.LOOP_LINEAR
	hero_animation.get_animation(CAST_CLIP).loop_mode = Animation.LOOP_NONE
	camera_pivot = Node3D.new()
	player.add_child(camera_pivot)
	camera_pivot.position = Vector3(0,0.43,0)
	camera = Camera3D.new()
	camera_pivot.add_child(camera)
	camera.position = Vector3(0,0,CAMERA_DISTANCE)
	camera.fov = 72
	camera.far = 850.0
	camera.current = true
	chronos_camera=Camera3D.new()
	chronos_camera.name="ChronosCinematicCamera"
	chronos_camera.far=camera.far
	chronos_camera.cull_mask=camera.cull_mask & ~GRAVITY_CHAPTER.ORBIT_CINEMATIC_EXCLUSION_LAYER
	add_child(chronos_camera)
	reset_player()

# Edit local copies of imported clips; preserve the source rig and other moves.
func tune_hero_animations(skeleton: Skeleton3D) -> void:
	var source_library := hero_animation.get_animation_library("")
	var local_library := AnimationLibrary.new()
	for clip_name in source_library.get_animation_list():
		var clip := source_library.get_animation(clip_name)
		if clip_name == IDLE_CLIP or clip_name == CAST_CLIP:
			clip = clip.duplicate() as Animation
		local_library.add_animation(clip_name, clip)
	for clip_name in NOMAD_EXTRA_MOVES.get_animation_list():
		local_library.add_animation(clip_name, NOMAD_EXTRA_MOVES.get_animation(clip_name).duplicate() as Animation)
	hero_animation.remove_animation_library("")
	hero_animation.add_animation_library("", local_library)
	var idle := hero_animation.get_animation(IDLE_CLIP)
	for track in range(idle.get_track_count()):
		var bone_name := String(idle.track_get_path(track).get_concatenated_subnames())
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var joint := bone_name.trim_prefix("mixamorig_")
		var planted := joint in ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
		var torso := joint in ["Spine", "Spine1", "Spine2", "Neck", "Head"]
		var rest := skeleton.get_bone_rest(bone)
		if idle.track_get_type(track) == Animation.TYPE_POSITION_3D and planted:
			for key in range(idle.track_get_key_count(track)):
				idle.track_set_key_value(track, key, rest.origin)
		elif idle.track_get_type(track) == Animation.TYPE_ROTATION_3D and (planted or torso):
			var upright := rest.basis.get_rotation_quaternion().normalized()
			var center := rotation_center(idle, track)
			for key in range(idle.track_get_key_count(track)):
				var pose: Quaternion = idle.track_get_key_value(track, key)
				# Keep feet planted; preserve soft breathing and head motion.
				var amount := 0.0 if planted else (0.45 if joint in ["Neck", "Head"] else 0.25)
				var motion := (center.inverse() * pose).normalized()
				idle.track_set_key_value(track, key, (upright * Quaternion.IDENTITY.slerp(motion, amount)).normalized())


	# Reduce only the upper-body motion of the approved walk.
	var walk := hero_animation.get_animation(WALK_CLIP)
	for track in range(walk.get_track_count()):
		if walk.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var joint := String(walk.track_get_path(track).get_concatenated_subnames()).trim_prefix("mixamorig_")
		var amount := 1.0
		if joint in ["LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]:
			amount = 0.60
		elif joint in ["Spine", "Spine1", "Spine2"]:
			amount = 0.80
		if amount == 1.0:
			continue
		var center := rotation_center(walk, track)
		var inward := Quaternion.IDENTITY
		# Keep upper arms near the torso, with clearance for the robe.
		if joint in ["LeftArm", "RightArm"]:
			var bone := skeleton.find_bone("mixamorig_" + joint)
			var parent := skeleton.get_bone_parent(bone)
			var parent_basis := skeleton.get_bone_global_rest(parent).basis.orthonormalized()
			var local_axis := (parent_basis.inverse() * Vector3.FORWARD).normalized()
			inward = Quaternion(local_axis, deg_to_rad(4.0 if joint == "LeftArm" else -4.0))
		# A small outward forearm offset keeps the fingers off the robe.
		if joint in ["LeftForeArm", "RightForeArm"]:
			var bone := skeleton.find_bone("mixamorig_" + joint)
			var parent := skeleton.get_bone_parent(bone)
			var parent_basis := skeleton.get_bone_global_rest(parent).basis.orthonormalized()
			var local_axis := (parent_basis.inverse() * Vector3.FORWARD).normalized()
			inward = Quaternion(local_axis, deg_to_rad(-3.0 if joint == "LeftForeArm" else 3.0))
		# Lower the raised clavicles without rotating the entire arm inward again.
		var shoulder_offset := Quaternion.IDENTITY
		if joint in ["LeftShoulder", "RightShoulder", "LeftArm", "RightArm"]:
			var left := joint.begins_with("Left")
			var shoulder := skeleton.find_bone("mixamorig_LeftShoulder" if left else "mixamorig_RightShoulder")
			var shoulder_basis := skeleton.get_bone_global_rest(shoulder).basis.orthonormalized()
			var axis := (shoulder_basis.inverse() * Vector3.FORWARD).normalized()
			shoulder_offset = Quaternion(axis, deg_to_rad(5.0 if left else -17.0))
		for key in range(walk.track_get_key_count(track)):
			var pose: Quaternion = walk.track_get_key_value(track, key)
			var adjusted := (inward * center.slerp(pose.normalized(), amount)).normalized()
			if joint in ["LeftShoulder", "RightShoulder"]:
				adjusted = adjusted * shoulder_offset
			elif joint in ["LeftArm", "RightArm"]:
				adjusted = shoulder_offset.inverse() * adjusted
			walk.track_set_key_value(track, key, adjusted.normalized())


	# The original loop ends in a different right-foot contact pose. Bridge
	# only the short seam using matched endpoint velocities, not leg IK.
	stitch_walk_loop(walk)
	soften_walk_crouch(walk, skeleton)
	stabilize_walk_torso(walk, skeleton)

func stitch_walk_loop(clip: Animation) -> void:
	for track in range(clip.get_track_count()):
		var kind := clip.track_get_type(track)
		if kind not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			continue
		var count := clip.track_get_key_count(track)
		if count < 9:
			continue
		var left := count - 4
		var right := 3
		var start := clip.track_get_key_time(track, left)
		var finish := clip.length + clip.track_get_key_time(track, right)
		var span := finish - start
		var dt_a := start - clip.track_get_key_time(track, left - 1)
		var dt_b := clip.track_get_key_time(track, right + 1) - clip.track_get_key_time(track, right)
		if span <= 0.0 or dt_a <= 0.0 or dt_b <= 0.0:
			continue
		var a: Variant = clip.track_get_key_value(track, left)
		var b: Variant = clip.track_get_key_value(track, right)
		var pre: Variant = clip.track_get_key_value(track, left - 1)
		var post: Variant = clip.track_get_key_value(track, right + 1)
		for key in range(count):
			if key >= right and key <= left:
				continue
			var time := clip.track_get_key_time(track, key)
			if key < right:
				time += clip.length
			var t := clampf((time - start) / span, 0.0, 1.0)
			var value: Variant
			if kind == Animation.TYPE_ROTATION_3D:
				var c: Quaternion = a.slerp(pre, -span / (3.0 * dt_a))
				var d: Quaternion = b.slerp(post, -span / (3.0 * dt_b))
				var ab: Quaternion = a.slerp(c, t)
				var bc := c.slerp(d, t)
				var cd: Quaternion = d.slerp(b, t)
				value = ab.slerp(bc, t).slerp(bc.slerp(cd, t), t).normalized()
			else:
				var va: Vector3 = (a - pre) * (span / dt_a)
				var vb: Vector3 = (post - b) * (span / dt_b)
				var t2 := t * t
				var t3 := t2 * t
				value = a * (2.0*t3-3.0*t2+1.0) + va * (t3-2.0*t2+t) + b * (-2.0*t3+3.0*t2) + vb * (t3-t2)
			clip.track_set_key_value(track, key, value)


# Bake a modest pelvis lift into the walk and solve both legs to their
# original ankle positions. Nothing runs per-frame during gameplay.
func soften_walk_crouch(clip: Animation, skeleton: Skeleton3D) -> void:
	var hips := skeleton.find_bone("mixamorig_Hips")
	var hip_track := clip.find_track(NodePath("Armature/Skeleton3D:mixamorig_Hips"), Animation.TYPE_POSITION_3D)
	var legs: Array = []
	for side in ["Left", "Right"]:
		var bones: Array[int] = []
		var tracks: Array[int] = []
		for suffix in ["UpLeg", "Leg", "Foot"]:
			var name: String = "mixamorig_" + side + suffix
			bones.append(skeleton.find_bone(name))
			tracks.append(clip.find_track(NodePath("Armature/Skeleton3D:" + name), Animation.TYPE_ROTATION_3D))
		legs.append([bones, tracks])
	var frames := clip.track_get_key_count(hip_track)
	var changes: Array = []
	var limits: Array[float] = []
	hero_animation.play(WALK_CLIP)
	for key in range(frames):
		hero_animation.seek(clip.track_get_key_time(hip_track, key), true)
		skeleton.force_update_all_bone_transforms()
		var hip_pose := skeleton.get_bone_global_pose(hips)
		var neutral_y := skeleton.get_bone_global_rest(hips).origin.y
		var lift := maxf(0.0, (neutral_y - hip_pose.origin.y) * 0.55)
		for leg in legs:
			var a := skeleton.get_bone_global_pose(leg[0][0]).origin
			var b := skeleton.get_bone_global_pose(leg[0][1]).origin
			var c := skeleton.get_bone_global_pose(leg[0][2]).origin
			var length_a := a.distance_to(b)
			var length_b := b.distance_to(c)
			# Reserve a little bend so the knee never snaps straight.
			var reach := sqrt(length_a*length_a + length_b*length_b + 2.0*length_a*length_b*cos(deg_to_rad(20.0)))
			var offset := a - c
			var cap := sqrt(maxf(0.0, reach*reach-offset.x*offset.x-offset.z*offset.z)) - offset.y
			lift = minf(lift, maxf(0.0, cap)*0.9)
		limits.append(lift)
	# Plan a smooth, conservative correction across the entire cycle.
	# A two-frame minimum envelope followed by a triangular average
	# cannot exceed the original reach limit at any frame.
	var cycle := frames - 1
	var envelope: Array[float] = []
	for key in range(cycle):
		var value := limits[key]
		for offset in range(-2, 3):
			value = minf(value, limits[posmod(key + offset, cycle)])
		envelope.append(value)
	for key in range(frames):
		hero_animation.seek(clip.track_get_key_time(hip_track, key), true)
		skeleton.force_update_all_bone_transforms()
		var lift := 0.0
		for offset in range(-2, 3):
			lift += envelope[posmod(key + offset, cycle)] * float(3 - absi(offset)) / 9.0
		var delta := Vector3.UP * lift
		var hip_parent := skeleton.get_bone_parent(hips)
		var hip_local := skeleton.get_bone_pose_position(hips)
		if hip_parent >= 0:
			hip_local += skeleton.get_bone_global_pose(hip_parent).basis.inverse() * delta
		else:
			hip_local += delta
		var row: Array = [[hip_track, hip_local]]
		for leg in legs:
			var bones: Array = leg[0]
			var tracks: Array = leg[1]
			var a := skeleton.get_bone_global_pose(bones[0])
			var b := skeleton.get_bone_global_pose(bones[1])
			var c := skeleton.get_bone_global_pose(bones[2])
			var target_a := a.origin + delta
			var axis := (c.origin-target_a).normalized()
			var distance := target_a.distance_to(c.origin)
			var la := a.origin.distance_to(b.origin)
			var lb := b.origin.distance_to(c.origin)
			var along := (la*la-lb*lb+distance*distance)/(2.0*distance)
			var old_axis := (c.origin-a.origin).normalized()
			var bend := (b.origin-a.origin-old_axis*(b.origin-a.origin).dot(old_axis)).normalized()
			bend = (bend-axis*bend.dot(axis)).normalized()
			var target_b := target_a + axis*along + bend*sqrt(maxf(0.0,la*la-along*along))
			var a_basis := Basis(Quaternion((b.origin-a.origin).normalized(),(target_b-target_a).normalized()))*a.basis.orthonormalized()
			var b_basis := Basis(Quaternion((c.origin-b.origin).normalized(),(c.origin-target_b).normalized()))*b.basis.orthonormalized()
			var parent_basis := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bones[0])).basis.orthonormalized()
			row.append([tracks[0], (parent_basis.inverse()*a_basis).get_rotation_quaternion().normalized()])
			row.append([tracks[1], (a_basis.inverse()*b_basis).get_rotation_quaternion().normalized()])
			row.append([tracks[2], (b_basis.inverse()*c.basis.orthonormalized()).get_rotation_quaternion().normalized()])
		changes.append(row)
	hero_animation.stop()
	for key in range(frames):
		for change in changes[key]:
			clip.track_set_key_value(change[0], key, change[1])


# Reduce the lateral swing of the upper body only. Keep the pelvis/legs
# and the previously corrected global head orientation intact.
func stabilize_walk_torso(clip: Animation, skeleton: Skeleton3D) -> void:
	var spine := skeleton.find_bone("mixamorig_Spine")
	var neck := skeleton.find_bone("mixamorig_Neck")
	var head := skeleton.find_bone("mixamorig_Head")
	var spine_track := clip.find_track(NodePath("Armature/Skeleton3D:mixamorig_Spine"), Animation.TYPE_ROTATION_3D)
	var head_track := clip.find_track(NodePath("Armature/Skeleton3D:mixamorig_Head"), Animation.TYPE_ROTATION_3D)
	var count := clip.track_get_key_count(spine_track)
	var mean_x := 0.0
	hero_animation.play(WALK_CLIP)
	for key in range(count-1):
		hero_animation.seek(clip.track_get_key_time(spine_track, key), true)
		skeleton.force_update_all_bone_transforms()
		mean_x += skeleton.get_bone_global_pose(neck).origin.x / float(count-1)
	var spines: Array[Quaternion] = []
	var heads: Array[Quaternion] = []
	for key in range(count):
		hero_animation.seek(clip.track_get_key_time(spine_track, key), true)
		skeleton.force_update_all_bone_transforms()
		var pivot := skeleton.get_bone_global_pose(spine).origin
		var n := skeleton.get_bone_global_pose(neck).origin
		var relative := n - pivot
		var target_x := relative.x - (n.x - mean_x) * 0.40
		var radius := Vector2(relative.x, relative.y).length()
		var angle := atan2(relative.x, relative.y) - asin(clampf(target_x/radius, -1.0, 1.0))
		var correction := Basis(Vector3.BACK, clampf(angle, deg_to_rad(-7.0), deg_to_rad(7.0)))
		var spine_parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(spine)).basis.orthonormalized()
		var head_parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(head)).basis.orthonormalized()
		var spine_pose := skeleton.get_bone_pose_rotation(spine)
		var head_pose := skeleton.get_bone_pose_rotation(head)
		spines.append((spine_parent.inverse()*correction*spine_parent*Basis(spine_pose)).get_rotation_quaternion().normalized())
		heads.append((head_parent.inverse()*correction.inverse()*head_parent*Basis(head_pose)).get_rotation_quaternion().normalized())
	hero_animation.stop()
	for key in range(count):
		clip.track_set_key_value(spine_track, key, spines[key])
		clip.track_set_key_value(head_track, key, heads[key])


func rotation_center(clip: Animation, track: int) -> Quaternion:
	var center: Quaternion = clip.track_get_key_value(track, 0)
	center = center.normalized()
	for key in range(1, clip.track_get_key_count(track)):
		var pose: Quaternion = clip.track_get_key_value(track, key)
		center = center.slerp(pose.normalized(), 1.0 / float(key + 1)).normalized()
	return center

func reset_player() -> void:
	web_touch.clear()
	rune_step.reset()
	for mat in magic_deck_materials:
		mat.set_shader_parameter("foot_pulse",rune_step.pulse)
	if is_instance_valid(scene_audio): scene_audio.reset_audio()
	player.position = Vector3(1.2,1.05,0.6)
	player.velocity = Vector3.ZERO
	yaw = -0.16
	pitch = -0.22
	player.rotation.y = yaw
	hero_facing = yaw + PI
	hero.rotation.y = PI
	gate_camera_blend = 0.0
	camera_pivot.position = Vector3(0,0.43,0)
	camera_pivot.rotation = Vector3(pitch,0,0)
	camera.position.z = CAMERA_DISTANCE
	camera.fov = 72.0
	hero_state = ""
	play_hero(IDLE_CLIP, 1.0)
	move_id = -1
	look_id = -1
	fold_id = -1
	move_vector = Vector2.ZERO

# Temporary development entry point; the complete Chapter I is still playable.
func start_gravity_test(light_preview: bool=false) -> void:
	if is_instance_valid(gravity): return
	finished=true
	exit_fade=1.0
	portal_fade.color.a=1.0
	enter_gravity_chapter(light_preview)

func reset_current_chapter() -> void:
	if portal_entry_kind!=0 or gravity_loading: return
	if web_loading_profile and is_instance_valid(gravity):
		restart_web_chapter(false)
		return
	var was_gravity:=is_instance_valid(gravity)
	reset_level()
	if was_gravity: start_gravity_test.call_deferred(start_in_gravity and start_in_light_preview)

func reset_level() -> void:
	if portal_entry_kind!=0 or gravity_loading: return
	if web_loading_profile and is_instance_valid(gravity):
		restart_web_chapter(true)
		return
	if is_instance_valid(gravity):
		leave_gravity_chapter()
	gravity_loading=false
	gate_cast = false
	gate_camera_blend = 0.0
	exit_fade = 0.0
	if is_instance_valid(portal_fade): portal_fade.color.a = 0.0
	if is_instance_valid(time_gate): time_gate.reset()
	opened = false
	finished = false
	fold_progress = 0.0
	bridge_ready = false
	if is_instance_valid(fold_magic): fold_magic.reset_spell()
	panel_collider.set_deferred("disabled", true)
	set_gap_rails(true)
	fold_angle = PI * 0.5
	hinge.position.y = PANEL_HIDDEN_Y
	hinge.rotation.x = fold_angle
	reset_player()

func can_fold() -> bool:
	return player.position.z < -24.0 and player.position.z > -43.0

func can_open_gate() -> bool:
	return is_instance_valid(time_gate) and bridge_ready and not finished and not time_gate.opening and not time_gate.opened and player.position.z <= RUNE_STEP.CENTERS[3]+2.1 and player.position.z > -80.0 and absf(player.position.x)<3.5

func request_action() -> void:
	if portal_entry_kind!=0: return
	if is_instance_valid(gravity):
		if gravity.begin(player.global_position):
			if gravity.active==5:
				chronos_intro_pose=camera.global_transform
				chronos_intro_fov=camera.fov
				clear_touch_state()
			player.velocity=Vector3.ZERO
			var target:=gravity.action_anchor()-player.global_position
			hero_facing=atan2(target.x,target.z)
			hero_state=""
			play_hero(CAST_CLIP,1.0)
			fold_magic.begin_spell(gravity.action_anchor(),false)
			if gravity.cinematic(): scene_audio.play_gate()
			else: scene_audio.play_spell()
		return
	if can_open_gate():
		gate_cast = true
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		hero_facing = atan2(-player.position.x,-81.0-player.position.z)
		play_hero(CAST_CLIP,1.0)
		time_gate.begin()
		scene_audio.play_gate()
		fold_magic.begin_spell(time_gate.to_global(time_gate.medallion.position),false)
	else:
		request_fold()

func request_fold() -> void:
	if not finished and can_fold() and not opened:
		opened = true
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		hero_facing = atan2(-player.position.x,-36.0-player.position.z)
		play_hero(CAST_CLIP, 1.0)
		fold_magic.begin_spell()
		scene_audio.play_spell()

func play_hero(clip: String, rate: float) -> void:
	if hero_state != clip:
		hero_state = clip
		hero_animation.speed_scale = 1.0
		hero_animation.play(clip, 0.32 if clip == WALK_CLIP else 0.14)
	hero_animation.speed_scale = rate

func update_hero(direction: Vector3, delta: float) -> void:
	var speed := Vector2(player.velocity.x,player.velocity.z).length()
	if not is_instance_valid(gravity) and is_instance_valid(time_gate) and time_gate.opening:
		# The original casting clip plays once; let the hero breathe while
		# the already-charged mechanism finishes folding on its own.
		if time_gate.age > hero_animation.get_animation(CAST_CLIP).length + 0.12:
			play_hero(IDLE_CLIP,1.0)
	elif not is_instance_valid(gravity) and opened and not bridge_ready:
		pass
	elif direction.length_squared() > 0.01 and speed > 0.1:
		hero_facing = lerp_angle(hero_facing,atan2(direction.x,direction.z),minf(1.0,delta*11.0))
		play_hero(WALK_CLIP,clampf(speed/WALK_NATIVE_SPEED,0.7,2.5))
	elif speed > 0.12:
		play_hero(WALK_CLIP,clampf(speed/WALK_NATIVE_SPEED,0.65,2.5))
	else:
		play_hero(IDLE_CLIP,1.0)
	hero.rotation.y = hero_facing-yaw

# Fit the whole gate, including its widest separation and raised medallion.
# Camera FOV is vertical (KEEP_HEIGHT); portrait devices need a longer shot.
func gate_shot_distance(anchor: Vector3, shot_basis: Basis, aspect: float) -> float:
	var tan_v := tan(deg_to_rad(GATE_CAMERA_FOV*0.5))*0.88
	var tan_h := tan_v*maxf(aspect,0.25)
	var inverse := shot_basis.inverse()
	var distance := CAMERA_DISTANCE
	for x in [-7.8,7.8]:
		for y in [0.0,15.0]:
			for z in [-3.4,3.4]:
				var p := inverse*(time_gate.to_global(Vector3(x,y,z))-anchor)
				distance=maxf(distance,p.z+maxf(absf(p.x)/tan_h,absf(p.y)/tan_v))
	# Keep the hero's feet and raised hands within the same wide shot.
	for x in [-0.8,0.8]:
		for y in [-0.87,1.15]:
			var p := inverse*(player.global_position+Vector3(x,y,0)-anchor)
			distance=maxf(distance,p.z+maxf(absf(p.x)/tan_h,absf(p.y)/tan_v))
	return distance

func update_follow_camera(delta: float) -> void:
	# Hold the wide framing until the portal has fully opened; use one eased
	# blend for position, orientation, and FOV so the return is just as smooth.
	var target := 1.0 if time_gate.opening else 0.0
	var transition := 0.80 if time_gate.opening else 1.35
	gate_camera_blend=move_toward(gate_camera_blend,target,delta/transition)
	var blend := smoothstep(0.0,1.0,gate_camera_blend)
	var camera_distance := CAMERA_DISTANCE
	var normal_pivot := Vector3(0,0.43,0)
	if blend>0.0:
		var anchor := Vector3(time_gate.global_position.x,player.global_position.y+GATE_CAMERA_RISE,player.global_position.z)
		var wide_yaw := time_gate.global_rotation.y
		var shot_basis := Basis(Vector3.UP,wide_yaw)*Basis(Vector3.RIGHT,GATE_CAMERA_PITCH)
		var size := get_viewport().get_visible_rect().size
		var aspect := size.x/maxf(size.y,1.0)
		var wide_distance := gate_shot_distance(anchor,shot_basis,aspect)
		camera_pivot.position=normal_pivot.lerp(player.to_local(anchor),blend)
		camera_pivot.rotation=Vector3(lerpf(pitch,GATE_CAMERA_PITCH,blend),lerp_angle(0.0,wide_yaw-yaw,blend),0)
		camera_distance=lerpf(CAMERA_DISTANCE,wide_distance,blend)
	else:
		camera_pivot.position=normal_pivot
		camera_pivot.rotation=Vector3(pitch,0,0)
	camera.fov=lerpf(72.0,GATE_CAMERA_FOV,blend)
	var start := camera_pivot.global_position
	var end := camera_pivot.to_global(Vector3(0,0,camera_distance))
	var ray := PhysicsRayQueryParameters3D.create(start,end,1,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var desired := camera_distance
	if not hit.is_empty():
		desired = maxf(0.25,start.distance_to(hit.position)-0.18)
	if desired < camera.position.z or (blend>0.0 and hit.is_empty()):
		camera.position.z = desired
	else:
		camera.position.z = lerpf(camera.position.z,desired,minf(delta*10.0,1.0))

func update_floating_bridge(delta: float) -> void:
	if not opened or bridge_ready:
		return
	fold_progress = minf(fold_progress + delta, FOLD_DURATION)
	if fold_progress < FOLD_LIFT_TIME:
		# Raise vertically, clear of both banks, with no attachment.
		var t := smoothstep(0.0,1.0,fold_progress/FOLD_LIFT_TIME)
		hinge.position.y = lerpf(PANEL_HIDDEN_Y,PANEL_RAISED_Y,t)
		fold_angle = PI * 0.5
	elif fold_progress < FOLD_LIFT_TIME + FOLD_TURN_TIME:
		# Rotate around the slab's own center while hovering above the gap.
		var t := smoothstep(0.0,1.0,(fold_progress-FOLD_LIFT_TIME)/FOLD_TURN_TIME)
		hinge.position.y = PANEL_RAISED_Y
		fold_angle = lerpf(PI * 0.5,0.0,t)
	else:
		# Lower the horizontal surface precisely into the existing deck.
		var t := smoothstep(0.0,1.0,(fold_progress-FOLD_LIFT_TIME-FOLD_TURN_TIME)/FOLD_SETTLE_TIME)
		hinge.position.y = lerpf(PANEL_RAISED_Y,PANEL_FINAL_Y,t)
		fold_angle = 0.0
	hinge.rotation.x = fold_angle
	if fold_progress >= FOLD_DURATION:
		hinge.position.y = PANEL_FINAL_Y
		hinge.rotation.x = 0.0
		panel_collider.set_deferred("disabled", false)
		set_gap_rails(false)
		bridge_ready = true

func make_label(text_value: String, size: int) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("#f1e6d2"))
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.85))
	l.add_theme_constant_override("shadow_offset_x",1)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	portal_fade = ColorRect.new()
	portal_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portal_fade.color = Color(0.0,0.0,0.0,0.0)
	var fade_layer:=CanvasLayer.new()
	fade_layer.layer=100
	add_child(fade_layer)
	fade_layer.add_child(portal_fade)
	portal_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label=make_label("D R E A M F O L D E R   /   I",22)
	root.add_child(title_label)
	title_label.position=Vector2(28,20)
	camera_debug=make_label("",19)
	root.add_child(camera_debug)
	camera_debug.position=Vector2(28,56)
	update_camera_debug()
	var reset := Button.new()
	reset.text="RESET"
	reset.focus_mode=Control.FOCUS_NONE
	root.add_child(reset)
	reset.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	reset.position -= Vector2(120,-20)
	reset.size=Vector2(96,42)
	reset.pressed.connect(reset_current_chapter)
	chapter_one_button=Button.new()
	chapter_one_button.text="I"
	chapter_one_button.focus_mode=Control.FOCUS_NONE
	chapter_one_button.tooltip_text="Return to Chapter I"
	root.add_child(chapter_one_button)
	chapter_one_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	chapter_one_button.position-=Vector2(180,-20)
	chapter_one_button.size=Vector2(48,42)
	chapter_one_button.pressed.connect(reset_level)
	chapter_one_button.hide()
	hint=make_label("",23)
	root.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left=-350
	hint.offset_right=350
	hint.offset_top=-100
	hint.offset_bottom=-52
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	fold_label=FOLD_SEAL.new()
	root.add_child(fold_label)
	fold_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	fold_label.size=Vector2(220,220)
	fold_label.hide()
	var controls := make_label("LEFT: WALK     RIGHT: LOOK",16)
	root.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left=28
	controls.offset_top=-45
	controls.offset_right=350
	controls.offset_bottom=-12

func clear_touch_state() -> void:
	web_touch.clear()
	move_id = -1
	look_id = -1
	fold_id = -1
	move_vector = Vector2.ZERO
	if is_instance_valid(player):
		player.velocity.x = 0.0
		player.velocity.z = 0.0

func _notification(what: int) -> void:
	# iOS can suspend the app without delivering touch-up events.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		clear_touch_state()
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func update_fold_seal(available: bool) -> void:
	# The gravity control belongs to the circle, not a particular camera
	# direction. It remains tappable even while facing the opposite city.
	var gravity_circle:=is_instance_valid(gravity) and gravity.stage>=2
	var time_control:=is_instance_valid(gravity) and gravity.can_awaken_time(player.global_position)
	# Retain the currently drawn glyph during its fade-out. Replacing it
	# as soon as can_act becomes false flashes the inversion seal for a frame.
	if available:
		fold_label.gravity_mode=gravity_circle and not time_control
	var puzzle_control:=is_instance_valid(gravity) and gravity.puzzle_available()
	if puzzle_control or gravity_circle:
		fold_label.gravity_to_light=not gravity.flipped
		var rect:=get_viewport().get_visible_rect()
		var button_size:=clampf(rect.size.x*0.21,115.0,176.0)
		fold_label.size=Vector2.ONE*button_size
		fold_label.position=Vector2(rect.get_center().x-button_size*0.5,rect.end.y-124.0-button_size)
		fold_label.set_available(available)
		return
	# Project a fixed world-space point above the open gap. The seal faces the
	# camera and is tappable only while its anchor is in view.
	var anchor := gravity.action_anchor() if is_instance_valid(gravity) else (Vector3(0.0,3.0,-80.4) if can_open_gate() else Vector3(0.0,1.65,-36.0))
	var in_view := available and not camera.is_position_behind(anchor)
	if in_view:
		var center := camera.unproject_position(anchor)
		var top := camera.unproject_position(anchor+Vector3.UP*1.0)
		var diameter := clampf(center.distance_to(top)*2.15,145.0,265.0)
		var viewport_rect := get_viewport().get_visible_rect()
		in_view = viewport_rect.grow(-diameter*0.2).has_point(center)
		if in_view:
			fold_label.size=Vector2.ONE*diameter
			fold_label.position=center-fold_label.size*0.5
	fold_label.set_available(in_view)

func fold_hit(pos: Vector2) -> bool:
	if is_instance_valid(gravity):
		return is_instance_valid(fold_label) and fold_label.available and gravity.can_act(player.global_position) and fold_label.get_global_rect().has_point(pos)
	return is_instance_valid(fold_label) and fold_label.available and ((can_fold() and not opened and not finished) or can_open_gate()) and fold_label.get_global_rect().has_point(pos)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(player) or portal_entry_kind!=0 or gravity_loading or (chapter_one_released and not is_instance_valid(gravity)): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F: request_action()
		if event.keycode == KEY_R: reset_current_chapter()
		if event.keycode == KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if OS.has_feature("web"):
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			_web_touch_input(event)
			return
		if event is InputEventMouse and web_touch.suppress_mouse(event): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var vs := get_viewport().get_visible_rect().size
		if fold_hit(event.position):
			request_action()
		elif not (event.position.x>vs.x-185 and event.position.y<80):
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative,0.0024)
	if event is InputEventScreenTouch:
		var vs := get_viewport().get_visible_rect().size
		if event.pressed:
			# A fresh press with a reused touch index must not inherit a stale gesture.
			if event.index == move_id:
				move_id = -1
				move_vector = Vector2.ZERO
			if event.index == look_id: look_id = -1
			if event.index == fold_id: fold_id = -1
			if is_instance_valid(gravity) and chapter_one_button.get_global_rect().has_point(event.position):
				reset_level()
				return
			if event.position.x>vs.x-125 and event.position.y<80:
				reset_current_chapter()
				return
			if fold_hit(event.position):
				fold_id=event.index
				fold_origin=event.position
			elif event.position.x<vs.x*0.5:
				if move_id==-1:
					move_id=event.index
					move_origin=event.position
			else:
				# A new right-side press always reclaims camera control.
				look_id=event.index
		else:
			if event.index==move_id:
				move_id=-1
				move_vector=Vector2.ZERO
			if event.index==look_id: look_id=-1
			if event.index==fold_id:
				if not event.canceled: request_action()
				fold_id=-1
	if event is InputEventScreenDrag:
		if event.index==move_id:
			move_vector=((event.position-move_origin)/75.0).limit_length(1.0)
		elif event.index==look_id:
			look(event.relative,0.0035)
		elif event.index==fold_id:
			if absf(event.position.y-fold_origin.y)>30:
				request_action()
		elif event.position.x>=get_viewport().get_visible_rect().size.x*0.5:
			# Some host overlays swallow the initial press after resuming.
			# Recover the look gesture from an otherwise unclaimed drag.
			look_id=event.index
			look(event.relative,0.0035)

func _web_touch_input(event: InputEvent) -> void:
	var vs := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			if is_instance_valid(gravity) and chapter_one_button.get_global_rect().has_point(event.position):
				clear_touch_state()
				reset_level()
				return
			if event.position.x>vs.x-125 and event.position.y<80:
				clear_touch_state()
				reset_current_chapter()
				return
			web_touch.press(event.index,event.position,vs,fold_hit(event.position))
			move_vector=web_touch.move_vector
		else:
			var activate: bool=web_touch.release(event.index,event.canceled)
			move_vector=web_touch.move_vector
			if activate: request_action()
	elif event is InputEventScreenDrag:
		var motion: Vector2=web_touch.drag(event.index,event.position,vs)
		move_vector=web_touch.move_vector
		if motion!=Vector2.ZERO: look(motion,0.0035)
		if web_touch.action_drag(event.index,event.position): request_action()

func look(relative: Vector2, sensitivity: float) -> void:
	if is_instance_valid(gravity) and (gravity.cinematic() or gravity.active==5): return
	yaw -= relative.x*sensitivity
	pitch=clampf(pitch-relative.y*sensitivity,-1.22,1.15)

func update_camera_debug() -> void:
	var p := camera.global_position
	var heading := fposmod(-rad_to_deg(yaw),360.0)
	camera_debug.text = "CAM  X %.1f  Y %.1f  Z %.1f\nLOOK  %.0f° / %.0f°  |  %d FPS" % [p.x,p.y,p.z,heading,rad_to_deg(pitch),Engine.get_frames_per_second()]

func _process(delta: float) -> void:
	if gravity_loading or (chapter_one_released and not is_instance_valid(gravity)): return
	if portal_entry_kind!=0:
		if portal_entry_done:
			exit_fade=minf(1.0,exit_fade+delta*1.15)
			portal_fade.color.a=smoothstep(0.0,1.0,exit_fade)
			if exit_fade>=1.0:
				if portal_entry_kind==1 and not gravity_loading:
					gravity_loading=true
					enter_gravity_chapter.call_deferred()
				elif portal_entry_kind==2 and not room_loading:
					room_loading=true
					enter_final_bedroom.call_deferred()
		return
	if is_instance_valid(gravity):
		gravity.web_prepare_day(delta)
		fold_magic.update_spell(delta,minf(gravity.age,FOLD_DURATION),not gravity.is_busy() or gravity.age>FOLD_DURATION)
		exit_fade=maxf(0.0,exit_fade-delta*0.9)
		portal_fade.color.a=smoothstep(0.0,1.0,exit_fade)
		return
	if is_instance_valid(fold_magic):
		if gate_cast:
			fold_magic.update_spell(delta,minf(time_gate.age,FOLD_DURATION),time_gate.opened)
			if time_gate.opening:
				time_gate.hand_points.assign([time_gate.to_local(fold_magic.palm(0)),time_gate.to_local(fold_magic.palm(1))])
		else:
			fold_magic.update_spell(delta, fold_progress, bridge_ready)
	if finished and is_instance_valid(portal_fade):
		exit_fade = minf(1.0,exit_fade+delta*0.8)
		portal_fade.color.a = smoothstep(0.0,1.0,exit_fade)
		if exit_fade>=1.0 and not gravity_loading:
			gravity_loading=true
			enter_gravity_chapter.call_deferred()

# Preserve the approved chapter and its music player. Only its visible
# environment is suspended while the next chapter is active.
func enter_gravity_chapter(light_preview: bool=false) -> void:
	if not finished or is_instance_valid(gravity):
		gravity_loading=false
		return
	gravity_loading=true
	hero.hide()
	clear_touch_state()
	if web_loading_profile:
		exit_fade=1.0
		portal_fade.color.a=1.0
		set_web_loading_caption("Opening Chapter II…")
		release_first_chapter()
		# Let queue_free and the renderer release Chapter I before creating II.
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
	else:
		for child in get_children():
			if child is WorldEnvironment:
				original_world=child
				original_environment=child.environment
				child.environment=null
			elif child is Node3D and child!=player and child!=fold_magic and child!=chronos_camera and child.visible:
				chapter_hidden.append(child)
				chapter_process_modes.append(child.process_mode)
				child.hide()
				child.process_mode=Node.PROCESS_MODE_DISABLED
		time_gate.preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	gravity=GRAVITY_CHAPTER.new()
	gravity.web_loading_profile=web_loading_profile
	gravity.diagnostic_dark_only=bool(get_tree().get_meta("diagnostic_dark_only",false))
	gravity.position=Vector3(0,0,-380.0)
	gravity.diagnostic_stage.connect(set_web_loading_caption)
	# Build while hidden so the renderer does not draw partial worlds.
	if web_loading_profile: gravity.hide()
	add_child(gravity)
	if not gravity.load_complete: await gravity.loading_completed
	if light_preview and not gravity.prepare_light_preview():
		push_warning("Light preview could not reach the solved sanctuary.")
	gate_cast=false
	fold_label.hide()
	fold_label.reveal=0.0
	fold_label.set_available(false)
	fold_magic.reset_spell()
	chapter_spell_bounds=fold_magic.particles.custom_aabb
	fold_magic.particles.custom_aabb=AABB(Vector3(-12,-3,-505),Vector3(24,39,132))
	scene_audio.reset_audio()
	scene_audio.set_dark_world(not gravity.flipped)
	player.global_position=gravity.checkpoint()
	player.velocity=Vector3.ZERO
	hero.show()
	portal_entry_kind=0
	portal_entry_done=false
	yaw=0.0
	pitch=-0.13
	player.rotation.y=yaw
	hero_facing=PI
	hero.rotation.y=PI
	hero_state=""
	play_hero(IDLE_CLIP,1.0)
	clear_touch_state()
	gate_camera_blend=0.0
	camera_pivot.position=Vector3(0,0.43,0)
	camera_pivot.rotation=Vector3(pitch,0,0)
	camera.position.z=CAMERA_DISTANCE
	camera.fov=72.0
	title_label.text="D R E A M F O L D E R   /   I I"
	chapter_one_button.show()
	hint.text=gravity.hint_text(player.global_position)
	if web_loading_profile:
		set_web_loading_caption("II • 9A/9 First render: dark world")
		await get_tree().process_frame
		await get_tree().process_frame
		gravity.upper.hide()
		gravity.show()
		await get_tree().create_timer(0.65).timeout
		set_web_loading_caption("II • 9B/9 First render: upper world")
		await get_tree().process_frame
		await get_tree().process_frame
		gravity.upper.show()
		await get_tree().create_timer(0.65).timeout
	set_web_loading_caption("")
	gravity_loading=false

func restart_web_chapter(return_to_first: bool) -> void:
	gravity_loading=true
	hero.hide()
	clear_touch_state()
	exit_fade=1.0
	portal_fade.color.a=1.0
	set_web_loading_caption("Opening Chapter I…" if return_to_first else "Opening Chapter II…")
	leave_gravity_chapter()
	await get_tree().process_frame
	await get_tree().process_frame
	if return_to_first:
		build_first_chapter()
		gravity_loading=false
		reset_level()
		hero.show()
		set_web_loading_caption("")
	else:
		finished=true
		enter_gravity_chapter(start_in_gravity and start_in_light_preview)

func leave_gravity_chapter() -> void:
	camera.make_current()
	fold_label.hide()
	fold_label.reveal=0.0
	fold_label.set_available(false)
	for child in gravity.get_children():
		if child is WorldEnvironment: child.environment=null
	gravity.hide()
	gravity.queue_free()
	gravity=null
	scene_audio.reset_audio()
	scene_audio.set_dark_world(false)
	for i in range(chapter_hidden.size()):
		var child:=chapter_hidden[i]
		if is_instance_valid(child):
			child.show()
			child.process_mode=chapter_process_modes[i]
	chapter_hidden.clear()
	chapter_process_modes.clear()
	if is_instance_valid(original_world): original_world.environment=original_environment
	fold_magic.particles.custom_aabb=chapter_spell_bounds
	title_label.text="D R E A M F O L D E R   /   I"
	chapter_one_button.hide()
	fold_label.gravity_mode=false

# A separate, fixed world-space camera keeps the vessels framed even when
# the spell is cast from either side of the last stair.
func update_chronos_camera(aspect: float) -> void:
	if gravity.active!=5:
		if chronos_camera.current: camera.make_current()
		return
	var t:=gravity.age
	var glass:=gravity.hourglass
	var target:=glass.to_global(Vector3(0,glass.rotor.position.y,0))
	var fov:=62.0
	var half_tan:=tan(deg_to_rad(fov*0.5))*0.82
	var distance:=maxf(10.8, 4.6/(half_tan*maxf(aspect,0.25))+1.5)
	var shot_pos:=target+Vector3(0,1.0,distance)
	var glass_pose:=Transform3D(Basis.IDENTITY,shot_pos).looking_at(target)
	# Wide centerline shot includes both oracles in portrait and landscape.
	var guardian_target:=gravity.to_global(Vector3(0,gravity.FINALE_HEIGHT+6.7,gravity.FINALE_CENTER_Z))
	var rt:=t-glass.DURATION
	var arrival:=1.0-smoothstep(4.75,8.3,rt)
	var wide_fov:=lerpf(80.0,91.0,arrival)
	var wide_tan:=tan(deg_to_rad(wide_fov*0.5))*0.90
	var guardian_distance:=maxf(19.5,lerpf(9.3,16.0,arrival)/(wide_tan*maxf(aspect,0.25))+2.0)
	guardian_target.y-=arrival*3.4
	var guardian_pose:=Transform3D(Basis.IDENTITY,guardian_target+Vector3(0,6.0,guardian_distance)).looking_at(guardian_target)
	var transfer:=smoothstep(glass.DURATION-0.15,glass.DURATION+1.3,t)
	var pose:=glass_pose.interpolate_with(guardian_pose,transfer)
	var shot_fov:=lerpf(fov,wide_fov,transfer)
	# Pull back and tilt up for the real floating sun and both outgoing rays,
	# then return to the oracles/clock as the second pair of rays is fired.
	var solar_target:=gravity.to_global(Vector3(0,24.7,gravity.FINALE_CENTER_Z+9.0))
	var solar_dist:=maxf(50.0,guardian_distance+5.0)
	var solar_pose:=Transform3D(Basis.IDENTITY,solar_target+Vector3(0,1.2,solar_dist)).looking_at(solar_target)
	var solar_mix:=smoothstep(9.6,10.9,rt)*(1.0-smoothstep(12.45,13.5,rt))
	pose=pose.interpolate_with(solar_pose,solar_mix)
	shot_fov=lerpf(shot_fov,72.0,solar_mix)
	var book_target:=gravity.to_global(gravity.BOOK_LANDING+Vector3.UP*3.15)
	var book_dist:=maxf(11.5,3.6/(half_tan*maxf(aspect,0.25))+1.5)
	var book_pose:=Transform3D(Basis.IDENTITY,book_target+Vector3(0,2.5,book_dist)).looking_at(book_target)
	var book_mix:=smoothstep(14.6,16.25,rt)
	pose=pose.interpolate_with(book_pose,book_mix)
	shot_fov=lerpf(shot_fov,fov,book_mix)
	var intro:=smoothstep(0.0,1.05,t)
	pose=chronos_intro_pose.interpolate_with(pose,intro)
	var outro:=smoothstep(gravity.RITUAL_END-1.15,gravity.RITUAL_END,t)
	pose=pose.interpolate_with(camera.global_transform,outro)
	chronos_camera.global_transform=pose
	chronos_camera.fov=lerpf(lerpf(chronos_intro_fov,shot_fov,intro),camera.fov,outro)
	if not chronos_camera.current: chronos_camera.make_current()

func update_gravity_camera(delta: float) -> void:
	var blend:=gravity.cinematic_blend()
	var view_size:=get_viewport().get_visible_rect().size
	var aspect:=view_size.x/maxf(1.0,view_size.y)
	var reveal_engine:=gravity.awakening()
	var wide_distance:=lerpf(9.0,7.0,smoothstep(0.5,1.7,aspect)) if reveal_engine else lerpf(24.0,17.5,smoothstep(0.5,1.7,aspect))
	camera_pivot.position=Vector3(0,lerpf(0.43,1.45 if reveal_engine else 2.65,blend),0)
	camera_pivot.rotation=Vector3(lerpf(pitch,0.17 if reveal_engine else 0.025,blend),lerp_angle(0.0,-yaw,blend),0)
	camera.fov=lerpf(72.0,66.0 if reveal_engine else 83.0,blend)
	var desired:=lerpf(CAMERA_DISTANCE,wide_distance,blend)
	if blend<0.001:
		var start:=camera_pivot.global_position
		var end:=camera_pivot.to_global(Vector3(0,0,desired))
		var ray:=PhysicsRayQueryParameters3D.create(start,end,1,[player.get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty(): desired=maxf(0.25,start.distance_to(hit.position)-0.18)
	if blend>0.0 or desired<camera.position.z: camera.position.z=desired
	else: camera.position.z=lerpf(camera.position.z,desired,minf(delta*10.0,1.0))
	update_chronos_camera(aspect)

# Automatically finish the final few steps only when the player walks into
# the open aperture from the front; approaching diagonally keeps their lane.
func try_portal_entry(surface: MeshInstance3D,kind: int,half_width: float,center_height: float,direction: Vector3) -> bool:
	if portal_entry_kind!=0 or not is_instance_valid(surface) or not surface.is_visible_in_tree(): return false
	var p:=surface.to_local(player.global_position)
	if absf(p.x)>half_width or p.z>0.65 or p.z< -0.25: return false
	if absf(p.y+center_height-0.86)>0.50 or direction.z>=-0.12: return false
	portal_entry_kind=kind
	portal_entry_plane_z=surface.global_position.z
	portal_entry_done=false
	exit_fade=0.0
	clear_touch_state()
	fold_label.hide()
	fold_label.set_available(false)
	hint.text=""
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	return true

func step_portal_entry(delta: float) -> void:
	if portal_entry_done: return
	# Both decks continue beyond the portal plane. Keep feet on the existing
	# floor and move the entire avatar past it before hiding the visual root.
	var p:=player.global_position
	p.z=move_toward(p.z,portal_entry_plane_z-PORTAL_CLEARANCE,delta*PORTAL_WALK_SPEED)
	player.global_position=p
	player.velocity=Vector3.ZERO
	yaw=lerp_angle(yaw,0.0,minf(1.0,delta*7.0))
	player.rotation.y=yaw
	hero_facing=PI
	hero.rotation.y=PI-yaw
	play_hero(WALK_CLIP,PORTAL_WALK_SPEED/WALK_NATIVE_SPEED)
	scene_audio.update_steps(true,hero_animation.current_animation_position)
	if portal_entry_kind==1: update_follow_camera(delta)
	else: update_gravity_camera(delta)
	if p.z<=portal_entry_plane_z-PORTAL_CLEARANCE+0.001:
		hero.hide()
		fold_magic.reset_spell()
		scene_audio.update_steps(false,0.0)
		portal_entry_done=true
		if portal_entry_kind==1: finished=true

func enter_final_bedroom() -> void:
	if portal_entry_kind!=2 or not portal_entry_done: return
	var tree:=get_tree()
	tree.set_meta("dreamfolder_room_arrival",true)
	var err:=tree.change_scene_to_file("res://scenes/dream_bedroom_test.tscn")
	if err!=OK:
		tree.remove_meta("dreamfolder_room_arrival")
		push_error("Bedroom portal scene change failed: %s" % err)
		room_loading=false
		portal_entry_kind=0
		portal_entry_done=false
		exit_fade=0.0
		portal_fade.color.a=0.0
		hero.show()
		player.global_position.z=portal_entry_plane_z+1.2

func gravity_step(delta: float) -> void:
	var was_cinematic:=gravity.cinematic()
	var was_awakening:=gravity.awakening()
	var was_chronos:=gravity.active==5
	gravity.advance(delta)
	if was_chronos and gravity.active!=5: clear_touch_state()
	scene_audio.set_dark_world(not gravity.flipped)
	scene_audio.update_gravity_ambience(delta,gravity.night_amount,gravity.wake_serial,gravity.engine_awake)
	if not was_awakening and gravity.awakening(): scene_audio.play_gate()
	player.rotation.y=yaw
	if was_cinematic:
		player.global_position=gravity.player_cinematic_position()
		player.velocity=Vector3.ZERO
		if gravity.age>hero_animation.get_animation(CAST_CLIP).length:
			play_hero(IDLE_CLIP,1.0)
		hero.rotation.y=hero_facing-yaw
		scene_audio.update_steps(false,0.0)
	else:
		var axis:=move_vector
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): axis.y-=1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): axis.y+=1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): axis.x-=1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): axis.x+=1
		var direction:=player.transform.basis*Vector3(axis.x,0,axis.y).limit_length(1.0)
		if gravity.is_busy(): direction=Vector3.ZERO
		player.velocity.x=move_toward(player.velocity.x,direction.x*WALK_SPEED,16.0*delta)
		player.velocity.z=move_toward(player.velocity.z,direction.z*WALK_SPEED,16.0*delta)
		if not player.is_on_floor(): player.velocity.y-=18.0*delta
		else: player.velocity.y=-0.1
		player.move_and_slide()
		if gravity.is_busy():
			if gravity.age>hero_animation.get_animation(CAST_CLIP).length: play_hero(IDLE_CLIP,1.0)
			hero.rotation.y=hero_facing-yaw
		else: update_hero(direction,delta)
		if gravity.flipped and not gravity.is_busy() and is_instance_valid(gravity.chronos_finale) and gravity.chronos_finale.portal_ready:
			if try_portal_entry(gravity.chronos_finale.portal,2,2.12,2.70,direction): return
		var real_velocity:=player.get_real_velocity()
		var walking:=hero_state==WALK_CLIP and player.is_on_floor() and Vector2(real_velocity.x,real_velocity.z).length()>0.12 and not gravity.is_busy()
		scene_audio.update_steps(walking,hero_animation.current_animation_position)
	if player.position.y< -18.0:
		player.global_position=gravity.checkpoint()
		player.velocity=Vector3.ZERO
		clear_touch_state()
	gravity.update_light_seal(player.global_position,delta)
	update_gravity_camera(delta)
	update_fold_seal(gravity.can_act(player.global_position))
	hint.text=gravity.hint_text(player.global_position)
	debug_timer+=delta
	if debug_timer>=0.2:
		debug_timer=0.0
		update_camera_debug()

func _physics_process(delta: float) -> void:
	if gravity_loading or (chapter_one_released and not is_instance_valid(gravity)): return
	if portal_entry_kind!=0:
		step_portal_entry(delta)
		return
	if is_instance_valid(gravity):
		gravity_step(delta)
		return
	elapsed += delta
	if is_instance_valid(cloud_bank):
		cloud_bank.position.x = sin(elapsed * 0.018) * 3.5
		cloud_bank.position.z = sin(elapsed * 0.011) * 2.4
	update_floating_bridge(delta)
	time_gate.advance(delta,player.position.x)
	player.rotation.y=yaw
	var axis := move_vector
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): axis.y-=1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): axis.y+=1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): axis.x-=1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): axis.x+=1
	axis=axis.limit_length(1.0)
	var direction := player.transform.basis * Vector3(axis.x,0,axis.y)
	if finished or (opened and not bridge_ready) or time_gate.opening: direction=Vector3.ZERO
	player.velocity.x=move_toward(player.velocity.x,direction.x*WALK_SPEED,16.0*delta)
	player.velocity.z=move_toward(player.velocity.z,direction.z*WALK_SPEED,16.0*delta)
	if not player.is_on_floor(): player.velocity.y-=18.0*delta
	else: player.velocity.y=-0.1
	player.move_and_slide()
	# No animation/physics adjustments: only the existing floor material reacts.
	if rune_step.tick(Vector2(player.position.x,player.position.z),player.is_on_floor(),bridge_ready,delta):
		for mat in magic_deck_materials:
			mat.set_shader_parameter("foot_pulse",rune_step.pulse)
	update_hero(direction,delta)
	var real_velocity := player.get_real_velocity()
	var walking := hero_state == WALK_CLIP and player.is_on_floor() and Vector2(real_velocity.x, real_velocity.z).length() > 0.12 and not finished and not (opened and not bridge_ready) and not time_gate.opening
	if walking:
		scene_audio.update_steps(true, hero_animation.current_animation_position)
	else:
		scene_audio.update_steps(false, 0.0)
	update_follow_camera(delta)
	debug_timer += delta
	if debug_timer >= 0.2:
		debug_timer = 0.0
		update_camera_debug()
	if player.position.y < -18.0: reset_player()
	if time_gate.opened and not finished:
		if try_portal_entry(time_gate.window,1,2.62,time_gate.CENTER.y,direction): return
	var fold_available := can_fold() and not opened and not finished
	update_fold_seal(fold_available or can_open_gate())
	if finished: hint.text="CHAPTER I COMPLETE"
	elif time_gate.opening: hint.text="Space is folding..." if time_gate.age<time_gate.SETTLED_AT else "Time is unfolding..."
	elif time_gate.opened and player.position.z <= RUNE_STEP.CENTERS[3]+2.1: hint.text="Enter the Gates of Time"
	elif can_open_gate(): hint.text="Awaken the Gates of Time"
	elif fold_available: hint.text="Fold the bridge to continue"
	elif opened and not bridge_ready: hint.text="Space is unfolding..."
	elif elapsed<7.0: hint.text="CHAPTER I  ·  BRIDGE OF MEMORIES"
	else: hint.text=""
