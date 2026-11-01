shader_type spatial;
render_mode cull_disabled;
uniform float clock = 0.0;
uniform float wave_scale = 1.0;
uniform float rain = 0.0;
uniform float daylight = 1.0;
uniform float daytime = 0.25;
uniform float shore_x = 100.0;
varying vec3 world_vertex;
void vertex() {
 world_vertex = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 float a = (0.065+rain*0.045)*wave_scale;
 float p = dot(world_vertex.xz,vec2(0.075,0.028))+clock*0.53;
 float q = dot(world_vertex.xz,vec2(-0.04,0.10))-clock*0.39;
 float r = dot(world_vertex.xz,vec2(0.16,-0.09))+clock*0.81;
 VERTEX.y += a*(sin(p)+sin(q)*0.32+sin(r)*0.18);
 float dx = a*(cos(p)*0.075-cos(q)*0.0128+cos(r)*0.0288);
 float dz = a*(cos(p)*0.028+cos(q)*0.032-cos(r)*0.0162);
 NORMAL = normalize(vec3(-dx,1.0,-dz));
}
void fragment() {
 float angle = daytime*6.283185307;
 float elevation = sin(angle);
 float twilight = (1.0-smoothstep(0.0,0.5,abs(elevation)))*smoothstep(-0.2,0.02,elevation);
 float ripple = sin(dot(world_vertex.xz,vec2(1.7,0.8))+clock*1.4)*sin(dot(world_vertex.xz,vec2(-0.7,1.5))-clock*0.9);
 float shore = 1.0-smoothstep(0.0,3.0,abs(world_vertex.x-shore_x));
 float foam = shore*smoothstep(0.25,0.9,sin(world_vertex.z*0.65+clock*0.8))*0.22;
 vec3 water = mix(vec3(0.012,0.036,0.073),vec3(0.055,0.40,0.48),daylight);
 water = mix(water,vec3(0.26,0.20,0.22),twilight*0.32);
 water = mix(water,vec3(0.10,0.18,0.22),rain*0.45);
 vec3 sun_dir = normalize(vec3(cos(angle),elevation,elevation*0.25));
 vec3 light_dir = elevation>0.0 ? sun_dir : -sun_dir;
 vec3 view_world = normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz);
 vec3 normal_world = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
 normal_world = normalize(normal_world+vec3(sin(dot(world_vertex.xz,vec2(0.43,0.19))+clock*0.9)*0.06,0.0,sin(dot(world_vertex.xz,vec2(-0.22,0.36))-clock*0.7)*0.045));
 NORMAL = normalize((VIEW_MATRIX*vec4(normal_world,0.0)).xyz);
 float glint = pow(max(0.0,dot(reflect(-light_dir,normal_world),view_world)),28.0);
 vec3 highlight = elevation>0.0 ? mix(vec3(1.0,0.77,0.4),vec3(1.0,0.91,0.74),smoothstep(0.1,0.6,elevation)) : vec3(0.35,0.48,0.7);
 float swell = sin(dot(world_vertex.xz,vec2(0.075,0.028))+clock*0.53)+sin(dot(world_vertex.xz,vec2(-0.04,0.10))-clock*0.39)*0.32;
 ALBEDO = water*(0.96+swell*0.04)+ripple*(0.005+rain*0.008)+vec3(foam);
 EMISSION = highlight*glint*(0.13+twilight*0.10)*(1.0-rain*0.75);
 ROUGHNESS = 0.30+rain*0.13;
 METALLIC = 0.02;
 SPECULAR = 0.26;
}
