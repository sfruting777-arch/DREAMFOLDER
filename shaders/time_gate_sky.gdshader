shader_type sky;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void sky(){
	vec3 d=EYEDIR;
	float h=d.y;
	vec3 col=mix(vec3(0.40,0.31,0.40),vec3(0.045,0.075,0.18),smoothstep(-0.08,0.58,h));
	vec2 uv=SKY_COORDS;
	vec2 cell=floor(uv*vec2(380.0,190.0));
	vec2 st=fract(uv*vec2(380.0,190.0))-0.5;
	float star=step(0.991,hash(cell))*(1.0-smoothstep(0.035,0.15,length(st)))*smoothstep(0.02,0.48,h);
	float cloud=noise2(uv*vec2(17,32))+noise2(uv*vec2(43,73))*0.35;
	float bank=smoothstep(0.56,0.94,cloud)*(1.0-smoothstep(0.01,0.33,abs(h)));
	col=mix(col,vec3(0.65,0.52,0.55),bank*0.62);
	COLOR=col+vec3(0.75,0.85,1.0)*star;
}
