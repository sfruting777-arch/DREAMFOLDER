shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float origin_z = 0.0;
uniform bool folding_panel = false;
uniform bool rim = false;
uniform float spell_charge = 0.0;
uniform float spell_wave = 0.0;
uniform float spell_wave_radius = 0.0;
// Entry point in deck X/Z, age, and the selected medallion center Z.
uniform vec4 foot_pulse = vec4(0.0,0.0,-1.0,0.0);
uniform vec4 stone_base : source_color = vec4(0.43, 0.385, 0.32, 1.0);
uniform vec4 inlay_color : source_color = vec4(0.69, 0.51, 0.28, 1.0);
varying vec3 p;
varying float top_face;

float hash2(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}
float stone_noise(vec2 q) {
	vec2 b = floor(q), f = fract(q);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash2(b),hash2(b+vec2(1,0)),f.x),
		mix(hash2(b+vec2(0,1)),hash2(b+vec2(1,1)),f.x),f.y);
}
float segment(vec2 q, vec2 a, vec2 b) {
	vec2 d = b-a;
	return length(q-a-d*clamp(dot(q-a,d)/dot(d,d),0.0,1.0));
}
float line_mask(float d, float width, float aa) {
	return 1.0-smoothstep(width-aa,width+aa,d);
}
float diamond(vec2 q, float r) {
	return abs(abs(q.x)+abs(q.y)-r)*0.7071;
}
float guardian_symbol(vec2 q, float id) {
	float d = 10.0;
	if(id < 0.5) {
		// Gravity: two opposed arrowheads and the central diamond.
		d = min(diamond(q,0.22),segment(q,vec2(0,-0.22),vec2(0,-0.76)));
		d = min(d,segment(q,vec2(0,0.22),vec2(0,0.76)));
		d = min(d,segment(q,vec2(-0.17,-0.55),vec2(0,-0.76)));
		d = min(d,segment(q,vec2(0.17,-0.55),vec2(0,-0.76)));
		d = min(d,segment(q,vec2(-0.17,0.55),vec2(0,0.76)));
		d = min(d,segment(q,vec2(0.17,0.55),vec2(0,0.76)));
		d = min(d,segment(q,vec2(-0.68,0),vec2(-0.22,0)));
		d = min(d,segment(q,vec2(0.22,0),vec2(0.68,0)));
	} else if(id < 1.5) {
		// Time: hourglass in the circle.
		d = min(segment(q,vec2(-0.48,-0.65),vec2(0.48,-0.65)),
			segment(q,vec2(-0.48,0.65),vec2(0.48,0.65)));
		d = min(d,segment(q,vec2(-0.39,-0.58),vec2(0.39,0.58)));
		d = min(d,segment(q,vec2(0.39,-0.58),vec2(-0.39,0.58)));
		d = min(d,segment(q,vec2(-0.28,0.40),vec2(0.28,0.40)));
	} else if(id < 2.5) {
		// Space: folded concentric planes.
		d = min(diamond(q,0.70),diamond(q,0.44));
		d = min(d,diamond(q,0.19));
		d = min(d,segment(q,vec2(-0.69,0),vec2(-0.42,0.28)));
		d = min(d,segment(q,vec2(0.69,0),vec2(0.42,-0.28)));
		d = min(d,segment(q,vec2(0,-0.69),vec2(-0.28,-0.42)));
		d = min(d,segment(q,vec2(0,0.69),vec2(0.28,0.42)));
	} else {
		// Infinity: joined smooth loops with a narrow crossing at the center.
		// Cassini-style lemniscate, distance normalized by its gradient.
		vec2 v = q*1.6;
		float r2 = dot(v,v);
		float f = r2*r2 - 1.05*(v.x*v.x-v.y*v.y);
		vec2 g = 4.0*r2*v - vec2(2.1*v.x,-2.1*v.y);
		d = abs(f)/max(length(g),0.18)/1.6;
	}
	return d;
}

void vertex() {
	p = VERTEX;
	top_face = NORMAL.y;
}

