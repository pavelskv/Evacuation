shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D canopy : repeat_disable, filter_linear;
varying vec2 ground;

void vertex(){
	ground=VERTEX.xz;
}
float rect(vec2 p, vec2 b, float r){
	vec2 q=abs(p)-b+r;
	return min(max(q.x,q.y),0.)+length(max(q,0.))-r;
}
float merge(float a,float b,float r){
	float h=clamp(.5+.5*(b-a)/r,0.,1.);
	return mix(b,a,h)-r*h*(1.-h);
}
float mask(float d, float aa){
	return 1.-smoothstep(-aa,aa,d);
}
float hash(vec2 p) {
	vec3 s=fract(p.xyx*vec3(.1031,.103,.0973));
	s+=dot(s,s.yzx+33.33);
	return fract((s.x+s.y)*s.z);
}

void fragment(){
	vec2 p=ground-vec2(44.7375,0.);
	float x=abs(p.x);
	float z=p.y;
	float aa=max(.006,0.45*length(fwidth(p)));
	// Roads on both sides, north service yard and the T junction at the entrance.
	float road=rect(vec2(x-56.0,z-9.),vec2(3.05,43.7),1.1);
	road=merge(road,rect(p-vec2(0.,39.),vec2(55.,14.5),1.25),3.4);
	road=merge(road,rect(p-vec2(55.,-34.3),vec2(111.,3.12),1.9),3.2);
	road=merge(road,rect(p-vec2(0.,-92.),vec2(3.78,58.),.2),5.7);
	road=merge(road,rect(vec2(x-31.,z+27.),vec2(20.,5.9),1.7),1.4);
	float pad=rect(p-vec2(0.,-30.2),vec2(15.65,4.92),.24);
	float border=rect(p-vec2(0.,-0.9),vec2(46.96,11.69),.4);
	border=min(border,rect(p-vec2(0.,0.),vec2(11.0,38.7),.25));
	border=min(border,rect(vec2(x-31.,z+20.2),vec2(22.1,1.05),.1));
	border=min(border,rect(vec2(x-31.,z-17.),vec2(22.4,1.),.2));
	border=min(border,rect(vec2(x-31.1,z-16.),vec2(1.1,12.),.4));
	border=min(border,rect(vec2(x-14.,z-15.),vec2(1.05,10.),.25));
	border=min(border,rect(vec2(x-5.,z+74.),vec2(1.12,39.),.25));

	float n=texture(grain,p*.097).r-.5;
	float n2=texture(grain,p*.42).r-.5;
	float n3=texture(grain,p*.011).r-.5;
	float g=texture(grain,p*.0019).r-.5;
	vec3 grass=mix(vec3(.222,.302,.143),vec3(.494,.496,.235),clamp(.34+g*.8+n3*.66+n*.47,0.,1.));
	grass+=vec3(n*.095+n2*.23);
	vec3 asphalt=vec3(.332,.325,.319)+vec3(.087*n+.19*n2+.077*n3+.084*g);
	asphalt*=1.-.083*mask(abs(abs(x-56.)-1.1)-.29,aa)*mask(road,aa);
	vec3 col=mix(grass,asphalt,mask(road,aa));
	// Walking surfaces and patterned paving at the portico.
	float path=max(border,-road);
	float paving=min(pad,path);
	vec2 t=p/vec2(.39,.29);
	t.x+=mod(floor(t.y),2.)*.5;
	vec2 edge=abs(fract(t)-.5);
	float line=mask(.491-max(edge.x,edge.y),aa*2.)*clamp(.055/aa,0.,1.);
	float pat=max(abs(fract(p.x/2.)-.5),abs(fract(p.y/2.)-.5));
	vec3 stone=mix(vec3(.671,.645,.596),vec3(.575,.434,.377),step(.39,pat)*mask(pad,aa));
	stone+=vec3((hash(floor(t))-.5)*.073+.11*n2+.051*n-line*.086);
	col=mix(col,stone,mask(paving,aa));
	float curb=min(abs(road),abs(border));
	col=mix(col,vec3(.816,.79,.714)+n*.09,mask(curb-.083,aa)*mask(pad* -1.,aa)*step(-0.09,road));
	// Ambient shading at the wall foundations and in the lee of each wing.
	float distance_to_wall=min(rect(p-vec2(0.,-1.),vec2(45.31,7.89),0.),rect(p-vec2(0.,4.48),vec2(8.95,32.64),0.));
	float ao=mix(.68,1.,smoothstep(0.,1.8,distance_to_wall));
	float shadow=rect(p-vec2(-1.8,7.9),vec2(45.1,14.1),.9);
	shadow=min(shadow,rect(p-vec2(-1.2,7.7),vec2(9.3,33.),1.1));
	ao*=mix(.66,1.,smoothstep(-.5,1.1,shadow));
	ao*=texture(canopy,(p+vec2(100.,100.))/200.).r;
	col*=ao;
	ALBEDO=mix(col,vec3(.47,.55,.50),smoothstep(76.,166.,length(p)));
}
