shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Soft distant undercast. The visible cumulus banks above it use individually
// depth-sorted, pre-shaded cloud impostors rather than per-pixel ray marching.
uniform sampler3D volume_noise : filter_linear, repeat_enable;
varying vec3 world_pos;
const vec3 SUN = vec3(0.36, 0.12, -0.925);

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
    ALBEDO = mix(c,horizon,smoothstep(105.0,510.0,dist));
}