void fragment() {
	vec2 uv = vec2(p.x,p.z+origin_z);
	if (abs(top_face)<0.5) {
		uv = vec2(p.z+origin_z,p.y);
	}
	float broad = stone_noise(uv*0.64);
	float medium = stone_noise(uv*3.5);
	float fine = stone_noise(uv*36.0);
	float veining = 1.0-smoothstep(0.015,0.13,abs(sin(uv.x*1.4+uv.y*0.65+medium*3.7+broad*4.0)));
	vec3 base = stone_base.rgb*(0.79+0.24*broad+0.12*medium+0.065*fine);
	base *= 1.0-0.105*veining;
	float gold = 0.0;
	float magic = 0.0;
	float halo = 0.0;
	float fold_glow = 0.0;
	float step_lines = 0.0;
	float step_halo = 0.0;
	float groove = 0.0;
	float aa = clamp(max(fwidth(uv.x),fwidth(uv.y))*0.7,0.003,0.07);

	if (top_face>0.5) {
		if (rim) {
			// Fine bronze inset on the upper stone coping.
			gold = line_mask(abs(p.x),0.026,aa);
			groove = line_mask(abs(abs(p.x)-0.092),0.013,aa);
		} else {
			// Large staggered stone slabs with a narrow dark beveled joint.
			vec2 tile = vec2((uv.x+6.0)/2.08,uv.y/2.6);
			tile.x += mod(floor(tile.y),2.0)*0.5;
			vec2 ed = min(fract(tile),1.0-fract(tile))*vec2(2.08,2.6);
			float joint = min(ed.x,ed.y);
			float slab = hash2(floor(tile));
			base *= 0.94+0.12*slab;
			groove = 1.0-smoothstep(0.012,0.062,joint);
			float ax = abs(uv.x);
			float side = smoothstep(3.05,3.10,ax);
			base = mix(base,base*0.76,side*0.65);
			// Twin lines and paired diamond-chain border, set into the stone.
			float edge = min(abs(ax-3.12),abs(ax-3.78));
			gold = line_mask(edge,0.023,aa);
			float tz = (fract((uv.y+0.36)/0.90)-0.5)*0.90;
			vec2 q = vec2(ax-3.45,tz);
			float motif = min(diamond(q,0.30),diamond(q,0.16));
			gold = max(gold,line_mask(motif,0.018,aa));
			// Align the medallions with the guardians' 78-degree facing axis at deck center.
			float idx = floor((-uv.y+4.9)/20.0);
			vec2 m = vec2(uv.x,uv.y+5.1+20.0*idx)/1.5;
			float med_aa = aa/1.5;
			float radius = length(m);
			if (idx>=0.0 && idx<4.0 && radius<1.55) {
				base = mix(base,base*0.79,1.0-smoothstep(1.31,1.40,radius));
				groove *= smoothstep(1.32,1.45,radius);
				float rings = min(abs(radius-1.29),abs(radius-1.13));
				gold = max(gold,line_mask(rings,0.023,med_aa));
				float tick_angle = atan(m.y,m.x);
				float ticks = abs(sin(tick_angle*12.0))*radius/12.0;
				float tick = line_mask(ticks,0.018,med_aa)*smoothstep(0.96,1.01,radius)*(1.0-smoothstep(1.07,1.11,radius));
				gold = max(gold,tick);
				float glyph = guardian_symbol(m,idx);
				float glyph_line = line_mask(glyph,0.033,med_aa);
				gold = max(gold,glyph_line);
				magic = max(max(line_mask(rings,0.023,med_aa),tick),glyph_line);
				// A soft, fixed surface halo also works on the mobile Compatibility renderer.
				float glow_distance = min(rings,glyph);
				halo = 1.0-smoothstep(0.025,0.14,glow_distance);
				if (abs(foot_pulse.w-(-5.1-20.0*idx))<0.1) {
					step_lines = magic;
					step_halo = halo;
				}
			}
			if (folding_panel) {
				// A dedicated fold insignia moves with the hinged deck.
				vec2 f = vec2(uv.x,uv.y+36.0);
				float fr = length(f);
				float fold_border = min(abs(fr-0.90),abs(fr-0.76));
				float fold_mark = min(diamond(f,0.48),segment(f,vec2(-0.48,0.0),vec2(0.48,0.0)));
				float fold_distance = min(fold_border,fold_mark);
				gold = max(gold,line_mask(fold_distance,0.028,aa));
				fold_glow = line_mask(fold_distance,0.028,aa)*1.45 + (1.0-smoothstep(0.025,0.16,fold_distance))*0.22;
				if (abs(foot_pulse.w+36.0)<0.1) {
					step_lines = line_mask(fold_distance,0.028,aa);
					step_halo = 1.0-smoothstep(0.025,0.16,fold_distance);
				}
			}
		}
	}
	base *= 1.0-0.43*groove;
	vec3 inlay = inlay_color.rgb*(0.81+0.19*medium+0.08*fine);
	ALBEDO = mix(base,inlay,gold*0.94);
	ROUGHNESS = mix(0.84,0.44,gold);
	METALLIC = gold*0.43;
	SPECULAR = mix(0.35,0.48,gold);
	// A rapid wave starts at the point of approach and crosses only this seal.
	float step_flash = 0.0;
	float step_aura = 0.0;
	if (foot_pulse.z>=0.0 && top_face>0.5 && !rim) {
		float age = foot_pulse.z;
		// The smaller fold insignia receives the same full-length sweep.
		float speed = abs(foot_pulse.w+36.0)<0.1 ? 3.8 : 8.2;
		float distance_from_entry = length(uv-foot_pulse.xy);
		float front = age*speed;
		float d = abs(distance_from_entry-front);
		float flash = 1.0-smoothstep(0.10,0.39,d);
		float wake = (1.0-smoothstep(0.10,1.0,front-distance_from_entry))*smoothstep(-0.15,0.06,front-distance_from_entry);
		float fade = (1.0-smoothstep(0.52,1.03,age));
		float afterglow = smoothstep(0.01,0.10,age)*fade*0.22;
		step_flash = (flash*1.50+wake*0.40+afterglow)*step_lines*fade;
		step_aura = (flash*0.29+wake*0.12)*step_halo*fade;
		ALBEDO = mix(ALBEDO,vec3(1.0,0.79,0.38),clamp(step_flash*0.56,0.0,0.86));
	}
	// Subtle breathing light, confined to the four guardian seals.
	float breath = 0.92 + 0.08*sin(TIME*0.82);
	EMISSION = vec3(1.0,0.56,0.18)*(magic*0.30+halo*0.065)*breath;
	EMISSION += vec3(1.0,0.69,0.24)*(step_flash*1.65+step_aura);
	if (top_face>0.5 && !rim) {
		EMISSION += vec3(1.0,0.62,0.23)*spell_charge*(fold_glow + gold*0.60*float(folding_panel));
		if (spell_wave>0.001) {
			float radius = length(vec2(uv.x,uv.y+36.0));
			float d = abs(radius-spell_wave_radius);
			float wave = (1.0-smoothstep(0.08,0.75,d))*0.20 + (1.0-smoothstep(0.025,0.16,d))*0.40;
			EMISSION += vec3(1.0,0.69,0.30)*spell_wave*wave*(0.40+gold*1.2);
		}
	}
}
