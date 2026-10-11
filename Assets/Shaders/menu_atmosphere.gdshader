shader_type canvas_item;
uniform bool compact = false;
void fragment() {
	float left = 1.0 - smoothstep(0.22, 0.72, UV.x);
	float bottom = smoothstep(0.65, 1.0, UV.y) * 0.3;
	COLOR = vec4(0.025, 0.12, 0.105, max(compact ? 0.62 : left * 0.86, bottom));
}
