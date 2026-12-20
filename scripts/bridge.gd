extends Node3D

const STONE = preload("res://shaders/stone.gdshader")
const BRIDGE_MOSAIC = preload("res://shaders/bridge_mosaic.gdshader")
const SKY = preload("res://shaders/dream_sky.gdshader")
const CLOUDS = preload("res://shaders/clouds.gdshader")
const CLOUD_SPRITES = preload("res://scripts/cloud_sprites.gd")
const CUMULUS = preload("res://shaders/cumulus.gdshader")
const GUARDIAN_01 = preload("res://assets/statues/guardian_01.glb")
const GUARDIAN_02 = preload("res://assets/statues/guardian_02.glb")
const GUARDIAN_03 = preload("res://assets/statues/guardian_03.glb")
const GUARDIAN_04 = preload("res://assets/statues/guardian_04.glb")
const NOMAD = preload("res://assets/hero/nomad.gltf")
const FOLD_SEAL = preload("res://scripts/fold_seal.gd")

var stone: ShaderMaterial
var dark_stone: ShaderMaterial
var player: CharacterBody3D
var camera: Camera3D
var camera_pivot: Node3D
var hero: Node3D
var hero_animation: AnimationPlayer
var hero_facing := PI
var hero_state := ""
const HERO_HEIGHT := 1.70
const STRIDE_SCALE := 0.75
const WALK_SPEED := 2.15 * STRIDE_SCALE
const CAMERA_DISTANCE := 3.6
const IDLE_CLIP := "Long_Breathe_and_Look_Around"
const WALK_CLIP := "Walking"
const CAST_CLIP := "mage_soell_cast_2"
# Detached panel, rotating around its own center (not a hinge).
var hinge: AnimatableBody3D
var panel_collider: CollisionShape3D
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
	rng.seed = 7105
	stone = material(Color("#a38b6d"))
	dark_stone = material(Color("#66584c"))
	build_environment()
	build_bridge()
	build_statues()
	build_player()
	build_hud()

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
	sun.directional_shadow_max_distance = 95.0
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
	# Distant fragmented architecture, emerging from the cloud layer.
	for i in range(29):
		var x := rng.randf_range(-115,120)
		var z := rng.randf_range(-270,-100)
		var height := rng.randf_range(10,48)
		var w := rng.randf_range(3,9)
		box(self, Vector3(x,-14+height*0.5,z),Vector3(w,height,w*0.65),dark_stone)
		if i % 3 == 0:
			box(self,Vector3(x,-14+height,z),Vector3(w*0.7,3,w*0.65),stone)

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
	# Finish portal is a landmark, not a separate chapter yet.
	box(self,Vector3(-2.4,3.2,-81),Vector3(1.25,6.4,2),dark_stone,true)
	box(self,Vector3(2.4,3.2,-81),Vector3(1.25,6.4,2),dark_stone,true)
	box(self,Vector3(0,6.0,-81),Vector3(6.1,1.4,2),stone,true)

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
	var models: Array[PackedScene] = [GUARDIAN_01, GUARDIAN_02, GUARDIAN_03, GUARDIAN_04]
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
	reset_player()

