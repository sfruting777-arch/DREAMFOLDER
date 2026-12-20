shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tint;
void vertex(){
	tint=COLOR;
	vec4 center=VIEW_MATRIX*MODEL_MATRIX[3];
	MODELVIEW_MATRIX=mat4(vec4(length(MODEL_MATRIX[0].xyz),0,0,0),vec4(0,length(MODEL_MATRIX[1].xyz),0,0),vec4(0,0,1,0),center);
}
void fragment(){
	float r=length(UV-vec2(0.5))*2.0;
	float dust=1.0-step(0.75,tint.r);
	float falloff=exp(-r*r*5.5)*(1.0-smoothstep(0.72,1.0,r));
	ALBEDO=mix(tint.rgb*1.5,vec3(1.0,0.94,0.64),exp(-r*r*19.0)*(1.0-dust));
	ALPHA=tint.a*falloff;
}
