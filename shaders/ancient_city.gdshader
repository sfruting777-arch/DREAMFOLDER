shader_type spatial;
render_mode cull_back;

varying vec3 local_normal;
varying vec3 metric;
varying vec3 local_pos;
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
float line_sdf(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
float glyph(vec2 p, float kind) {
	vec2 q = abs(p);
	if (kind < 0.5) {
		// The same hourglass as on the guardian and bridge.
		return min(line_sdf(q,vec2(0.0,0.34),vec2(0.34,0.34)),
			line_sdf(q,vec2(0.0,0.0),vec2(0.32,0.34)));
	}
	if (kind < 1.5) {
		float d = abs(q.x+q.y-0.34)*0.7071;
		return min(d,abs(q.x+q.y-0.19)*0.7071);
	}
	// Fold symbol: diamond with extended vertical axis.
	return min(abs(q.x+q.y-0.25)*0.7071,line_sdf(q,vec2(0.0,0.25),vec2(0.0,0.43)));
}
void vertex() {
	vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	metric = VERTEX * dimensions;
	local_pos = VERTEX;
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
	float weather = 0.60 + 0.34*major + 0.20*stain + 0.11*grit;
	// Dark mineral streaks and irregular surface discoloration.
	float streak = noise2(uv*vec2(1.3,0.12)+11.7);
	weather *= mix(0.77,1.04,smoothstep(0.18,0.70,streak));
	vec3 col = stone_tint.rgb * weather;
	float relief = 0.0;
	float occlusion = 1.0;
	vec3 signal = vec3(0.0);
	if (finish < 0.25) {
		vec2 rows = uv / vec2(2.95,1.71);
		rows += vec2(noise2(uv*0.42+7.2)-0.5,noise2(uv*0.38+13.3)-0.5)*0.095;
		rows.x += mod(floor(rows.y),2.0)*0.5;
		vec2 cell = floor(rows);
		vec2 edge = min(fract(rows),1.0-fract(rows));
		vec2 aa = max(fwidth(rows),vec2(0.001));
		float detail = 1.0-smoothstep(0.08,0.32,max(aa.x,aa.y));
		float eroded = (stain-0.5)*0.017;
		float mortar = min(smoothstep(0.012-aa.x,0.047+aa.x,edge.x+eroded),
			smoothstep(0.009-aa.y,0.038+aa.y,edge.y+eroded));
		col *= mix(1.0,(0.84+0.27*hash21(cell))*mix(0.60,1.0,mortar),detail);
		occlusion = mix(1.0,mix(0.60,1.0,mortar),detail);
		relief = (0.026*mortar+0.014*grit)*detail;
	} else if (finish < 0.75) {
		relief = 0.014*grit;
		occlusion = 0.87;
		if (finish > 0.44 && finish < 0.49) {
			// Illuminated meridians on the dark celestial stone.
			vec3 q = normalize(local_pos);
			float angle = atan(q.z,q.x);
			float belt = min(abs(q.y-0.46),abs(q.y+0.46));
			float meridian = abs(sin(angle*4.0));
			float band = max(1.0-smoothstep(0.015,0.035,belt), (1.0-smoothstep(0.035,0.075,meridian))*(1.0-smoothstep(0.78,0.95,abs(q.y))));
			float pulse = 0.5+0.5*cos(q.y*8.0-TIME*0.8);
			col = mix(col,vec3(0.52,0.27,0.07),band*0.7);
			signal = vec3(1.0,0.50,0.10)*band*(0.22+0.55*pulse);
		}
		if (finish > 0.53 && ln.z > 0.70) {
			float mark = 0.0;
			float activation = 0.60;
			if (finish < 0.61) {
				float radius = length(local_pos.xy);
				float angle = atan(local_pos.y,local_pos.x);
				float sector = (angle/6.2831853+0.5)*20.0;
				vec2 p = vec2((fract(sector)-0.5)*1.5,(radius-0.45)*12.0);
				float d = glyph(p,mod(floor(sector),3.0));
				float aa = clamp(fwidth(p.x)+fwidth(p.y),0.008,0.11);
				float rune = 1.0-smoothstep(0.035,0.035+aa,d);
				float border = 1.0-smoothstep(0.003,0.006+fwidth(radius),min(abs(radius-0.416),abs(radius-0.484)));
				mark = max(rune,border*0.65);
				activation = 0.30+0.70*pow(0.5+0.5*cos(angle*3.0-TIME*0.52),3.0);
			} else {
				// Engraved hourglass medallions and nested diamonds on pylons.
				vec2 p = local_pos.xy;
				float d = glyph(p,finish > 0.685 ? 1.0 : 0.0);
				float border = abs(abs(p.x)+abs(p.y)-0.45)*0.7071;
				float aa = clamp(fwidth(p.x)+fwidth(p.y),0.005,0.08);
				mark = 1.0-smoothstep(0.019,0.019+aa,min(d,border));
				activation = 0.55+0.45*sin(TIME*0.75+metric.y*0.27);
			}
			col = mix(col,vec3(0.65,0.38,0.12),mark*0.85);
			signal = vec3(1.0,0.59,0.19)*mark*(0.18+0.52*activation);
			relief -= mark*0.011;
		}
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
	EMISSION = col * 0.035 + signal;
}
