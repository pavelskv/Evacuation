shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://models/interiors/gallery_common.gdshaderinc"
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D portraits:source_color,filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex(){
	p=VERTEX;
}
void fragment(){
	int kind=int(COLOR.a*10.+.5);
	vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 st=vec2(p.x+p.z,-p.y);
	float fleck=texture(grain,st*1.76).g-.5;
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float ambient=.88+.1*n.y+.045*n.z+.06*n.x;
	float bounce=.69+.31*smoothstep(.0,.67,p.y);
	vec3 col=COLOR.rgb*ambient*bounce;
	if(kind==9){
		col=texture(portraits,UV).rgb;
	}else if(kind==1){
		vec2 wooduv=abs(mod(st/vec2(2.19,1.46),2.)-1.);
		vec3 wood=texture(atlas,(vec2(1032.,536.)+wooduv*vec2(640.,480.))/vec2(2048.,1024.)).rgb;
		vec2 l=fixture(p.xz);
		float pool=exp(-l.x*l.x*1.4-pow(abs(p.y-2.56),2.)*1.42);
		float wash=exp(-pow(abs(abs(p.x)-4.53),2.)*1.15-pow(abs(p.y-2.62),2.)*2.);
		col=wood*vec3(.992,.956,.916)*ambient*bounce*(.96+.19*pool)+.045*rim;
		if(p.z<.06)col+=wash*vec3(.116,.134,.152);
		col*=1.-.18*smoothstep(3.02,3.3,p.y);
		if(p.z<.06){
			float dx=abs(abs(abs(p.x)-4.52)-.47);
			vec2 d=max(vec2(dx,abs(p.y-1.88))-vec2(.215,.318),vec2(0.));
			col*=1.-.32*exp(-dot(d,d)*920.);
			col*=1.-.23*(1.-smoothstep(.22,.46,abs(abs(p.x)-3.39)))*(1.-smoothstep(2.05,2.3,p.y));
		}
	}else if(kind==2){
		col=texture(atlas,UV).rgb*1.035+.025*rim;
	}else if(kind==3){
		float band=smoothstep(-.14,.18,r.y);
		float side=pow(abs(r.x),14.);
		col=COLOR.rgb*(.26+.52*band+.44*side)+.57*pow(abs(r.z),24.)+.5*pow(abs(r.y),22.)+.22*pow(abs(sin(8.*r.x)),12.);
	}else if(kind==4){
		float glow=pow(max(0.,r.y),6.);
		col=COLOR.rgb*(.70+.53*n.y+.12*n.z+fleck*.29)+vec3(.155,.187,.212)*(.92*glow+.9*rim);
		col*=.65+.35*smoothstep(.11,.51,p.y);
		col*=.76+.24*smoothstep(.364,.56,p.z);
		col+=.026*pow(1.-abs(n.y),5.)*smoothstep(.5,.83,p.y);
	}else if(kind==6){
		vec2 l=fixture(p.xz);
		vec2 grid=vec2((p.x+.625)/.6335,(p.z-1.636)/.632)+.5;
		float seam=joints(grid,.018);
		float edge=min(p.z,5.264-p.z);
		float ao=.83+.17*smoothstep(0.,.5,edge);
		float spill=exp(-dot(l,l)*1.45);
		float pore=texture(grain,p.xz*2.2).g-.5;
		col=vec3(.817,.787,.736)*(.96-.157*seam+.32*pore+.095*spill)*ao;
		if(abs(p.x)<3. && p.z<1.315){
			col=vec3(.848,.825,.777)*ao*(.97+.08*pore);
		}
		float a=max(l.x,l.y);
		col=mix(col,vec3(.58,.55,.5),1.-smoothstep(.30,.312,a));
		col=mix(col,vec3(1.09,1.09,1.11)-.12*l.y,1.-smoothstep(.277,.295,a));
	}
	ALBEDO=col;
}

