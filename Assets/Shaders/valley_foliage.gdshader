shader_type spatial;
uniform vec4 leaf_color : source_color = vec4(0.24,0.42,0.28,1.0);
uniform float clock = 0.0;
uniform float wind = 0.3;
void vertex() {
 vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 VERTEX.x += sin(clock*0.8+at.x*0.15+at.z*0.2)*0.025*wind;
 VERTEX.z += cos(clock*0.65+at.z*0.12)*0.015*wind;
}
void fragment() { ALBEDO=leaf_color.rgb; ROUGHNESS=0.95; }
