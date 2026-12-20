shader_type spatial;
render_mode cull_back;
uniform int style = 0;
uniform vec3 rest_offset = vec3(0.0);
uniform float charge = 0.0;
uniform float charge_front = -1.0;
uniform vec3 gate_offset = vec3(0.0);
varying vec3 p;
varying vec3 n;
varying vec3 gate_p;
float hash(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float seg(vec2 q,vec2 a,vec2 b){vec2 d=b-a;return length(q-a-d*clamp(dot(q-a,d)/dot(d,d),0.0,1.0));}
float diamond(vec2 q,float r){return abs(abs(q.x)+abs(q.y)-r)*0.7071;}
float hourglass(vec2 point){
	vec2 q=abs(point);
	return min(seg(q,vec2(0,0.64),vec2(0.51,0.64)),seg(q,vec2(0,0),vec2(0.48,0.61)));
}
void vertex(){p=VERTEX+rest_offset;n=NORMAL;gate_p=VERTEX+gate_offset;}
void fragment(){
	vec3 nn=abs(normalize(n));
	vec2 uv=nn.z>0.5?p.xy:(nn.y>0.5?p.xz:p.zy);
	if(style==5){uv=p.xz;}
	float broad=noise2(uv*0.57);
	float grain=noise2(uv*9.0);
	float weather=0.56+broad*0.39+noise2(uv*3.7)*0.20+grain*0.14;
	float stain=noise2(uv*vec2(1.2,0.23)+7.5);
	weather*=mix(0.70,1.07,smoothstep(0.16,0.82,stain));
	vec3 stone=vec3(0.38,0.264,0.175)*weather;
	if(style==2||style==3){stone*=0.78;}
	vec2 tile=uv/vec2(1.3,0.8);
	tile.x+=mod(floor(tile.y),2.0)*0.5;
	tile+=vec2(noise2(uv*1.4)-0.5,noise2(uv*1.5+3.0)-0.5)*0.096;
	vec2 edge=min(fract(tile),1.0-fract(tile));
	float seam=min(edge.x,edge.y);
	float aa=clamp(max(fwidth(uv.x),fwidth(uv.y))*0.75,0.003,0.07);
	float block=1.0;
	if(style==0||style==1||style==4){
		block=smoothstep(0.007,0.034+aa,seam);
		stone*=mix(0.50,1.0,block)*(0.83+0.33*hash(floor(tile)));
	}
	float crack=1.0-smoothstep(0.013,0.04+aa,abs(sin(uv.x*1.6+uv.y*2.5+noise2(uv*0.9)*7.0)));
	crack*=smoothstep(0.57,0.79,noise2(uv*0.45+3.12));
	stone*=1.0-0.38*crack;
	float d=10.0;
	float r=length(uv);
	if(style==4&&nn.z>0.7){
		// Precisely continuous seal across the four closed slabs.
		d=min(abs(r-2.28),abs(r-2.08));
		vec2 q=abs(uv);
		d=min(d,seg(q,vec2(0.16,2.32),vec2(0.16,4.46)));
		d=min(d,seg(q,vec2(1.61,1.63),vec2(3.22,3.55)));
		d=min(d,seg(q,vec2(0.39,2.50),vec2(0.39,4.42)));
		d=min(d,min(abs(q.x-3.26),abs(q.y-4.49)));
	}else if(style==5&&nn.y>0.7){
		d=min(abs(r-1.68),abs(r-1.48));
		d=min(d,hourglass(uv/1.65)*1.65);
		for(int i=0;i<4;i++){float a=float(i)*1.5707963;d=min(d,diamond(uv-vec2(cos(a),sin(a))*1.58,0.20));}
	}else if(style==2&&nn.z>0.7){
		vec2 q=vec2(abs(uv.x),mod(uv.y+0.95,1.9)-0.95);
		d=min(diamond(q,0.28),seg(q,vec2(0.18,0.32),vec2(0.18,0.94)));
		d=min(d,abs(q.x-0.40));
	}else if(style==3&&nn.z>0.7){
		vec2 q=vec2(mod(uv.x+0.60,1.20)-0.60,uv.y);
		d=min(diamond(q,0.31),abs(abs(q.y)-0.36));
	}else if(style==0&&nn.z>0.7){d=abs(uv.y)*0.7;}
	float line=1.0-smoothstep(0.018,0.034+aa,d);
	float halo=1.0-smoothstep(0.027,0.14+aa,d);
	float recess=(1.0-smoothstep(0.035,0.065+aa,d))*(1.0-line);
	stone*=1.0-0.30*recess;
	ALBEDO=mix(stone,vec3(0.57,0.34,0.09)*(0.75+0.25*grain),line*0.92);
	METALLIC=line*0.45;
	ROUGHNESS=mix(0.88,0.43,line);
	// Recessed gold, mortar, eroded mineral grain in the surface normal.
	float height=0.019*grain+0.036*block-0.015*crack-0.016*recess;
	vec3 normal=normalize(NORMAL);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 r1=cross(dy,normal),r2=cross(normal,dx);
	float det=dot(dx,r1);
	NORMAL=normalize(max(abs(det),0.000001)*normal-sign(det)*(dFdx(height)*r1+dFdy(height)*r2));
	float distance_from_center=style==5?length(uv)*0.40:length(gate_p.xy);
	float lit=smoothstep(distance_from_center-0.33,distance_from_center+0.18,charge_front);
	float wave=(1.0-smoothstep(0.10,0.66,abs(distance_from_center-charge_front)))*lit;
	float breath=0.82+0.18*sin(TIME*2.2+uv.y*1.5);
	EMISSION=vec3(1.0,0.58,0.14)*(line*(0.10+charge*lit*(0.90+wave*1.25)*breath)+halo*charge*(lit*0.18+wave*0.47));
}