# Edit local copies of imported clips; preserve the source rig and other moves.
func tune_hero_animations(skeleton: Skeleton3D) -> void:
	var source_library := hero_animation.get_animation_library("")
	var local_library := AnimationLibrary.new()
	for clip_name in source_library.get_animation_list():
		var clip := source_library.get_animation(clip_name)
		if clip_name == IDLE_CLIP or clip_name == WALK_CLIP or clip_name == CAST_CLIP:
			clip = clip.duplicate() as Animation
		local_library.add_animation(clip_name, clip)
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
	var walk := hero_animation.get_animation(WALK_CLIP)
	for track in range(walk.get_track_count()):
		var joint := String(walk.track_get_path(track).get_concatenated_subnames()).trim_prefix("mixamorig_")
		var kind := walk.track_get_type(track)
		if kind == Animation.TYPE_POSITION_3D and joint == "Hips":
			# Reduce side-to-side sway and vertical bounce without shortening the stride.
			var count := walk.track_get_key_count(track)
			var center := Vector3.ZERO
			for key in range(count):
				var position: Vector3 = walk.track_get_key_value(track, key)
				center += position
			center /= float(count)
			for key in range(count):
				var position: Vector3 = walk.track_get_key_value(track, key)
				position.x = lerpf(center.x, position.x, 0.7)
				position.y = lerpf(center.y, position.y, 0.85)
				walk.track_set_key_value(track, key, position)
		if kind != Animation.TYPE_ROTATION_3D:
			continue
		var amount := 1.0
		if joint in ["LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]:
			amount = 0.42
		elif joint in ["Spine", "Spine1", "Spine2", "Neck", "Head"]:
			amount = 0.55
		elif joint == "Hips":
			amount = 0.85
		if amount == 1.0:
			continue
		var center := rotation_center(walk, track)
		for key in range(walk.track_get_key_count(track)):
			var pose: Quaternion = walk.track_get_key_value(track, key)
			walk.track_set_key_value(track, key, center.slerp(pose.normalized(), amount).normalized())


	# Shorten the ankle travel and reduce knee flex; compensate pelvis height
	# to preserve the grounded step. Bake both leg chains without editing the mesh.
	shorten_walk_stride(skeleton, walk)
	plant_walk_soles(skeleton, walk)

func shorten_walk_stride(skeleton: Skeleton3D, walk: Animation) -> void:
	var chains: Array[Dictionary] = []
	for side in ["Left", "Right"]:
		var bones: Array[int] = []
		var tracks: Array[int] = []
		for suffix in ["UpLeg", "Leg", "Foot"]:
			var name: String = "mixamorig_" + side + suffix
			var bone := skeleton.find_bone(name)
			var track := walk.find_track(NodePath("Armature/Skeleton3D:" + name), Animation.TYPE_ROTATION_3D)
			if bone >= 0 and track >= 0:
				bones.append(bone)
				tracks.append(track)
		if bones.size() == 3:
			chains.append({"bones": bones, "tracks": tracks, "poses": []})
	var hips := skeleton.find_bone("mixamorig_Hips")
	var hips_track := walk.find_track(NodePath("Armature/Skeleton3D:mixamorig_Hips"), Animation.TYPE_POSITION_3D)
	if chains.size() != 2 or hips < 0 or hips_track < 0:
		return
	var hip_positions: Array[Vector3] = []
	var intervals := maxi(1, int(round(walk.length * 60.0)))
	hero_animation.play(WALK_CLIP)
	for frame in range(intervals + 1):
		var t := walk.length * float(frame) / float(intervals)
		hero_animation.seek(t, true)
		skeleton.force_update_all_bone_transforms()
		var original_support := INF
		var adjusted_support := INF
		for chain in chains:
			var ids: Array[int] = chain.bones
			var thigh := skeleton.get_bone_global_pose(ids[0])
			var shin := skeleton.get_bone_global_pose(ids[1])
			var foot := skeleton.get_bone_global_pose(ids[2])
			var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(ids[0]))
			var target := foot.origin
			target.z = lerpf(thigh.origin.z, target.z, STRIDE_SCALE)
			var upper := thigh.origin.distance_to(shin.origin)
			var lower := shin.origin.distance_to(foot.origin)
			# The old IK retained ankle height after shortening the stride, forcing
			# extra flexion. Set a straighter knee angle FIRST and solve ankle Y.
			var original_flex := (shin.origin-thigh.origin).angle_to(foot.origin-shin.origin)
			var flex := original_flex * 0.72
			var distance := sqrt(upper*upper + lower*lower + 2.0*upper*lower*cos(flex))
			distance = clampf(distance, absf(upper-lower)+0.0001, upper+lower-0.0001)
			var horizontal := Vector2(target.x-thigh.origin.x,target.z-thigh.origin.z)
			target.y = thigh.origin.y-sqrt(maxf(0.0001,distance*distance-horizontal.length_squared()))
			var axis := (target-thigh.origin).normalized()
			var toe := skeleton.find_bone(String(skeleton.get_bone_name(ids[2])).replace("Foot","ToeBase"))
			var toe_y := skeleton.get_bone_global_pose(toe).origin.y if toe >= 0 else foot.origin.y
			original_support = minf(original_support,toe_y)
			adjusted_support = minf(adjusted_support,toe_y+target.y-foot.origin.y)
			var along := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
			# Keep an anatomical forward-facing knee pole. Projecting the old
			# knee directly onto a changed ankle axis can flip when nearly straight.
			var forward := Vector3.BACK
			var bend := (forward-axis*forward.dot(axis)).normalized()
			var old_axis := (foot.origin-thigh.origin).normalized()
			var old_bend := shin.origin-thigh.origin
			var plane := old_axis.cross(old_bend)
			if plane.length_squared() > 0.000001:
				var transferred := plane.normalized().cross(axis).normalized()
				if transferred.dot(bend) > 0.35:
					bend = bend.lerp(transferred,0.30).normalized()
			var knee := thigh.origin + axis * along + bend * sqrt(maxf(0.0, upper * upper - along * along))
			var thigh_q := (Quaternion((shin.origin - thigh.origin).normalized(), (knee - thigh.origin).normalized()) * thigh.basis.get_rotation_quaternion()).normalized()
			var shin_q := (Quaternion((foot.origin - shin.origin).normalized(), (target - knee).normalized()) * shin.basis.get_rotation_quaternion()).normalized()
			var foot_q := foot.basis.get_rotation_quaternion().normalized()
			chain.poses.append([
				(parent.basis.get_rotation_quaternion().inverse() * thigh_q).normalized(),
				(thigh_q.inverse() * shin_q).normalized(),
				(shin_q.inverse() * foot_q).normalized()
			])
		# Raise or lower the pelvis by the amount necessary to keep the lower
		# foot at its original contact height; the swing foot now lifts less.
		var hip_position := skeleton.get_bone_pose_position(hips)
		var correction := Vector3.UP*(original_support-adjusted_support)
		var hip_parent := skeleton.get_bone_parent(hips)
		if hip_parent >= 0:
			correction = skeleton.get_bone_global_pose(hip_parent).basis.inverse()*correction
		hip_positions.append(hip_position+correction)
	hero_animation.stop()
	while walk.track_get_key_count(hips_track) > 0:
		walk.track_remove_key(hips_track,walk.track_get_key_count(hips_track)-1)
	for frame in range(intervals+1):
		var smooth_position := Vector3.ZERO
		var total := 0.0
		for offset in range(-5,6):
			var weight := gait_filter_weight(offset)
			smooth_position += hip_positions[posmod(frame+offset,intervals)]*weight
			total += weight
		walk.track_insert_key(hips_track,walk.length*float(frame)/float(intervals),smooth_position/total)
	for chain in chains:
		for i in range(3):
			var track: int = chain.tracks[i]
			while walk.track_get_key_count(track) > 0:
				walk.track_remove_key(track, walk.track_get_key_count(track) - 1)
			for frame in range(intervals + 1):
				# Circular filtering also smooths across the loop boundary.
				var smooth: Quaternion = chain.poses[posmod(frame-5,intervals)][i]
				var total := gait_filter_weight(-5)
				for offset in range(-4,6):
					var weight := gait_filter_weight(offset)
					var sample: Quaternion = chain.poses[posmod(frame+offset,intervals)][i]
					smooth = smooth.slerp(sample,weight/(total+weight)).normalized()
					total += weight
				walk.track_insert_key(track, walk.length * float(frame) / float(intervals), smooth)

