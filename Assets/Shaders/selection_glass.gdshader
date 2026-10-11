shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform vec2 panel_size = vec2(380.0, 340.0);
void fragment() {
	vec2 half_size = panel_size * 0.5;
	vec2 local = UV * panel_size - half_size;
	float radius = 24.0;
	vec2 q = abs(local) - (half_size - vec2(radius));
	float distance = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float mask = 1.0 - smoothstep(-1.0, 1.0, distance);
	vec2 bend = normalize(local + vec2(0.001)) * SCREEN_PIXEL_SIZE * 1.5 * smoothstep(-14.0, 0.0, distance);
	vec3 scene = textureLod(screen_texture, SCREEN_UV + bend, 1.2).rgb;
	vec3 glass = mix(scene, vec3(0.94, 0.97, 0.92), 0.68);
	float rim = smoothstep(-2.5, -0.5, distance);
	glass = mix(glass, vec3(1.0), rim * 0.75);
	glass += 0.035 * (1.0 - UV.y);
	COLOR = vec4(glass, mask);
}
