extends RefCounted
# Experimental effect; no changes to statue meshes, textures, transforms or rig.
const EYE_ATLAS = preload("res://scripts/guardian_eye_atlas.gd")
const STONE_SHADER = preload("res://shaders/guardian_gaze_stone.gdshader")
const EYES = [
	[Vector3(-0.11421, 0.13316, 0.28397), Vector3(0.11368, 0.13316, 0.28397)],
	[Vector3(-0.11316, 0.13474, 0.33725), Vector3(0.11105, 0.13474, 0.33732)],
	[Vector3(-0.10947, 0.15632, 0.27146), Vector3(0.10789, 0.15632, 0.27116)],
	[Vector3(-0.10632, 0.14737, 0.32421), Vector3(0.10474, 0.14737, 0.32416)],
]
var atlas: Texture2D
var entries: Array[Dictionary] = []

func setup(guardian: Node3D, index: int) -> void:
	if atlas == null:
		atlas = EYE_ATLAS.make_texture()
	if atlas == null:
		return
	var meshes := guardian.find_children("*", "MeshInstance3D", true, false)
	if guardian is MeshInstance3D:
		meshes.push_front(guardian)
	for part in meshes:
		var instance := part as MeshInstance3D
		if instance.mesh == null:
			continue
		for surface in range(instance.mesh.get_surface_count()):
			var original := instance.get_active_material(surface)
			var mat: ShaderMaterial
			if original is ShaderMaterial:
				mat = original
			elif original is BaseMaterial3D:
				mat = ShaderMaterial.new()
				mat.shader = STONE_SHADER
				mat.set_shader_parameter("stone_albedo", original.albedo_texture)
				mat.set_shader_parameter("stone_orm", original.roughness_texture)
				mat.set_shader_parameter("stone_normal", original.normal_texture)
				instance.set_surface_override_material(surface, mat)
			else:
				continue
			mat.set_shader_parameter("gaze_atlas", atlas)
			mat.set_shader_parameter("gaze_eye_left", EYES[index][0])
			mat.set_shader_parameter("gaze_eye_right", EYES[index][1])
			mat.set_shader_parameter("gaze_atlas_index", float(index * 2))
			entries.append({"mesh": instance, "material": mat, "shift": Vector2.ZERO, "original": original, "surface": surface})

func update(target: Vector3, delta: float) -> void:
	for entry in entries:
		var mesh: MeshInstance3D = entry.mesh
		var mat: ShaderMaterial = entry.material
		var index := int(float(mat.get_shader_parameter("gaze_atlas_index")) * 0.5)
		var center: Vector3 = (EYES[index][0] + EYES[index][1]) * 0.5
		var relative := mesh.to_local(target) - center
		var distance := mesh.to_global(center).distance_to(target)
		var desired := Vector2.ZERO
		if distance < 23.0 and relative.z > 0.08:
			var direction := relative.normalized()
			var influence := 1.0 - smoothstep(16.0, 23.0, distance)
			desired = Vector2(clampf(direction.x * 0.014, -0.011, 0.011), clampf(direction.y * 0.004, -0.003, 0.003)) * influence
		var previous: Vector2 = entry.shift
		var shift := previous.lerp(desired, 1.0 - exp(-delta * 3.8))
		if desired == Vector2.ZERO and shift.length_squared() < 0.00000001:
			shift = Vector2.ZERO
		entry.shift = shift
		mat.set_shader_parameter("gaze_enabled", shift != Vector2.ZERO)
		mat.set_shader_parameter("gaze_shift", shift)