# Use the actual imported boot geometry rather than the toe bone as a floor
# proxy. Restore a flat support phase but retain the heel strike and toe roll.
func plant_walk_soles(skeleton: Skeleton3D, walk: Animation) -> void:
	var count := maxi(1,int(round(walk.length*60.0)))
	var foot_tracks: Array[Dictionary] = []
	for side in ["Left","Right"]:
		for part in ["Foot","ToeBase"]:
			var joint: String = "mixamorig_"+side+part
			var bone := skeleton.find_bone(joint)
			var track := walk.find_track(NodePath("Armature/Skeleton3D:"+joint),Animation.TYPE_ROTATION_3D)
			if bone >= 0 and track >= 0:
				foot_tracks.append({"bone":bone,"track":track,"toe":part=="ToeBase","offset":0.0 if side=="Left" else 0.5,"keys":[]})
	if foot_tracks.size() != 4:
		return
	hero_animation.play(WALK_CLIP)
	for frame in range(count+1):
		var t := float(frame)/count
		hero_animation.seek(walk.length*t,true)
		skeleton.force_update_all_bone_transforms()
		for entry in foot_tracks:
			var bone: int = entry.bone
			var phase := fposmod(t+float(entry.offset),1.0)
			var flat := smoothstep(0.21,0.32,phase)*(1.0-smoothstep(0.53,0.72,phase))
			var current := skeleton.get_bone_pose_rotation(bone).normalized()
			var desired: Quaternion
			if entry.toe:
				desired = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion().normalized()
			else:
				var global_pose := skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion().normalized()
				var global_rest := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion().normalized()
				var forward := (global_pose*global_rest.inverse())*Vector3.BACK
				var heading := atan2(forward.x,forward.z)
				var flat_global := Quaternion(Vector3.UP,heading)*global_rest
				var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion().normalized()
				desired = (parent.inverse()*flat_global).normalized()
			entry.keys.append(current.slerp(desired,flat*0.95).normalized())
	hero_animation.stop()
	for entry in foot_tracks:
		var track: int = entry.track
		while walk.track_get_key_count(track)>0:
			walk.track_remove_key(track,walk.track_get_key_count(track)-1)
		for frame in range(count+1):
			walk.track_insert_key(track,walk.length*float(frame)/count,entry.keys[frame])
	# Sample boot sole vertices, including their skin weights, in the final pose.
	var mesh_instance := hero.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var skin := mesh_instance.skin
	var arrays := mesh_instance.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var influences := int(joints.size()/vertices.size())
	var soles: Array[int] = []
	for i in range(vertices.size()):
		if vertices[i].y < 0.055:
			soles.append(i)
	if skin == null or soles.is_empty():
		return
	var bind_bones: Array[int] = []
	for i in range(skin.get_bind_count()):
		var bone := skin.get_bind_bone(i)
		if bone<0:
			bone = skeleton.find_bone(skin.get_bind_name(i))
		if bone<0:
			return
		bind_bones.append(bone)
	var hips := skeleton.find_bone("mixamorig_Hips")
	var hip_track := walk.find_track(NodePath("Armature/Skeleton3D:mixamorig_Hips"),Animation.TYPE_POSITION_3D)
	var locations: Array[Vector3] = []
	var offsets: Array[float] = []
	var legs: Array[Dictionary] = []
	for side in ["Left","Right"]:
		var bones: Array[int] = []
		var tracks: Array[int] = []
		for part in ["UpLeg","Leg","Foot"]:
			var joint: String = "mixamorig_"+side+part
			bones.append(skeleton.find_bone(joint))
			tracks.append(walk.find_track(NodePath("Armature/Skeleton3D:"+joint),Animation.TYPE_ROTATION_3D))
		legs.append({"bones":bones,"tracks":tracks,"keys":[]})
	hero_animation.play(WALK_CLIP)
	for frame in range(count+1):
		var t := walk.length*float(frame)/count
		hero_animation.seek(t,true)
		skeleton.force_update_all_bone_transforms()
		var transforms: Array[Transform3D] = []
		for i in range(bind_bones.size()):
			transforms.append(skeleton.get_bone_global_pose(bind_bones[i])*skin.get_bind_pose(i))
		var lowest := INF
		var sole_heights := [INF,INF]
		for i in soles:
			var point := Vector3.ZERO
			for j in range(influences):
				var k := i*influences+j
				if weights[k]>0.0001:
					point += (transforms[joints[k]]*vertices[i])*weights[k]
			lowest = minf(lowest,point.y)
			var side := 0 if vertices[i].x>0.0 else 1
			sole_heights[side] = minf(sole_heights[side],point.y)
		for side in range(2):
			var leg := legs[side]
			var ids: Array[int] = leg.bones
			var phase := fposmod(float(frame)/count+0.5*side,1.0)
			var support := smoothstep(0.22,0.30,phase)*(1.0-smoothstep(0.55,0.69,phase))
			var lower_by := minf(0.04,sole_heights[side]-lowest)*support
			leg.keys.append(lower_support_foot(skeleton,ids,lower_by))
		locations.append(skeleton.get_bone_pose_position(hips))
		offsets.append(0.001-lowest)
	hero_animation.stop()
	for leg in legs:
		for i in range(3):
			var track: int = leg.tracks[i]
			while walk.track_get_key_count(track)>0:
				walk.track_remove_key(track,walk.track_get_key_count(track)-1)
			for frame in range(count+1):
				var sample: Quaternion = leg.keys[posmod(frame,count)][i]
				var before: Quaternion = leg.keys[posmod(frame-1,count)][i]
				var after: Quaternion = leg.keys[posmod(frame+1,count)][i]
				sample = sample.slerp(before.slerp(after,0.5),0.35).normalized()
				walk.track_insert_key(track,walk.length*float(frame)/count,sample)
	while walk.track_get_key_count(hip_track)>0:
		walk.track_remove_key(hip_track,walk.track_get_key_count(hip_track)-1)
	for frame in range(count+1):
		var index := posmod(frame,count)
		# Smooth small contact-height corrections over adjacent frames.
		var dy := (offsets[posmod(index-1,count)]+2.0*offsets[index]+offsets[posmod(index+1,count)])*0.25
		walk.track_insert_key(hip_track,walk.length*float(frame)/count,locations[index]+Vector3.UP*dy)

