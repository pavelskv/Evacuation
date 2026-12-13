shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 pos;
varying vec3 world;
varying vec3 facing;
void vertex(){
	pos=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing=NORMAL;
}
void fragment(){
	vec3 dir=normalize(CAMERA_POSITION_WORLD-world);
	float u=abs(facing.z)>.5?pos.x:pos.z;
	float room=floor(u/2.9825);
	float level=floor((pos.y+11.1)/3.7);
	float seed=fract(sin(dot(vec2(room,level),vec2(73.4,13.7)))*617.2);
	float reflection=smoothstep(-.33,.21,-dir.y+sin(u*.56)*.04);
	float blind=smoothstep(.01,.13,seed)*.4+.12;
	float stripe=.018*sin(u*48.)*max(0.,1.-fwidth(u)*9.);
	vec3 sky=mix(vec3(.28,.37,.41),vec3(.53,.65,.75),reflection);
	vec3 inside=mix(vec3(.057,.092,.105),vec3(.266,.325,.343)+stripe,step(.66,seed));
	float transom=mod(pos.y+11.1,3.7);
	float shade=1.-.36*smoothstep(2.56,2.79,transom);
	ALBEDO=shade*mix(inside,sky,blind*.54+.22*reflection);
}
