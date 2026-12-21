shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;

varying vec4 dust_tint;

void vertex() {
	dust_tint = COLOR;
	float phase = INSTANCE_CUSTOM.r * TAU;
	float pace = mix(0.28, 0.67, INSTANCE_CUSTOM.g);
	// Translate the whole shard, not each vertex independently. Work in
	// world space so drift remains a world-sized movement regardless of shard scale.
	vec3 offset = vec3(0.19 * sin(TIME * pace + phase),
		0.36 * sin(TIME * pace * 0.8 + phase),
		0.16 * cos(TIME * pace + phase));
	VERTEX += offset;
}

void fragment() {
	ALBEDO = dust_tint.rgb;
}
