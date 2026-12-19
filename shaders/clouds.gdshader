shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 world_pos;

float hash(vec2 p) {
    return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float n(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
    mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p) {
    return n(p)*0.53+n(p*2.04)*0.26+n(p*4.1)*0.13+n(p*8.2)*0.06;
}
void vertex() {
    vec2 q=VERTEX.xz*0.045+vec2(TIME*0.017,TIME*0.006);
    VERTEX.y += smoothstep(0.27,0.76,fbm(q))*9.0;
    world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    vec2 p=world_pos.xz*0.045+vec2(TIME*0.017,TIME*0.006);
    float den=fbm(p+fbm(p*0.53)*2.1);
    float hi=fbm(p+vec2(0.09,-0.12)+fbm(p*0.53)*2.1);
    float light=clamp(0.48+(den-hi)*8.0,0.0,1.0);
    float billow=smoothstep(0.29,0.72,den);
    vec3 c=mix(vec3(0.19,0.21,0.28),vec3(0.79,0.66,0.48),billow);
    c=mix(c,vec3(1.0,0.82,0.57),light*billow*0.8);
    float dist=length(world_pos.xz-CAMERA_POSITION_WORLD.xz);
    ALBEDO=mix(c,vec3(0.74,0.49,0.32),smoothstep(130.0,550.0,dist));
}
