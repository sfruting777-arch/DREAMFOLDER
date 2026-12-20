shader_type spatial;
render_mode unshaded, cull_back;

varying vec3 metric;
varying vec3 face_normal;
varying vec3 dimensions;
varying vec4 tint;
float random_cell(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() {
    dimensions=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    metric=VERTEX*dimensions+dimensions*0.5;
    face_normal=NORMAL;
    tint=COLOR;
}
void fragment() {
    vec3 n=normalize(face_normal);
    float face=0.70+0.25*max(n.x,0.0)+0.12*max(-n.z,0.0);
    vec3 base=tint.rgb*face;
    if (abs(n.y)<0.5) {
        float axis=abs(n.x)>0.5?metric.z:metric.x;
        vec2 grid=vec2(axis/2.3,metric.y/3.1);
        vec2 cell=floor(grid), uv=fract(grid);
        float window=step(0.17,uv.x)*(1.0-step(0.83,uv.x))*step(0.27,uv.y)*(1.0-step(0.76,uv.y));
        vec3 glass=mix(vec3(0.105,0.15,0.20),vec3(0.81,0.61,0.29),step(0.79,random_cell(cell+metric.xz*0.01)));
        base=mix(base,glass,window*0.80);
        base*=0.86+0.14*smoothstep(0.0,0.10,uv.y);
    } else {
        base=tint.rgb*0.87;
    }
    ALBEDO=base;
}
