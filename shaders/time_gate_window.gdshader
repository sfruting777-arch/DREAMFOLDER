shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D vista : source_color, filter_linear;
uniform float reveal = 0.0;
void fragment(){
	vec2 uv=UV;
	vec2 border=min(uv,1.0-uv);
	float edge=min(border.x,border.y);
	float warp=sin(uv.y*25.0-TIME*0.9)*sin(uv.x*13.0+TIME*0.7);
	vec2 bend=uv+vec2(warp,-warp)*0.006;
	vec3 view=texture(vista,clamp(bend,vec2(0.001),vec2(0.999))).rgb;
	float rim=1.0-smoothstep(0.002,0.022,edge);
	float aura=exp(-edge*32.0);
	float veil=0.045+0.035*sin(uv.y*30.0+uv.x*11.0-TIME*2.0);
	vec3 color=mix(view,vec3(0.45,0.61,0.95),veil);
	color+=vec3(1.0,0.53,0.16)*(rim*1.65+aura*0.26)*(0.85+0.15*sin(TIME*2.8+uv.y*20.0));
	ALBEDO=mix(vec3(0.045,0.025,0.018),color,reveal);
}