func lower_support_foot(skeleton: Skeleton3D, ids: Array[int], amount: float) -> Array[Quaternion]:
	var thigh := skeleton.get_bone_global_pose(ids[0])
	var shin := skeleton.get_bone_global_pose(ids[1])
	var foot := skeleton.get_bone_global_pose(ids[2])
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(ids[0]))
	if amount<0.0001:
		return [skeleton.get_bone_pose_rotation(ids[0]),skeleton.get_bone_pose_rotation(ids[1]),skeleton.get_bone_pose_rotation(ids[2])]
	var target := foot.origin+Vector3.DOWN*amount
	var upper := thigh.origin.distance_to(shin.origin)
	var lower := shin.origin.distance_to(foot.origin)
	var original_axis := (foot.origin-thigh.origin).normalized()
	var max_reach := sqrt(upper*upper+lower*lower+2.0*upper*lower*cos(deg_to_rad(12.0)))
	if thigh.origin.distance_to(foot.origin)>=max_reach:
		return [skeleton.get_bone_pose_rotation(ids[0]),skeleton.get_bone_pose_rotation(ids[1]),skeleton.get_bone_pose_rotation(ids[2])]
	var horizontal := Vector2(target.x-thigh.origin.x,target.z-thigh.origin.z)
	target.y = maxf(target.y,thigh.origin.y-sqrt(maxf(0.0,max_reach*max_reach-horizontal.length_squared())))
	var axis := (target-thigh.origin).normalized()
	var distance := thigh.origin.distance_to(target)
	var along := (upper*upper-lower*lower+distance*distance)/(2.0*distance)
	var bend := shin.origin-thigh.origin
	bend = (bend-original_axis*bend.dot(original_axis)).normalized()
	bend = (Quaternion(original_axis,axis)*bend).normalized()
	var knee := thigh.origin+axis*along+bend*sqrt(maxf(0.0,upper*upper-along*along))
	var tq := (Quaternion((shin.origin-thigh.origin).normalized(),(knee-thigh.origin).normalized())*thigh.basis.get_rotation_quaternion()).normalized()
	var sq := (Quaternion((foot.origin-shin.origin).normalized(),(target-knee).normalized())*shin.basis.get_rotation_quaternion()).normalized()
	return [(parent.basis.get_rotation_quaternion().inverse()*tq).normalized(),(tq.inverse()*sq).normalized(),(sq.inverse()*foot.basis.get_rotation_quaternion()).normalized()]

