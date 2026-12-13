shader_type spatial;
render_mode unshaded, shadows_disabled;

// Uniform panel size on all walls, including the entrance returns.
uniform int wing = 0;
uniform vec3 ivory : source_color = vec3(0.887,0.878,0.84);
uniform vec3 sand : source_color = vec3(0.745,0.635,0.558);
uniform vec3 mocha : source_color = vec3(0.456,0.343,0.304);
varying vec3 pos;
varying vec3 facing;
void vertex(){
	pos = VERTEX;
	facing = NORMAL;
}
float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment() {
	float u=abs(facing.z)>0.5 ? pos.x-44.7375 : pos.z+28.118;
	bool hall=wing==1;
	vec2 q=vec2(u,hall?pos.y+11.95:pos.y+11.1)/vec2(0.615,hall?0.643:0.61666667);
	float row=floor(q.y);
	vec3 color=ivory;
	if (hall) {
		color=sand;
		if(row==1. || row==3. || row==5. || row==10.) color=mocha;
		if(row>=6. && row<10.) color=ivory;
	} else {
		if (row>=24.) color=sand;
		if (mod(row,6.)<1. || row==26. || row==28.) color=mocha;
		if (row<0.) color=vec3(.39,.37,.36);
	}
	vec2 texel=max(fwidth(q), vec2(.0001));
	vec2 d=0.5-abs(fract(q)-0.5);
	vec2 grout=clamp((.009-d)/texel+.5,0.,1.)*min(vec2(1.),.022/texel);
	float joint=max(grout.x,grout.y);
	float light=0.91 + dot(facing,vec3(-0.13,0.,-0.08));
	if(hall && abs(pos.x-44.7375)<5.77 && pos.z>-28.13 && pos.z< -24.4) light*=.52;
	if(hall && abs(pos.x-44.7375)<.26 && pos.y< -8.69) color=sand;
	float base=smoothstep(-12.05,-10.76,pos.y);
	light*=mix(.71,1.,base);
	if(wing==0 && abs(facing.z)>.5){
		float dist=abs(pos.x-44.7375)-8.94;
		float over=pos.y-(pos.z<0.?-2.35:-7.);
		light*=.74+.26*smoothstep(-.1,3.5,max(over,dist));
	}
	color*=light*(.982+hash(floor(q))*.035);
	ALBEDO = color*(1.-.48*joint);
}
