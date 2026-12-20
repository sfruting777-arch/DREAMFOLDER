shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/guardian_gaze.gdshaderinc"

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic;

void vertex() {
	gaze_local_position = VERTEX;
}

void fragment() {
	ALBEDO = gaze_color(texture(stone_albedo, UV).rgb);
	vec4 orm = texture(stone_orm, UV);
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	NORMAL_MAP = texture(stone_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
