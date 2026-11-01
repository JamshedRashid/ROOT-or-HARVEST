shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
 ALBEDO=vec3(0.0);
 ALPHA=(1.0-smoothstep(0.10,0.50,length(UV-vec2(0.5))))*0.13;
}
