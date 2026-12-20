shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "res://shaders/guardian_gaze.gdshaderinc"

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D sun_visibility_map : filter_linear_mipmap;
varying float direct_visibility;
varying float stone_metallic;

void vertex() {
	gaze_local_position = VERTEX;
}

void fragment() {
	ALBEDO = gaze_color(texture(stone_albedo, UV).rgb);
	vec4 orm = texture(stone_orm, UV);
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	stone_metallic = orm.b;
	NORMAL_MAP = texture(stone_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	direct_visibility = texture(sun_visibility_map, UV).r;
}

void light() {
	// The baked visibility affects direct light only, never ambient light.
	// This prevents sun leaking through eyelids, ears, neck and hair.
	float visibility = LIGHT_IS_DIRECTIONAL ? direct_visibility : 1.0;
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nv = max(dot(NORMAL, VIEW), 0.001);
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float lh = max(dot(LIGHT, h), 0.0);
	float rough = max(ROUGHNESS, 0.045);
	float fd90 = 0.5 + 2.0 * rough * lh * lh;
	float fdv = 1.0 + (fd90 - 1.0) * pow(1.0 - nv, 5.0);
	float fdl = 1.0 + (fd90 - 1.0) * pow(1.0 - nl, 5.0);
	vec3 incident = LIGHT_COLOR * ATTENUATION * visibility;
	DIFFUSE_LIGHT += incident * (nl * fdv * fdl / PI);
	// Low-cost GGX specular using the original roughness and metallic maps.
	float a = rough * rough;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float distribution = a2 / max(PI * d * d, 0.0001);
	float geometry = 0.5 / max(nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2), 0.001);
	vec3 f0 = mix(vec3(0.04), ALBEDO, stone_metallic);
	vec3 fresnel = f0 + (1.0 - f0) * pow(1.0 - lh, 5.0);
	SPECULAR_LIGHT += incident * fresnel * distribution * geometry * nl;
}
