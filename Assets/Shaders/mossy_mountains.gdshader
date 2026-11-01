shader_type spatial;
render_mode cull_disabled;
uniform float base_height = 0.0;
uniform float summit_height = 66.0;
varying vec3 world_point;
varying vec3 world_normal;
float hash(vec3 p) {return fract(sin(dot(p,vec3(12.9898,78.233,45.164)))*43758.5453);}
float noise(vec3 p) {
 vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
 world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 float h=clamp((world_point.y-base_height)/max(summit_height,1.0),0.0,1.0);
 float slope=clamp(normalize(world_normal).y,0.0,1.0);
 float patches=noise(world_point*0.13);
 float detail=noise(world_point*0.52);
 float strata=sin(world_point.y*1.05+patches*3.0)*0.025;
 vec3 rock=mix(vec3(0.25,0.27,0.27),vec3(0.49,0.47,0.42),patches)+strata+(detail-0.5)*0.035;
 float moss=(1.0-smoothstep(0.32,0.67,h))*smoothstep(0.3,0.82,slope)*smoothstep(0.24,0.65,patches);
 vec3 color=mix(rock,mix(vec3(0.18,0.25,0.12),vec3(0.33,0.39,0.20),detail),moss*0.8);
 float snow=smoothstep(0.72,0.91,h+(patches-0.5)*0.13)*smoothstep(0.18,0.68,slope);
 ALBEDO=mix(color,vec3(0.86,0.90,0.91),snow);
 ROUGHNESS=0.95;
}
