shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D particle_texture : source_color, filter_linear;
void vertex() {
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2]*length(MODEL_MATRIX[2].xyz), MODEL_MATRIX[3]);
}
void fragment() {
 ALBEDO = COLOR.rgb;
 ALPHA = texture(particle_texture,UV).r*COLOR.a;
}