func gait_filter_weight(offset: int) -> float:
	return exp(-0.5*pow(float(offset)/2.2,2.0))


func rotation_center(clip: Animation, track: int) -> Quaternion:
	var center: Quaternion = clip.track_get_key_value(track, 0)
	center = center.normalized()
	for key in range(1, clip.track_get_key_count(track)):
		var pose: Quaternion = clip.track_get_key_value(track, key)
		center = center.slerp(pose.normalized(), 1.0 / float(key + 1)).normalized()
	return center

func reset_player() -> void:
	player.position = Vector3(1.2,1.05,0.6)
	player.velocity = Vector3.ZERO
	yaw = -0.16
	pitch = -0.22
	player.rotation.y = yaw
	hero_facing = yaw + PI
	hero.rotation.y = PI
	camera_pivot.rotation.x = pitch
	camera.position.z = CAMERA_DISTANCE
	hero_state = ""
	play_hero(IDLE_CLIP, 1.0)
	move_id = -1
	look_id = -1
	fold_id = -1
	move_vector = Vector2.ZERO

func reset_level() -> void:
	opened = false
	finished = false
	fold_progress = 0.0
	bridge_ready = false
	panel_collider.set_deferred("disabled", true)
	fold_angle = PI * 0.5
	hinge.position.y = PANEL_HIDDEN_Y
	hinge.rotation.x = fold_angle
	reset_player()

