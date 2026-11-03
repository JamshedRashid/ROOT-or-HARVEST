shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_mask : source_color, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float wind = 0.3;
uniform float sway_scale = 0.0;
void vertex() {
 vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 VERTEX.x += sin(clock * 1.6 + world.x * 0.13 + world.z * 0.09) * wind * sway_scale;
}
void fragment() {
 vec4 mask = texture(leaf_mask, UV);
 if (mask.r * mask.a < 0.45) discard;
 ALBEDO = vec3(0.085, 0.235, 0.038) * mix(0.8, 1.25, mask.r);
 ROUGHNESS = 1.0;
}
