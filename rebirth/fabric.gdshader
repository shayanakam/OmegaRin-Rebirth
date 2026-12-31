shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float strength=.85;
uniform float transmit=.36;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float edge = 0.47;
uniform float exposure = 1.0;
uniform float texture_weight = 1.0;
uniform float impact = 0.0;
uniform vec3 rim_color : source_color = vec3(0.47, 0.78, 1.0);
varying vec3 local;
varying vec3 axis;
void vertex() {
	local = VERTEX;
	axis = NORMAL;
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
	vec3 blend = pow(abs(axis), vec3(4.0));
	blend /= max(0.001, dot(blend,vec3(1.0)));
	vec3 pattern = texture(grain, local.zy/13.0).rgb*blend.x + texture(grain, local.xz/13.0).rgb*blend.y + texture(grain, local.xy/13.0).rgb*blend.z;
	float steel = float(COLOR.a < 0.89 && COLOR.a > 0.64);
	float skin = float(COLOR.a < 0.64 && COLOR.a > 0.38);
	float lamp = float(COLOR.a < 0.38);
	float weave = mix(pattern.r,pattern.g,steel);
	float dye = 1.0 + ((weave-0.5)*0.43 + (pattern.b-0.5)*0.20)*texture_weight;
	vec2 tex=(local.zy*blend.x+local.xz*blend.y+local.xy*blend.z)/42.;
	NORMAL=mapped(NORMAL,VERTEX,tex,strength*(.22-.16*skin));
	SSS_STRENGTH=skin*transmit*.43;
	BACKLIGHT=skin*transmit*vec3(.18,.05,.035);
	vec3 tint = COLOR.rgb * dye * exposure;
	float edge_light = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),2.8);
	ALBEDO = tint;
	METALLIC = steel*0.68;
	ROUGHNESS = clamp(0.71 - steel*0.42 - skin*0.09 + (weave-0.5)*0.34*texture_weight,0.12,0.96);
	EMISSION = tint*(0.13+0.12*skin+lamp*1.35) + edge_light * edge * rim_color * (0.50+max(0.0,-NORMAL.x)) + vec3(1.0,0.8,0.6)*impact;
}
