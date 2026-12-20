shader_type spatial;
render_mode cull_back;

varying vec3 local_normal;
varying vec3 metric;
varying vec4 stone_tint;
varying float finish;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	metric = VERTEX * dimensions;
	local_normal = NORMAL;
	stone_tint = COLOR;
	finish = INSTANCE_CUSTOM.r;
}
void fragment() {
	vec3 ln = abs(normalize(local_normal));
	vec2 uv = ln.y > 0.65 ? metric.xz : vec2(ln.x > ln.z ? metric.z : metric.x, metric.y);
	float major = noise2(uv*0.21);
	float stain = noise2(uv*0.67 + 4.71);
	float grit = noise2(uv*4.8);
	float weather = 0.72 + 0.22*major + 0.12*stain + 0.075*grit;
	vec3 col = stone_tint.rgb * weather;
	float relief = 0.0;
	float occlusion = 1.0;
	if (finish < 0.25) {
		vec2 rows = uv / vec2(2.65,1.48);
		rows.x += mod(floor(rows.y),2.0)*0.5;
		vec2 cell = floor(rows);
		vec2 edge = min(fract(rows),1.0-fract(rows));
		vec2 aa = max(fwidth(rows),vec2(0.001));
		float detail = 1.0-smoothstep(0.08,0.32,max(aa.x,aa.y));
		float eroded = (stain-0.5)*0.017;
		float mortar = min(smoothstep(0.012-aa.x,0.047+aa.x,edge.x+eroded),
			smoothstep(0.009-aa.y,0.038+aa.y,edge.y+eroded));
		col *= mix(1.0,(0.84+0.27*hash21(cell))*mix(0.43,1.0,mortar),detail);
		occlusion = mix(1.0,mix(0.60,1.0,mortar),detail);
		relief = (0.055*mortar+0.013*grit)*detail;
	} else if (finish < 0.75) {
		relief = 0.013*grit;
		occlusion = 0.78;
	} else {
		col *= 0.88 + 0.18*major;
		ROUGHNESS = 0.54;
		METALLIC = 0.38;
	}
	if (finish < 0.75) {
		// Physical bevels plus recessed joints and weathered stone relief.
		vec3 n = normalize(NORMAL);
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy,n);
		vec3 r2 = cross(n,dx);
		float det = dot(dx,r1);
		vec3 grad = sign(det)*(dFdx(relief)*r1+dFdy(relief)*r2);
		NORMAL = normalize(max(abs(det),0.000001)*n-grad);
		ROUGHNESS = 0.88;
		METALLIC = 0.0;
	}
	AO = occlusion;
	ALBEDO = col;
	// A tiny amount of reflected cloud light preserves the silhouette in shade.
	EMISSION = col * 0.035;
}
