shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Low-cost volume impostor: a single plane, bounded ray integration, two
// filtered noise samples per density evaluation; no transparent geometry.
uniform sampler3D volume_noise : filter_linear, repeat_enable;
varying vec3 world_pos;
const vec3 SUN = vec3(0.36, 0.12, -0.925);
const float TOP = -3.0;
const float BOTTOM = -26.0;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float density(vec3 p) {
    vec3 q = (p + vec3(TIME * 0.65, 0.0, TIME * 0.22)) / 145.0;
    float big = texture(volume_noise, q * vec3(1.0, 1.6, 1.0)).r;
    float detail = texture(volume_noise, q * 3.7 + vec3(0.13, 0.41, 0.27)).r;
    float depth = clamp((TOP - p.y) / (TOP - BOTTOM), 0.0, 1.0);
    float envelope = smoothstep(0.0, 0.18, depth) * (1.0 - smoothstep(0.72, 1.0, depth));
    float shape = big * 0.78 + detail * 0.22;
    return smoothstep(0.34, 0.68, shape) * envelope;
}

void fragment() {
    vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
    float horizontal_dist = length(world_pos.xz - CAMERA_POSITION_WORLD.xz);
    float toward_sun = pow(max(dot(view, normalize(SUN)), 0.0), 9.0);
    vec3 mist = mix(vec3(0.37, 0.38, 0.43), vec3(0.77, 0.49, 0.28), toward_sun);
    float ray_len = min((TOP - BOTTOM) / max(-view.y, 0.025), 125.0);
    float stride = ray_len / 12.0;
    vec3 pos = world_pos + view * stride * 0.5;
    vec3 accum = vec3(0.0);
    float transmission = 1.0;

    for (int i = 0; i < 12; i++) {
        if (horizontal_dist > 500.0 || pos.y < BOTTOM || transmission < 0.025) { break; }
        float den = density(pos);
        if (den > 0.015) {
            float shadow = density(pos + normalize(SUN + vec3(0.0, 0.65, 0.0)) * 7.0);
            float lit = clamp((den - shadow) * 2.8 + 0.48, 0.0, 1.0);
            float top_light = 1.0 - clamp((TOP - pos.y) / (TOP - BOTTOM), 0.0, 1.0);
            lit = clamp(lit * 0.75 + top_light * 0.34, 0.0, 1.0);
            vec3 shade = vec3(0.24, 0.28, 0.36);
            vec3 sunlit = mix(vec3(0.83, 0.82, 0.77), vec3(1.0, 0.77, 0.43), 0.42 + toward_sun * 0.45);
            vec3 color = mix(shade, sunlit, lit);
            float opacity = 1.0 - exp(-den * stride * 0.58);
            accum += transmission * opacity * color;
            transmission *= (1.0 - opacity);
        }
        pos += view * stride;
    }
    vec3 result = accum + transmission * mist;
    float haze = smoothstep(90.0, 500.0, horizontal_dist);
    vec3 horizon = mix(vec3(0.64, 0.43, 0.32), vec3(0.93, 0.64, 0.35), toward_sun);
    ALBEDO = mix(result, horizon, haze);
}
