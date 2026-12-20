// Localized albedo displacement, using a front projection of the original eye
// texture to avoid the UV seams across the carved eyelids.
uniform sampler2D gaze_atlas : source_color, filter_linear, repeat_disable;
uniform bool gaze_enabled = false;
uniform vec3 gaze_eye_left;
uniform vec3 gaze_eye_right;
uniform float gaze_atlas_index = 0.0;
uniform vec2 gaze_shift = vec2(0.0);
varying vec3 gaze_local_position;

vec3 gaze_eye_difference(vec3 p, vec3 eye, float index) {
	vec2 d = p.xy - eye.xy;
	float mask = 1.0 - smoothstep(0.42, 1.0, length(d / vec2(0.032, 0.014)));
	mask *= smoothstep(eye.z - 0.037, eye.z - 0.012, p.z);
	if (mask < 0.001) {
		return vec3(0.0);
	}
	vec2 patch = vec2(d.x, -d.y) * 1900.0;
	vec2 shift = vec2(gaze_shift.x, -gaze_shift.y) * 1900.0 * mask;
	vec2 uv1 = vec2((index * 128.0 + 64.0 + patch.x) / 1024.0, (40.0 + patch.y) / 80.0);
	vec2 uv2 = uv1 - shift / vec2(1024.0, 80.0);
	return (texture(gaze_atlas, uv2).rgb - texture(gaze_atlas, uv1).rgb) * mask;
}

vec3 gaze_color(vec3 original) {
	if (!gaze_enabled || dot(gaze_shift, gaze_shift) < 0.00000001) {
		return original;
	}
	vec3 p = gaze_local_position;
	return clamp(original + gaze_eye_difference(p, gaze_eye_left, gaze_atlas_index) + gaze_eye_difference(p, gaze_eye_right, gaze_atlas_index + 1.0), vec3(0.0), vec3(1.0));
}
