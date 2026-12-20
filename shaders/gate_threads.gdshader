shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){ALBEDO=tint.rgb;ALPHA=tint.a*(0.75+0.25*sin(TIME*3.0+VERTEX.y*0.6));}
