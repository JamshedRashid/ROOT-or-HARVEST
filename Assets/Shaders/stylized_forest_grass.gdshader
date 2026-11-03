shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 village_bounds;
varying vec3 world_position;
void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
 vec2 p = world_position.xz;
 vec2 outside = max(village_bounds.xy - p, p - village_bounds.zw);
 float forest = smoothstep(4.0, 16.0, max(outside.x, outside.y));
 vec3 grass_color = texture(grass, p / 20.0).rgb;
 ALBEDO = mix(vec3(0.138, 0.227, 0.074), grass_color, forest);
 ROUGHNESS = 0.95;
}
