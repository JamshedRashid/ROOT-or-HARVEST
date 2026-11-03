shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform vec3 mesh_min;
uniform vec3 mesh_size=vec3(1.0);
uniform float clock=0.0;
uniform float gait=0.0;
uniform float eating=0.0;
uniform float flight=0.0;
uniform float folded=0.0;
uniform float bird=0.0;
uniform float hop=0.0;
void vertex(){
 vec3 size=max(mesh_size,vec3(0.001));
 vec3 p=VERTEX-mesh_min;
 float side=p.x>size.x*0.5?1.0:-1.0;
 float front=p.z>size.z*0.5?1.0:0.0;
 float stride=sin(clock*8.0+(side<0.0?3.14159:0.0)+front*3.14159);
 float leg=(1.0-smoothstep(size.y*0.30,size.y*0.53,p.y))*smoothstep(size.x*0.08,size.x*0.22,abs(p.x-size.x*0.5));
 p.z+=stride*size.y*0.16*leg*gait*(1.0-bird);
 p.y+=max(0.0,stride)*size.y*0.08*leg*gait*(1.0-bird);
 p.y+=(sin(clock*16.0)*0.009+hop*abs(sin(clock*5.0))*0.09)*size.y*gait;
 float head=smoothstep(size.z*0.54,size.z*0.76,p.z)*smoothstep(size.y*0.5,size.y*0.77,p.y);
 float angle=(eating*(0.58+sin(clock*3.5)*0.06))*head*mix(1.0,0.45,bird);
 vec2 pivot=vec2(size.y*0.62,size.z*0.55);
 float c=cos(angle),s=sin(angle);
 p.yz=mat2(vec2(c,s),vec2(-s,c))*(p.yz-pivot)+pivot;
 NORMAL.yz=mat2(vec2(c,s),vec2(-s,c))*NORMAL.yz;
 float span=p.x-size.x*0.5;
 float wing=smoothstep(size.x*0.12,size.x*0.40,abs(span))*bird;
 float flap=sin(clock*9.0)*0.65*flight;
 p.y+=abs(span)*sin(flap)*wing;
 p.x-=span*(1.0-cos(flap))*wing;
 p.x-=span*folded*0.88*wing;
 p.z-=abs(span)*folded*0.60*wing;
 VERTEX=p+mesh_min;
}
void fragment(){ALBEDO=COLOR.rgb;ROUGHNESS=1.0;}