func can_fold() -> bool:
	return player.position.z < -24.0 and player.position.z > -43.0

func request_fold() -> void:
	if not finished and can_fold() and not opened:
		opened = true
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		hero_facing = atan2(-player.position.x,-36.0-player.position.z)
		play_hero(CAST_CLIP, 1.0)

func play_hero(clip: String, rate: float) -> void:
	if hero_state != clip:
		hero_state = clip
		hero_animation.speed_scale = 1.0
		hero_animation.play(clip, 0.14)
	hero_animation.speed_scale = rate

func update_hero(direction: Vector3, delta: float) -> void:
	var speed := Vector2(player.velocity.x,player.velocity.z).length()
	if opened and not bridge_ready:
		# Keep the feet planted during the spell; camera is still free to orbit.
		pass
	elif direction.length_squared() > 0.01 and speed > 0.1:
		hero_facing = lerp_angle(hero_facing,atan2(direction.x,direction.z),minf(1.0,delta*11.0))
		play_hero(WALK_CLIP,clampf(speed/(1.8 * STRIDE_SCALE),0.75,1.35))
	elif speed > 0.12:
		play_hero(WALK_CLIP,clampf(speed/(1.8 * STRIDE_SCALE),0.65,1.35))
	else:
		play_hero(IDLE_CLIP,1.0)
	hero.rotation.y = hero_facing-yaw

