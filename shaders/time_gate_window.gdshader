shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_opaque;
uniform sampler2D vista : source_color, filter_linear;
uniform float reveal = 0.0;
void fragment(){
	vec2 uv=UV;
	vec2 border=min(uv,1.0-uv);
	float edge=min(border.x,border.y);
	float ripple=sin(uv.y*36.0-TIME*1.5)*sin(uv.x*22.0+TIME*1.1);
	float edge_ripple=sin((uv.x+uv.y)*48.0-TIME*1.3)*0.004+sin((uv.y-uv.x)*77.0+TIME*1.8)*0.003;
	float e=edge+edge_ripple;
	float warp=exp(-edge*12.0);
	vec2 bend=uv+vec2(ripple,-ripple)*(0.004+warp*0.017);
	vec3 view=texture(vista,clamp(bend,vec2(0.001),vec2(0.999))).rgb;
	// Dark blue-violet distance, with warm gold drifting along the irregular boundary.
	view=pow(max(view,vec3(0.001)),vec3(1.20))*vec3(0.73,0.76,0.91);
	float current=0.63+0.37*sin(TIME*2.1+(uv.x+uv.y)*21.0);
	float rim=1.0-smoothstep(0.001,0.010,e);
	float aura=exp(-max(e,0.0)*56.0);
	float veil=0.018+0.012*sin(uv.y*30.0+uv.x*11.0-TIME*2.0);
	vec3 color=mix(view,vec3(0.20,0.30,0.54),veil);
	color+=vec3(1.0,0.47,0.10)*(rim*0.66+aura*0.18)*current;
	ALBEDO=mix(vec3(0.035,0.023,0.020),color,reveal);
	ALPHA=clamp(smoothstep(-0.008,0.014,e)*0.96+0.04,0.0,1.0);
}
