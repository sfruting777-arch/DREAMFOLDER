shader_type spatial;
uniform vec4 tint : source_color=vec4(0.45,0.36,0.32,1.0);
varying vec3 metric;
varying vec3 local_n;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	metric=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_n=NORMAL;
}
void fragment(){
	vec3 n=abs(local_n);
	vec2 uv=n.y>0.5?metric.xz:(n.x>0.5?metric.zy:metric.xy);
	vec2 row=uv/vec2(1.8,1.15);
	row.x+=mod(floor(row.y),2.0)*0.5;
	vec2 e=min(fract(row),1.0-fract(row));
	float aa=clamp(max(fwidth(row.x),fwidth(row.y)),0.003,0.12);
	float seam=smoothstep(0.008,0.035+aa,min(e.x,e.y));
	float weather=0.71+noise2(uv*0.65)*0.27+noise2(uv*3.6)*0.12;
	ALBEDO=tint.rgb*weather*mix(0.60,1.0,seam)*(0.90+0.18*hash(floor(row)));
	ROUGHNESS=0.88;
}
