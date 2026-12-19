shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

varying vec3 sky_position;
const vec3 SUN = vec3(0.36, 0.12, -0.925);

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
    ALBEDO = col;
}
