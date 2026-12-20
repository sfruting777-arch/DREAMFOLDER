shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

varying vec3 sky_position;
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

void vertex() {
    sky_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 d = normalize(sky_position - CAMERA_POSITION_WORLD);
    float elevation = max(d.y, 0.0);
    vec3 horizon = vec3(0.72, 0.40, 0.22);
    vec3 upper = vec3(0.045, 0.088, 0.16);
    vec3 col = mix(horizon, upper, smoothstep(-0.035, 0.42, d.y));
    col = mix(col, vec3(0.33, 0.26, 0.29), smoothstep(0.0, 0.28, -d.y));

    float s = clamp(dot(d, normalize(SUN)), 0.0, 1.0);
    float glow = pow(s, 22.0);
    float corona = pow(s, 180.0);
    col += vec3(0.37, 0.19, 0.055) * glow;
    col += vec3(0.53, 0.36, 0.13) * corona;
    // Sharp, oversized solar disc with a thin soft atmospheric edge.
    float disc = smoothstep(0.9966, 0.9971, s);
    vec3 sun_color = mix(vec3(1.0, 0.82, 0.43), vec3(1.0, 0.98, 0.83), smoothstep(0.9971, 1.0, s));
    col = mix(col, sun_color, disc);
    vec3 cosmos = deep_space(d);
    col = mix(col,cosmos,smoothstep(0.035,0.27,-d.y));
    ALBEDO = col;
}
