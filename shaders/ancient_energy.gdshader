shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float phase = UV.x * 3.0 - TIME * 0.48 + UV.y;
	float current = pow(0.5 + 0.5*cos(phase*6.2831853), 5.0);
	float taper = smoothstep(0.0,0.10,UV.x)*(1.0-smoothstep(0.90,1.0,UV.x));
	ALBEDO = mix(vec3(0.92,0.39,0.07),vec3(1.0,0.90,0.50),current);
	ALPHA = taper*(0.16+current*0.72);
}
