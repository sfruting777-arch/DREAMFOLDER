extends MeshInstance3D
# Lightweight, removable cloth tails; the original Meshy character stays intact.
const ROWS := 22
const COLS := 8
const LENGTHS := [0.98, 0.78]
const WIDTHS := [0.22, 0.16]
const SIDES := [-1.0, 1.0]
var rig: Skeleton3D
var spine := -1
var tails: Array[Dictionary] = []
var prior_origin := Vector3.ZERO
var phase := 0.0
var cloth_mesh := ArrayMesh.new()
var cloth_material: ShaderMaterial
var indices := PackedInt32Array()
var texcoords := PackedVector2Array()

func setup(skeleton: Skeleton3D) -> void:
	rig = skeleton
	spine = rig.find_bone("mixamorig_Spine2")
	if spine < 0:
		return
	process_priority = 5
	name = "WindwovenScarf"
	# One double-sided draw call for both ribbons.
	mesh = cloth_mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	cloth_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 linen : source_color = vec4(0.79, 0.69, 0.61, 1.0);
uniform vec4 thread_gold : source_color = vec4(0.74, 0.52, 0.23, 1.0);
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float edge = min(u, 1.0-u);
	float seam = (1.0-smoothstep(0.014,0.023,abs(edge-0.048)));
	float fine = (1.0-smoothstep(0.006,0.012,abs(edge-0.082)));
	float endband = smoothstep(0.87,0.88,v)*(1.0-smoothstep(0.96,0.97,v));
	float diamond = abs(fract(u*5.0)-0.5)+abs(fract(v*25.0)-0.5);
	float motif = endband*(1.0-smoothstep(0.040,0.085,abs(diamond-0.30)));
	float hem = (1.0-smoothstep(0.006,0.012,abs(v-0.978)));
	float gold = clamp(max(max(seam,fine*0.67),max(motif,hem)),0.0,1.0);
	float warp = sin(u*360.0+sin(v*37.0)*0.3);
	float weft = sin(v*1100.0);
	float detail_fade = 1.0-smoothstep(0.004,0.02,max(fwidth(u),fwidth(v)));
	float weave = 1.0 + 0.045*warp*weft*detail_fade;
	float dye = 0.97+0.025*sin(v*52.0+u*13.0)+0.018*sin(u*57.0-v*21.0);
	vec3 fabric = linen.rgb * weave * dye;
	ALBEDO = mix(fabric,thread_gold.rgb*(0.95+0.06*weft*detail_fade),gold);
	ROUGHNESS = mix(0.88,0.53,gold);
	METALLIC = gold*0.40;
	SPECULAR = mix(0.24,0.40,gold);
}
"""
	cloth_material.shader = shader
	material_override = cloth_material
	for tail in range(2):
		var base := texcoords.size()
		for r in range(ROWS + 1):
			for c in range(COLS + 1):
				texcoords.append(Vector2(float(c)/COLS,float(r)/ROWS))
		for r in range(ROWS):
			for c in range(COLS):
				var a := base + r*(COLS+1)+c
				var b := a+COLS+1
				indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
		tails.append({"points": PackedVector3Array(), "previous": PackedVector3Array()})
	reset_cloth()
	rebuild_mesh()

func anchor(tail: int) -> Vector3:
	# Back of the existing hood, following the animated upper torso.
	return rig.to_global(rig.get_bone_global_pose(spine) * Vector3(SIDES[tail]*0.07,0.095,-0.145))

func root_guide(tail: int) -> Vector3:
	return (global_basis * Vector3(SIDES[tail]*0.24,-0.75,-0.62)).normalized()

func reset_cloth() -> void:
	prior_origin = global_position
	for tail in range(2):
		var p := PackedVector3Array()
		var start := anchor(tail)
		var dir := root_guide(tail)
		for r in range(ROWS+1):
			p.append(start+dir*(LENGTHS[tail]*float(r)/ROWS))
		tails[tail].points = p
		tails[tail].previous = p.duplicate()

func _process(delta: float) -> void:
	if spine < 0 or tails.size() != 2:
		return
	if delta <= 0.0:
		return
	var displacement := global_position-prior_origin
	if displacement.length() > 0.75:
		reset_cloth()
		displacement = Vector3.ZERO
	prior_origin = global_position
	var speed := minf(displacement.length()/delta,2.5)
	phase += delta
	var steps := clampi(int(ceil(delta*60.0)),1,3)
	var h := minf(delta/steps,1.0/60.0)
	for substep in range(steps):
		for tail in range(2):
			simulate_tail(tail,h,speed)
	rebuild_mesh()

func simulate_tail(tail: int, dt: float, speed: float) -> void:
	var p: PackedVector3Array = tails[tail].points
	var old: PackedVector3Array = tails[tail].previous
	var step: float = LENGTHS[tail]/ROWS
	var pin := anchor(tail)
	var guide := root_guide(tail)
	var back := -global_basis.z.normalized()
	var side := global_basis.x.normalized()
	var damping := pow(0.91,dt*60.0)
	for r in range(2,ROWS+1):
		var t := float(r)/ROWS
		var pos := p[r]
		var gust := sin(phase*2.15+t*5.0+tail*1.9)
		var flutter := sin(phase*5.8-t*8.4+tail*2.1)
		var force := Vector3.DOWN*6.5 + back*(2.8+speed*2.4+gust*1.0)
		force += side*(SIDES[tail]*(0.95+t*0.65)+gust*1.5+flutter*0.45*t)
		force += Vector3.UP*(0.65*flutter*t+0.7*speed*t)
		p[r] += (pos-old[r])*damping+force*dt*dt
		old[r]=pos
	for iteration in range(10):
		p[0]=pin
		p[1]=pin+guide*step
		for r in range(1,ROWS):
			var diff := p[r+1]-p[r]
			var distance := diff.length()
			if distance > 0.0001:
				var correction := diff*(1.0-step/distance)
				if r == 1:
					p[r+1] -= correction
				else:
					p[r] += correction*0.5
					p[r+1] -= correction*0.5
		# Approximate the back of the garment, preventing tails crossing the torso.
		for r in range(2,ROWS+1):
			var local := to_local(p[r])
			var limit := -0.185 if local.y > 1.20 else -0.155
			if local.z > limit:
				local.z = limit
				p[r] = to_global(local)
			# A root tether prevents accumulated stretch along long ribbons.
			var tether := p[r]-pin
			var reach := step*float(r)*1.025
			if tether.length_squared() > reach*reach:
				p[r] = pin+tether.normalized()*reach
	p[0]=pin
	p[1]=pin+guide*step
	old[0]=p[0]
	old[1]=p[1]
	tails[tail].points=p
	tails[tail].previous=old

func rebuild_mesh() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for tail in range(2):
		var p: PackedVector3Array = tails[tail].points
		var base := vertices.size()
		for r in range(ROWS+1):
			var t := float(r)/ROWS
			var center := to_local(p[r])
			var tangent := (to_local(p[mini(ROWS,r+1)])-to_local(p[maxi(0,r-1)])).normalized()
			var across := (Vector3.RIGHT-tangent*tangent.dot(Vector3.RIGHT)).normalized()
			if across.length_squared()<0.5:
				across=(Vector3.FORWARD-tangent*tangent.dot(Vector3.FORWARD)).normalized()
			across=across.rotated(tangent,0.18*sin(phase*2.0-t*5.0+tail*2.4)*t+SIDES[tail]*0.10*t)
			var normal := across.cross(tangent).normalized()
			var width: float = WIDTHS[tail]*(0.67+0.33*sin(t*PI*0.85))*(1.0-0.15*pow(t,5.0))
			for c in range(COLS+1):
				var u := float(c)/COLS
				# Longitudinal cloth folds and a soft, uneven handwoven hem.
				var folds := (0.015*sin(u*TAU*2.0+t*2.4)+0.008*sin(u*TAU*3.0-t*4.2+phase))*sin(t*PI*0.85)
				var edge_ripple := 0.011*sin(u*TAU*2.5+phase*4.0-t*8.0)*pow(t,2.0)
				var point := center+across*((u-0.5)*width)+normal*(folds+edge_ripple)
				point += tangent*(0.012*sin(u*TAU*2.0+tail)*pow(t,8.0))
				vertices.append(point)
				normals.append(Vector3.ZERO)
		for r in range(ROWS+1):
			for c in range(COLS+1):
				var index := base+r*(COLS+1)+c
				var dx := vertices[base+r*(COLS+1)+mini(COLS,c+1)]-vertices[base+r*(COLS+1)+maxi(0,c-1)]
				var dy := vertices[base+mini(ROWS,r+1)*(COLS+1)+c]-vertices[base+maxi(0,r-1)*(COLS+1)+c]
				normals[index]=dx.cross(dy).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=texcoords
	arrays[Mesh.ARRAY_INDEX]=indices
	cloth_mesh.clear_surfaces()
	cloth_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