func update_follow_camera(delta: float) -> void:
	camera_pivot.rotation.x = pitch
	var start := camera_pivot.global_position
	var end := camera_pivot.to_global(Vector3(0,0,CAMERA_DISTANCE))
	var ray := PhysicsRayQueryParameters3D.create(start,end,1,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var desired := CAMERA_DISTANCE
	if not hit.is_empty():
		desired = maxf(0.25,start.distance_to(hit.position)-0.18)
	if desired < camera.position.z:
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
	reset.pressed.connect(reset_level)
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
	fold_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fold_label.offset_left=-242
	fold_label.offset_right=-22
	fold_label.offset_top=-303
	fold_label.offset_bottom=-83
	fold_label.hide()
	var controls := make_label("LEFT: WALK     RIGHT: LOOK",16)
	root.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left=28
	controls.offset_top=-45
	controls.offset_right=350
	controls.offset_bottom=-12

func clear_touch_state() -> void:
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

func fold_hit(pos: Vector2) -> bool:
	return is_instance_valid(fold_label) and can_fold() and not opened and not finished and fold_label.get_global_rect().has_point(pos)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(player): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F: request_fold()
		if event.keycode == KEY_R: reset_level()
		if event.keycode == KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var vs := get_viewport().get_visible_rect().size
		if fold_hit(event.position):
			request_fold()
		elif not (event.position.x>vs.x-140 and event.position.y<80):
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
			if event.position.x>vs.x-140 and event.position.y<80:
				reset_level()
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
				if not event.canceled: request_fold()
				fold_id=-1
	if event is InputEventScreenDrag:
		if event.index==move_id:
			move_vector=((event.position-move_origin)/75.0).limit_length(1.0)
		elif event.index==look_id:
			look(event.relative,0.0035)
		elif event.index==fold_id:
			if absf(event.position.y-fold_origin.y)>30:
				request_fold()
		elif event.position.x>=get_viewport().get_visible_rect().size.x*0.5:
			# Some host overlays swallow the initial press after resuming.
			# Recover the look gesture from an otherwise unclaimed drag.
			look_id=event.index
			look(event.relative,0.0035)

func look(relative: Vector2, sensitivity: float) -> void:
	yaw -= relative.x*sensitivity
	pitch=clampf(pitch-relative.y*sensitivity,-1.22,1.15)

func update_camera_debug() -> void:
	var p := camera.global_position
	var heading := fposmod(-rad_to_deg(yaw),360.0)
	camera_debug.text = "CAM  X %.1f  Y %.1f  Z %.1f\nLOOK  %.0f° / %.0f°  |  %d FPS" % [p.x,p.y,p.z,heading,rad_to_deg(pitch),Engine.get_frames_per_second()]

func _physics_process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(cloud_bank):
		cloud_bank.position.x = sin(elapsed * 0.018) * 3.5
		cloud_bank.position.z = sin(elapsed * 0.011) * 2.4
	update_floating_bridge(delta)
	player.rotation.y=yaw
	var axis := move_vector
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): axis.y-=1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): axis.y+=1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): axis.x-=1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): axis.x+=1
	axis=axis.limit_length(1.0)
	var direction := player.transform.basis * Vector3(axis.x,0,axis.y)
	if finished or (opened and not bridge_ready): direction=Vector3.ZERO
	player.velocity.x=move_toward(player.velocity.x,direction.x*WALK_SPEED,16.0*delta)
	player.velocity.z=move_toward(player.velocity.z,direction.z*WALK_SPEED,16.0*delta)
	if not player.is_on_floor(): player.velocity.y-=18.0*delta
	else: player.velocity.y=-0.1
	player.move_and_slide()
	update_hero(direction,delta)
	update_follow_camera(delta)
	debug_timer += delta
	if debug_timer >= 0.2:
		debug_timer = 0.0
		update_camera_debug()
	if player.position.y < -18.0: reset_player()
	if player.position.z < -81.5 and absf(player.position.x)<3.0 and player.position.y>0.0:
		finished=true
	var fold_available := can_fold() and not opened and not finished
	fold_label.set_available(fold_available)
	if finished: hint.text="CHAPTER I COMPLETE"
	elif fold_available: hint.text="Fold the bridge to continue"
	elif opened and not bridge_ready: hint.text="Space is unfolding..."
	elif elapsed<7.0: hint.text="CHAPTER I  ·  BRIDGE OF DREAMS"
	else: hint.text=""
