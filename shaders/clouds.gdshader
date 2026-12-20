shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Soft distant undercast. The visible cumulus banks above it use individually
// depth-sorted, pre-shaded cloud impostors rather than per-pixel ray marching.
uniform sampler3D volume_noise : filter_linear, repeat_enable;
varying vec3 world_pos;
const vec3 SUN = vec3(0.36, 0.12, -0.925);


// The same distant celestial field is used by the dome and the deep gap
// beneath the cloud cards, so stars keep their position as the player moves.
float star_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 deep_space(vec3 d) {
    vec2 uv = d.xz / max(abs(d.x)+abs(d.y)+abs(d.z), 0.001);
    vec2 g = uv * 105.0;
    vec2 cell = floor(g);
    vec2 offset = vec2(star_hash(cell+vec2(3.1,7.4)),star_hash(cell+vec2(19.4,2.7)));
    vec2 local = fract(g) - mix(vec2(0.18),vec2(0.82),offset);
    float seed = star_hash(cell+vec2(42.3,9.7));
    float radius = mix(0.043,0.105,star_hash(cell+vec2(8.9,31.2)));
    float aa = clamp(max(fwidth(g.x),fwidth(g.y))*0.65,0.018,0.15);
    float spot = (1.0-smoothstep(radius*0.5,radius+aa,length(local)))*step(0.78,seed);
    float bright = mix(0.36,0.95,star_hash(cell+vec2(21.3,4.0)));
    vec3 star_color = mix(vec3(0.67,0.80,1.0),vec3(1.0,0.87,0.72),offset.x);
    vec3 base = mix(vec3(0.018,0.031,0.075),vec3(0.005,0.009,0.025),smoothstep(0.15,0.92,-d.y));
    return base + star_color*spot*bright;
}

void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 d = normalize(world_pos - CAMERA_POSITION_WORLD);
    float dist = length(world_pos.xz - CAMERA_POSITION_WORLD.xz);
    vec3 p = (world_pos + vec3(TIME * 0.5, 0.0, TIME * 0.18))/135.0;
    float a = texture(volume_noise, p).r;
    float b = texture(volume_noise, p*2.9+vec3(0.17,0.21,0.39)).r;
    float density = smoothstep(0.28,0.76,a*0.78+b*0.22);
    float toward = pow(max(dot(d,normalize(SUN)),0.0),8.0);
    vec3 shadow = vec3(0.20,0.23,0.31);
    vec3 light = mix(vec3(0.51,0.53,0.56),vec3(0.68,0.49,0.33),toward);
    vec3 c = mix(shadow,light,density);
    float sun_dot = clamp(dot(d,normalize(SUN)),0.0,1.0);
    vec3 horizon = vec3(0.72,0.40,0.22) + vec3(0.37,0.19,0.055)*pow(sun_dot,22.0);
    horizon += vec3(0.53,0.36,0.13)*pow(sun_dot,180.0);
    vec3 atmosphere = mix(c,horizon,smoothstep(105.0,510.0,dist));
    vec3 cosmos = deep_space(d) + vec3(0.009,0.015,0.035)*density;
    ALBEDO = mix(atmosphere,cosmos,smoothstep(0.035,0.27,-d.y));
}
