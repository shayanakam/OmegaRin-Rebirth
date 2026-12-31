shader_type spatial;
render_mode cull_disabled;
uniform float time;
uniform float breeze;
uniform float transmit;
varying float tip;
void vertex(){
	tip=UV.y;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.x+=sin(time*2.7+.033*p.x+.019*p.z)*tip*tip*7.*breeze;
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	ALBEDO=mix(vec3(.008,.04,.055),vec3(.115,.36,.19),tip);
	ROUGHNESS=.78;
	SSS_STRENGTH=tip*transmit;
	BACKLIGHT=ALBEDO*transmit;
}
