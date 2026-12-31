shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D planar : source_color, filter_linear;
uniform sampler2D bed : repeat_enable, filter_linear_mipmap;
uniform float time;
uniform float wave=1.;
uniform float foam=.52;
uniform float sunlace=.48;
uniform float mirror=.42;
uniform vec3 mirror_x;
uniform vec3 mirror_y;
varying vec3 local;
vec3 swell(vec2 p,vec2 dir,float wavelength,float height,float speed){
	float phase=dot(dir,p)*6.283185/wavelength+time*speed;
	return height*vec3(dir.x*.47*cos(phase),sin(phase),dir.y*.47*cos(phase));
}
void vertex(){
	vec2 p=VERTEX.xz;
	VERTEX+=wave*(swell(p,vec2(.96,.28),135.,1.9,1.52)+swell(p,vec2(-.8,.6),69.,1.1,2.1)+swell(p,vec2(.28,-.96),43.,.63,2.62));
	local=VERTEX;
}
void fragment(){
	vec2 p=local.xz;
	vec3 normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(normal,VIEW)<0.)normal=-normal;
	NORMAL=normal;
	vec2 eddy=vec2(sin(p.y*.067+time*1.35),cos(p.x*.093-time*.84));
	vec2 st=vec2(dot(local,mirror_x),-dot(local,mirror_y))+.5+wave*eddy*vec2(.002,.006);
	vec3 ref=texture(planar,st).rgb*.5+texture(planar,st+vec2(.0025,.004)).rgb*.25+texture(planar,st-vec2(.0025,.004)).rgb*.25;
	float rim=pow(1.-clamp(dot(normal,VIEW),0.,1.),3.);
	float s=sin(.082*p.x+eddy.x+time)+sin(.118*p.y+eddy.y-time)+sin(.047*(p.x+p.y)-time*.6);
	float caustic=pow(1.-smoothstep(.0,.41,abs(s)),2.)*sunlace;
	float depth=min(762.-abs(p.x),97.-abs(p.y));
	float bubbles=texture(bed,p/116.+eddy*.018).b;
	float edge=1.-smoothstep(1.,10.,depth+local.y*1.25-9.*bubbles);
	ALBEDO=mix(vec3(.006,.045,.072),vec3(.043,.16,.17),rim+edge*.4);
	EMISSION=vec3(.034,.12,.113)*(caustic+edge*foam*4.)+mirror*ref*1.7;
	METALLIC=.18;
	ROUGHNESS=.23;
}
