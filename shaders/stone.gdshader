shader_type spatial;
varying vec3 p;
uniform vec4 stone_color : source_color = vec4(0.47,0.38,0.29,1);
float hash(vec3 q){return fract(sin(dot(q,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 q){
    vec3 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){p=VERTEX;}
void fragment(){
    float grain=noise3(p*11.0)*0.13+noise3(p*1.4)*0.28+noise3(p*35.0)*0.07;
    ALBEDO=stone_color.rgb*(0.73+grain);
    ROUGHNESS=0.9;
}
