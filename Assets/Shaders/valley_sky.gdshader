shader_type sky;
// Adapted from the user-supplied SourceCode.zip; driven by the existing host clock.
uniform float daytime = 0.25;
uniform float cloud_cover = 0.2;
uniform float storm = 0.0;
uniform float clock = 0.0;
uniform float flash = 0.0;
uniform sampler2D cloud_tex_01 : repeat_enable, filter_linear;
uniform sampler2D cloud_tex_02 : repeat_enable, filter_linear;
group_uniforms Sky;
uniform vec4 sky_day : source_color = vec4(0.12,0.39,0.76,1.0);
uniform vec4 horizon_day : source_color = vec4(0.72,0.84,0.92,1.0);
uniform vec4 horizon_sunset : source_color = vec4(0.96,0.43,0.18,1.0);
uniform vec4 sky_sunset : source_color = vec4(0.19,0.23,0.43,1.0);
uniform vec4 horizon_night : source_color = vec4(0.045,0.075,0.15,1.0);
uniform vec4 sky_night : source_color = vec4(0.008,0.018,0.055,1.0);
uniform float horizon_exponent = 2.0;
group_uniforms Clouds;
uniform vec2 cloud_tiling = vec2(1.0);
uniform vec2 wind_speed = vec2(0.012,0.004);
uniform float cloud_depth = 0.15;
uniform float cloud_shape_exponent = 1.4;
uniform float cloud_occlude_exponent = 1.0;
group_uniforms Sun;
uniform float sun_scale = 0.035;
uniform float sun_strength = 3.0;
uniform vec4 sun_color : source_color = vec4(1.0,0.85,0.5,1.0);
group_uniforms Moon;
uniform float moon_scale = 0.028;
uniform float moon_strength = 1.6;
uniform vec4 moon_color : source_color = vec4(0.64,0.77,1.0,1.0);
group_uniforms;

float hash(vec3 p) { return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453); }
float cloud_height(sampler2D tex, vec2 uv, float density) {
 float value = texture(tex,uv).r;
 return pow(clamp((value-(1.0-density))/max(0.05,density),0.0,1.0),cloud_shape_exponent);
}
void sky() {
 vec3 d = normalize(EYEDIR);
 float angle = daytime*6.283185307;
 float sunheight = sin(angle);
 // Do not use LIGHT0_DIRECTION: the gameplay key light becomes moonlight at night.
 vec3 sun_dir = normalize(vec3(cos(angle),sunheight,sunheight*0.25));
 float daylight = smoothstep(-0.15,0.3,sunheight);
 float sunset = (1.0-smoothstep(0.0,0.65,abs(sunheight)))*smoothstep(-0.22,0.02,sunheight);
 vec3 horizon = mix(horizon_night.rgb,mix(horizon_day.rgb,horizon_sunset.rgb,sunset*0.8),daylight);
 vec3 zenith = mix(sky_night.rgb,mix(sky_day.rgb,sky_sunset.rgb,sunset*0.65),daylight);
 vec3 color = mix(zenith,horizon,pow(1.0-clamp(d.y,0.0,1.0),horizon_exponent));
 float cloud_value = 0.0;
 if (d.y > 0.005) {
  // Guard the horizon intersection; never divide by zero / sample at infinity.
  float plane_t = 1.0/max(d.y,0.025);
  vec2 wind = wind_speed*clock*0.1;
  vec2 uv = d.xz*plane_t*cloud_tiling*0.2;
  float density = mix(0.62,1.0,clamp(cloud_cover+storm*0.4,0.0,1.0));
  float a = cloud_height(cloud_tex_01,uv+wind,density);
  float b = cloud_height(cloud_tex_02,uv+wind*0.5,density);
  a = cloud_height(cloud_tex_01,uv+wind+d.xz*a*cloud_depth*0.1,density);
  b = cloud_height(cloud_tex_02,uv+wind*0.5+d.xz*b*cloud_depth*0.1,density);
  cloud_value = smoothstep(0.10,0.42,a*0.65+b*0.35)*smoothstep(0.015,0.16,d.y);
  cloud_value = mix(cloud_value,0.9*smoothstep(0.0,0.08,d.y),storm*0.75);
 }
 vec3 cloud_color = mix(vec3(0.075,0.11,0.19),mix(vec3(0.96,0.97,1.0),vec3(1.0,0.65,0.46),sunset),daylight);
 cloud_color = mix(cloud_color,vec3(0.23,0.26,0.30),storm*0.85);
 // Soft shaded edges keep moving cloud masses readable rather than flat white.
 cloud_color *= mix(0.78,1.0,cloud_value);
 color = mix(color,cloud_color,cloud_value*0.94);
 float sun_distance = clamp(1.0-distance(d,sun_dir),0.0,1.0);
 float sun_disc = smoothstep(1.0-sun_scale,1.0-sun_scale*0.85,sun_distance);
 float sun_glow = clamp(pow(sun_distance,12.0)*0.18,0.0,1.0);
 float sun_visibility = (1.0-pow(cloud_value,cloud_occlude_exponent))*smoothstep(-0.04,0.04,sunheight);
 color += sun_color.rgb*(sun_disc*sun_strength+sun_glow)*sun_visibility;
 float moon_distance = clamp(1.0-distance(d,-sun_dir),0.0,1.0);
 float moon_disc = smoothstep(1.0-moon_scale,1.0-moon_scale*0.85,moon_distance);
 float moon_glow = clamp(pow(moon_distance,18.0)*0.08,0.0,1.0);
 float moon_visibility = smoothstep(-0.04,0.04,-sunheight);
 color += moon_color.rgb*(moon_disc*moon_strength+moon_glow)*moon_visibility*(1.0-cloud_value*0.9);
 float stars = pow(hash(floor(d*600.0)),180.0)*step(0.08,d.y);
 float galaxy = pow(max(0.0,1.0-abs(d.x*0.6+d.y*0.3-d.z)*6.0),3.0)*0.04;
 color += (stars+galaxy)*(1.0-smoothstep(-0.15,0.05,sunheight))*(1.0-cloud_value)*(1.0-cloud_cover*0.6);
 color = mix(color,vec3(0.12,0.15,0.2),storm*0.65);
 COLOR = max(color+vec3(flash*0.5),vec3(0.0));
}
