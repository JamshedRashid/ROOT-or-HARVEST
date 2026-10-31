shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float animation_time = 0.0;
uniform float phase = 0.0;
uniform float intensity : hint_range(0.25, 2.0) = 1.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.13, 0.015, 1.0);
uniform vec4 middle_color : source_color = vec4(1.0, 0.48, 0.025, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.93, 0.48, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	// Camera-facing flame card; keep the node's scale and world-space position.
	vec3 model_scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * model_scale.x,
		INV_VIEW_MATRIX[1] * model_scale.y, INV_VIEW_MATRIX[2] * model_scale.z, MODEL_MATRIX[3]);
}

void fragment() {
	float t = animation_time + phase;
	float height = 1.0 - UV.y;
	float n = noise2(UV * vec2(4.2, 6.0) + vec2(phase, t * 2.8));
	float fine = noise2(UV * vec2(8.0, 11.0) + vec2(-t * 0.3, t * 4.3));
	float sway = sin(height * 7.0 - t * 4.0) * 0.055 * height;
	float x = UV.x - 0.5 + sway + (n - 0.5) * 0.18 * height;
	float width = mix(0.44, 0.015, pow(height, 0.75));
	float edge = width - abs(x) - (n - 0.5) * 0.10;
	float alpha = smoothstep(0.0, 0.018, edge);
	alpha *= 1.0 - smoothstep(0.65, 1.0, height + (n - 0.5) * 0.30);
	alpha *= smoothstep(0.0, 0.055, height);
	float heat = clamp((1.0 - height) * 0.85 + (width - abs(x)) * 1.3 + (fine - 0.5) * 0.22, 0.0, 1.0);
	vec3 color = mix(edge_color.rgb, middle_color.rgb, step(0.32, heat));
	color = mix(color, core_color.rgb, step(0.78, heat));
	ALBEDO = color * intensity;
	ALPHA = alpha;
}
