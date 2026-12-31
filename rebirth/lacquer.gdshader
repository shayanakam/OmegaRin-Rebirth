shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float strength=.85;
uniform float transmit=.36;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float emission=0.0;
uniform float haze=0.;
uniform float breeze=0.;
uniform float clock=0.;
uniform float style=0.0;
varying vec3 pos;
varying vec3 n;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(style==5.0){
		float sway=sin(clock*1.72+pos.x*.016+pos.z*.013);
		VERTEX.x+=.048*breeze*sway;
		VERTEX.y+=.036*breeze*cos(pos.z*.037+clock*2.35);
	}
}
vec3 mapped(vec3 nrm, vec3 point, vec2 st, float power){
	vec3 dx=dFdx(point), dy=dFdy(point);
	vec2 u=dFdx(st), v=dFdy(st);
	vec3 t=cross(dy,nrm)*u.x+cross(nrm,dx)*v.x;
	vec3 b=cross(dy,nrm)*u.y+cross(nrm,dx)*v.y;
	float m=inversesqrt(max(max(dot(t,t),dot(b,b)),1e-10));
	vec2 slope=texture(relief,st).rg*2.-1.;
	return normalize(nrm+power*m*(slope.x*t+slope.y*b));
}
void fragment() {
	vec3 w=pow(abs(n),vec3(5.));
	w/=max(dot(w,vec3(1)),0.001);
	vec2 uv=pos.xz*w.y + pos.xy*w.z + pos.zy*w.x;
	vec3 noise=texture(grain,uv*vec2(.004,.009)).rgb;
	float cloud=texture(grain,uv*0.00029).b;
	float dye=mix(.82,1.18,cloud)*(.89+.22*noise.b);
	if(style==1.0){
		float streak=texture(grain,vec2(uv.x/512.,uv.y/400.+sin(uv.x*.02)*.002)).g;
		dye*=.84+.26*streak;
	}
	vec3 base=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	NORMAL=mapped(NORMAL,VERTEX,uv*vec2(.0025,.005),strength*(style==1.0?.62:.18));
	ALBEDO=base*dye;
	SSS_STRENGTH=(style==5.0?1.:0.)*transmit;
	BACKLIGHT=style==5.0?base*transmit:vec3(0.);
	AO=clamp(.83+.27*noise.r,.58,1.);
	ROUGHNESS=style==2.0?0.32+.14*noise.r:0.62+.23*noise.g;
	METALLIC=style==2.0?0.43:0.;
	EMISSION=base*(.08+emission);
	float distance_fog=smoothstep(55.,505.,-pos.y)*haze;
	ALBEDO*=1.-distance_fog;
	EMISSION=mix(EMISSION,vec3(.009,.015,.045),distance_fog);
	if(style==5.0){
		ALBEDO*=.71+.28*n.y;
		EMISSION+=vec3(.055,.007,.023)*max(0.,n.y);
	}
}
