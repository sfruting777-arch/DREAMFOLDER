shader_type sky;

uniform vec3 sun_dir = vec3(0.36, 0.12, -0.925);
void sky() {
    vec3 d = normalize(EYEDIR);
    float h = max(d.y, 0.0);
    vec3 col = mix(vec3(0.74, 0.45, 0.25), vec3(0.065, 0.12, 0.20), pow(h, 0.45));
    col = mix(col, vec3(0.27, 0.22, 0.22), smoothstep(0.0, 0.4, -d.y));
    float s = max(dot(d, normalize(sun_dir)), 0.0);
    col += vec3(0.8, 0.38, 0.12) * pow(s, 18.0);
    col += vec3(1.0, 0.65, 0.27) * pow(s, 130.0);
    col = mix(col, vec3(1.0, 0.96, 0.72), smoothstep(0.9965, 0.9982, s));
    COLOR = col;
}
