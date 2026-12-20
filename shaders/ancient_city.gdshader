shader_type spatial;
render_mode unshaded, cull_back;

varying vec3 world_normal;
varying vec3 local_normal;
varying vec3 metric;
varying vec4 stone_tint;
varying float finish;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void vertex() {
	vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	metric = VERTEX * dimensions;
	local_normal = NORMAL;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	stone_tint = COLOR;
	finish = INSTANCE_CUSTOM.r;
}
void fragment() {
	vec3 n = normalize(world_normal);
	// Warm sunset on one face, reflected cloud light on every other face.
	float sun = max(dot(n, normalize(vec3(0.36, 0.22, -0.90))), 0.0);
	float fill = 0.67 + 0.20 * max(n.y, 0.0) + 0.28 * sun;
	vec3 col = stone_tint.rgb * fill;
	if (finish < 0.25) {
		vec3 ln = abs(normalize(local_normal));
		vec2 uv = ln.y > 0.65 ? metric.xz : vec2(ln.x > ln.z ? metric.z : metric.x, metric.y);
		vec2 rows = uv / vec2(2.65, 1.48);
		rows.x += mod(floor(rows.y), 2.0) * 0.5;
		vec2 cell = floor(rows);
		vec2 edge = min(fract(rows), 1.0 - fract(rows));
		vec2 aa = max(fwidth(rows), vec2(0.001));
		float mortar = min(smoothstep(0.012-aa.x, 0.04+aa.x, edge.x),
			smoothstep(0.009-aa.y, 0.026+aa.y, edge.y));
		float detail = 1.0 - smoothstep(0.08, 0.32, max(aa.x, aa.y));
		float block = mix(1.0, 0.91 + 0.14 * hash21(cell), detail);
		col *= block * mix(1.0, mix(0.75, 1.0, mortar), detail);
		col += vec3(0.025, 0.012, 0.0) * sun;
	} else if (finish > 0.75) {
		// Old gold, visible even on the backlit skyline; no lights or glow passes.
		col = stone_tint.rgb * (0.85 + 0.24 * sun) + vec3(0.12, 0.052, 0.008);
	}
	ALBEDO = col;
}
