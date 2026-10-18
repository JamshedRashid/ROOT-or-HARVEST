shader_type sky;
uniform float daytime = 0.25;
uniform float cloud_cover = 0.2;
uniform float storm = 0.0;
uniform float clock = 0.0;
uniform float flash = 0.0;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898,78.233,37.719)))*43758.5453); }
void sky() {
 float sunheight = sin(daytime*6.2831853);
 float daylight = smoothstep(-0.15,0.3,sunheight);
 float sunset = (1.0-smoothstep(0.0,0.55,abs(sunheight)))*daylight;
 vec3 d = normalize(EYEDIR);
 vec3 horizon = mix(vec3(0.035,0.055,0.12),vec3(0.61,0.79,0.91),daylight);
 horizon = mix(horizon,vec3(0.95,0.48,0.32),sunset*0.7);
 vec3 zenith = mix(vec3(0.006,0.012,0.045),vec3(0.18,0.46,0.78),daylight);
 vec3 col = mix(horizon,zenith,pow(max(d.y,0.0),0.45));
 vec3 sun = normalize(vec3(cos(daytime*6.2831853),sunheight,0.18*sin(daytime*6.2831853)));
 float disc = smoothstep(0.99965,0.99985,dot(d,sun));
 float glow = pow(max(dot(d,sun),0.0),80.0);
 col += vec3(1.0,0.73,0.4)*(disc*2.0+glow*0.35)*daylight;
 float moon = smoothstep(0.9992,0.9996,dot(d,-sun));
 col += vec3(0.7,0.8,1.0)*moon*(1.0-daylight);
 float star = pow(hash(floor(d*600.0)),180.0)*step(0.08,d.y);
 float galaxy = pow(max(0.0,1.0-abs(d.x*0.6+d.y*0.3-d.z)*6.0),3.0)*0.04;
 col += (star+galaxy)*(1.0-smoothstep(-0.15,0.05,sunheight))*(1.0-cloud_cover*0.85);
 vec2 uv = d.xz/max(0.08,d.y)*0.7+vec2(clock*0.0006,clock*0.0002);
 float cloud = sin(uv.x*3.0+sin(uv.y*2.0))+sin(uv.y*4.2+cos(uv.x*2.0))*0.6+sin(uv.x*7.0+uv.y*6.0)*0.2;
 cloud = smoothstep(1.3-cloud_cover*2.2,1.65-cloud_cover*1.4,cloud)*smoothstep(0.02,0.16,d.y);
 vec3 cloudcolor = mix(vec3(0.09,0.12,0.21),mix(vec3(0.95,0.96,1.0),vec3(1.0,0.65,0.48),sunset),daylight);
 col = mix(col,cloudcolor,cloud*0.85);
 col = mix(col,vec3(0.12,0.15,0.2),storm*0.65);
 COLOR = col+vec3(flash*0.5);
}
