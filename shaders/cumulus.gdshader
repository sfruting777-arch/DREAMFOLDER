shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D cloud_texture : source_color, filter_linear, repeat_disable;
varying vec3 cloud_center;
varying float phase;
const vec3 SUN = vec3(0.36, 0.12, -0.925);

void vertex() {
    vec3 center = MODEL_MATRIX[3].xyz;
    phase = dot(center.xz, vec2(0.137,0.071));
    // Small, independent currents in addition to the slow cloud bank drift.
    float wind = 0.11 + 0.025*sin(phase*0.43);
    center += vec3(sin(TIME*wind+phase)*2.4,
                   sin(TIME*0.095+phase*1.7)*0.8,
                   cos(TIME*(wind+0.035)+phase)*4.8);
    cloud_center = center;
    vec3 forward = CAMERA_POSITION_WORLD-center;
    forward.y=0.0;
    forward = normalize(forward+vec3(0.00001,0.0,0.00001));
    vec3 right=normalize(cross(vec3(0.0,1.0,0.0),forward));
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),
        vec4(0.0,1.0,0.0,0.0),vec4(forward,0.0),vec4(center,1.0));
}

void fragment() {
    vec2 uv=UV;
    // Very slow micro-deformation so the puffs are not static images.
    float edge = sin(uv.x*3.14159265)*sin(uv.y*3.14159265);
    uv += edge*0.018*vec2(sin(uv.y*13.0+TIME*0.42+phase),
                          sin(uv.x*10.0-TIME*0.31+phase));
    vec4 t=texture(cloud_texture,uv);
    float value=dot(t.rgb,vec3(0.2126,0.7152,0.0722));
    float lit=smoothstep(0.19,0.84,value);
    float facing=clamp(dot(normalize(cloud_center-CAMERA_POSITION_WORLD),normalize(SUN)),0.0,1.0);
    float warm=0.25+0.75*pow(facing,3.0);
    vec3 shadow=mix(vec3(0.19,0.23,0.32),vec3(0.30,0.25,0.28),warm*0.55);
    vec3 high=mix(vec3(0.91,0.90,0.86),vec3(1.0,0.73,0.37),warm);
    vec3 c=mix(shadow,high,lit);
    // Preserve the fine baked occlusion while adding warm sunset scattering.
    c = mix(c,t.rgb,0.16);
    float rim=pow(clamp(lit,0.0,1.0),4.0)*pow(facing,5.0);
    ALBEDO=c+vec3(0.13,0.075,0.025)*rim;
    ALPHA=t.a;
}
