shader_type spatial;
render_mode cull_disabled;
uniform float clock = 0.0;
uniform float wave_scale = 1.0;
uniform float rain = 0.0;
uniform float daylight = 1.0;
uniform float shore_x = 100.0;
varying vec3 world_vertex;
void vertex() {
 world_vertex = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 float a = (0.09+rain*0.12)*wave_scale;
 VERTEX.y += sin(world_vertex.x*0.18+clock*0.65)*a+sin(world_vertex.z*0.3-clock*0.8)*a*0.45;
 NORMAL = normalize(vec3(-cos(world_vertex.x*0.18+clock*0.65)*a*0.18,1.0,-cos(world_vertex.z*0.3-clock*0.8)*a*0.135));
}
void fragment() {
 float ripple = sin(world_vertex.x*3.0+clock*1.7)*sin(world_vertex.z*2.4-clock*1.2);
 float foam = (1.0-smoothstep(0.0,4.0,abs(world_vertex.x-shore_x)))*smoothstep(0.0,0.9,sin(world_vertex.z*2.0+clock*1.8));
 ALBEDO = mix(vec3(0.018,0.055,0.11),vec3(0.09,0.36,0.45),daylight)*(1.0-rain*0.18)+ripple*0.012+vec3(foam*0.35);
 ROUGHNESS = 0.24+rain*0.1;
 METALLIC = 0.04;
 SPECULAR = 0.24;
}
