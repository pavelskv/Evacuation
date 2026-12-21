shader_type spatial;
render_mode unshaded;
#include "res://models/interiors/gallery_common.gdshaderinc"
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
varying vec3 p;
void vertex(){ p=VERTEX; }

// One reflected ray per pixel into the static corridor shell. No extra viewport.
void fragment(){
	vec3 d=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float t=min((5.264-p.z)/max(.001,d.z),(d.y>0.?3.29-p.y:p.y)/max(abs(d.y),.001));
	vec3 hit=p+t*d;
	vec3 c=vec3(.853,.826,.771);
	if(hit.y>3.28){
		vec2 l=fixture(hit.xz);
		c+=.22*(1.-smoothstep(.27,.31,max(l.x,l.y)))-.12*joints((hit.xz+vec2(.625,-1.636))/.633+.5,.014);
	}else if(hit.y<.01){
		c-=vec3(.07,.138,.20)*insert_tile(hit.xz)+.11*joints((hit.xz-vec2(.0,4.064))/.6,.006);
	}else{
		c-=.065*cos((hit.x+.625)*2.48)*.5;
		if(abs(hit.y-1.014)<.10)c=vec3(.7,.44,.24);
		if(abs(hit.x-1.265)<.45 && hit.y<2.1)c=vec3(.24,.145,.10);
		if(abs(abs(hit.x+1.12)-6.08)<.51 && abs(hit.y-1.19)<.55)c=vec3(.93,.9,.848);
	}
	for(int i=-1;i<=1;i+=2){
		vec2 delta=vec2(float(i)*2.9,2.47)-p.xz;
		vec2 inv=sign(d.xz)/max(abs(d.xz),vec2(.00001));
		vec2 lo=delta*inv-.27*abs(inv);
		vec2 hi=delta*inv+.27*abs(inv);
		float enter=max(lo.x,lo.y);
		if(enter>0. && enter<min(t,min(hi.x,hi.y))){
			vec3 a=p+d*enter;
			vec2 uv=abs(mod(vec2(a.x+a.z,-a.y)/vec2(2.19,1.46),2.)-1.);
			c=textureLod(atlas,(vec2(1032.,536.)+uv*vec2(640.,480.))/vec2(2048.,1024.),1.).rgb*(lo.x>lo.y?.72:.88);
			if(a.y<.16)c=vec3(.86,.83,.77);
		}
	}
	vec3 seat=p+d*(.19/max(.001,d.z));
	if(abs(seat.x)<1.87&&seat.y<.81&&seat.y>.16)c=vec3(.146,.151,.155)*(.46+.54*smoothstep(.65,.81,seat.y));
	c*=.91+.09*smoothstep(.0,.87,hit.y);
	float cut=joints(vec2(p.x/.6,(p.y-.165)/.77),.003);
	ALBEDO=c*vec3(.958,.97,.974)-cut*.14+.026*texture(grain,p.xy).g;
}
