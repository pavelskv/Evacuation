shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://models/interiors/gallery_common.gdshaderinc"
uniform sampler2D tile : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color;
uniform int kind; // 0 plaster, 1 terrazzo, 2 porcelain, 3 laminate, 4 oak, 5 embossed wallpaper, 6 cable trunking, 7 lobby montage
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec3 eye = CAMERA_POSITION_WORLD-world;
	vec2 st = abs(n.y)>.7 ? world.xz : vec2(world.x+world.z,world.y);
	vec3 grain = texture(tile,st*.76).rgb-.5;
	vec3 c = paint;
	if(kind==7){
		c=texture(finish,UV).rgb;
		EMISSION=c*.68;
	} else if(kind==5){
		vec2 relief = vec2(st.x+st.y*.37, st.y-st.x*.48);
		vec2 fibers = texture(tile,relief*vec2(.75,2.25)).rg-.5;
		c *= 1.0 + .32*grain.g + .08*fibers.r + .26*fibers.g;
	} else if(kind==6) {
		c *= .99+.12*grain.g;
	} else if(kind==0 && abs(world.y+8.646)<.04 && world.z< -10.8 && abs(n.y)>.95) {
		vec2 cell=abs(fract((world.xz-vec2(39.32,-12.9))/.6+.5)-.5);
		float seam=smoothstep(.48-fwidth(cell.x)*.36,.495,max(cell.x,cell.y));
		c=vec3(.84,.83,.80)*(.98+grain.g*.4-.23*seam);
		EMISSION=vec3(.51,.51,.5)*c;
	} else if(kind==0){
		c *= 1.0+.26*grain.g+.09*texture(tile,st*.15).r-.045;
		if(world.y> -7.41 && world.y< -4.1 && world.z< -2.66 && world.z> -8.42 && world.x>35.58 && world.x<53.89 && abs(n.x)>.98){
			EMISSION=c*vec3(.18,.207,.248);
		}
		if(world.z< -8.42 && world.y< -8. && world.x>35.8 && world.x<53.65){
			float entry=1.-smoothstep(-10.73,-8.42,world.z);
			EMISSION=c*vec3(.158,.141,.12)*entry;
			// Only the seating bays, stair reveals and side windows receive the extra fill.
			float fill=smoothstep(-14.,-12.9,world.z)*smoothstep(-11.95,-10.62,world.y);
			if(world.z>=-10.74 && world.z< -9.72 && world.x>40.27 && world.x<49.65){
				fill=.65+.35*fill;
				entry=1.;
			}
			EMISSION+=c*vec3(.45,.435,.415)*fill*entry;
		}
		float h = mod(world.y+.05,3.70);
		if(abs(n.y)<.2 && abs(world.z+1.)<1.13) {
			float skirting = 1.-smoothstep(.117,.122,h);
			c = mix(c,vec3(.19,.16,.145),skirting);
			c *= .83+.17*smoothstep(.12,.31,h);
		}
	} else if(kind==2 && abs(world.y+7.4)<.012 && world.z<=.001 && world.x>32.8 && world.x<56.67){
		// Local finish on the original hall floor. Preserve stair openings and UV2.
		vec2 p=world.xz-vec2(44.96,-5.264);
		vec2 hit=p-3.288*eye.xz/max(.1,eye.y)+grain.gb*.058;
		float aa=.024+.012*length(eye);
		vec2 l=max(fixture(hit)-.221,vec2(0.))/aa;
		float lamp=exp(-dot(l,l))*step(0.,hit.y)*step(hit.y,5.264)*step(abs(hit.x),11.86);
		float seam=joints((p-vec2(.0,4.064))/.6,.004);
		float marble=.063*grain.r+.105*grain.g;
		vec3 tile_color=mix(vec3(.946,.911,.844),vec3(.856,.685,.491),insert_tile(p));
		float wall=min(5.264-p.y,abs(p.x)<5.96?p.y:1.);
		float ao=.78+.22*smoothstep(0.,.45,wall);
		vec2 post=max(abs(vec2(abs(p.x)-2.9,p.y-2.47))-.268,vec2(.0));
		ao*=1.-.23*exp(-3.3*length(post));
		tile_color*=ao*(1.+marble-.27*seam);
		// Project broad, soft reflections of the columns and upholstered seats.
		vec2 ray=-eye.xz/max(.1,eye.y);
		float slope=ray.y<0.?min(-.001,ray.y):max(.001,ray.y);
		float rise=(2.47-p.y)/slope;
		float column=1.-smoothstep(.23,.45,abs(abs(p.x+rise*ray.x)-2.9));
		column*=smoothstep(-.05,.1,rise)*(1.-smoothstep(2.9,3.4,rise));
		float back=(.91-p.y)/slope;
		float sofa=(1.-smoothstep(1.76,2.12,abs(p.x+back*ray.x)))*smoothstep(.0,.16,back)*(1.-smoothstep(.61,.88,back));
		tile_color*=vec3(1.)-vec3(.045,.115,.184)*column-.105*sofa;
		c=tile_color*vec3(.39,.4,.42);
		EMISSION=tile_color*vec3(.783,.816,.848)+vec3(.93,.976,1.)*lamp*.28*(1.-.82*seam)*(1.-max(column,sofa));
	} else {
		vec3 tex = texture(finish,UV).rgb;
		c *= tex;
		if(kind==4){
			c = mix(c,paint,.16);
		} else if(abs(n.y)>.8) {
			float grit = grain.g+.32*grain.r;
			float glaze=1.;
			if (kind==1){
				c=mix(c,paint,.64)*.91;
				c*=1.+grit*.26;
			}
			if (kind==2){
				c=mix(c,paint,.13)*1.14;
				c*=1.+grit*.18;
			}
			if (kind==3){
				c = mix(c,vec3(dot(c,vec3(.29,.55,.16))),.39);
				glaze=.44;
			}
			// Intersect the reflected sightline with the ceiling instead of
			// rendering the room a second time. Broaden with distance and wear.
			float depth=length(eye);
			vec2 ray = -eye.xz / max(eye.y,.09);
			vec2 hit = world.xz + 2.84*ray + grain.gb*.13;
			float blur=.06+depth*.019;
			float light=0.;
			if(kind==1) {
				float blue=step(-4.,world.y);
				float pitch=mix(2.535,5.968,blue);
				vec2 d=abs(vec2(mod(hit.x-1.36+pitch*.5,pitch)-pitch*.5,hit.y+1.));
				vec2 size=mix(vec2(.26),vec2(.53,.055),blue);
				vec2 falloff=max(d-size,vec2(0.))/blur;
				light=exp(-dot(falloff,falloff))*mix(.54,.32,blue);
				float side=1.-smoothstep(.08,1.,abs(world.z+1.));
				light+=.14*side*exp(-min(world.x,89.5-world.x)*.12);
				c*=.81+.19*smoothstep(.0,.42,1.-abs(world.z+1.));
			} else if(kind==2){
				vec2 d=abs(mod(hit-vec2(39.32,-12.9)+1.2,vec2(2.4))-1.2);
				vec2 f=max(d-.24,vec2(0.))/blur;
				vec2 outside=max(abs(hit-vec2(44.12,-16.5))-vec2(5.4,4.2),vec2(0.));
				light=.38*exp(-dot(f,f)-dot(outside,outside)*2.);
				light+=.12*smoothstep(.28,.9,ray.y*-1.);
			} else {
				vec2 dir=(transpose(mat3(MODEL_MATRIX))*eye).xz;
				float window=smoothstep(.18,1.4,dir.y);
				light=window*.15;
			}
			EMISSION = vec3(.93,.965,1.)*glaze*(.9+grit)*light*smoothstep(.015,.235,eye.y/depth);
			if(kind==2){
				EMISSION+=c*vec3(.19,.175,.14);
				if(abs(world.y+11.95)<.012 && world.x>35.98 && world.x<53.5){
					float lobby=smoothstep(-19.8,-15.4,world.z);
					float daylight=smoothstep(5.6,8.7,abs(world.x-44.737));
					EMISSION+=lobby*(c*vec3(.43,.52,.61)+vec3(.071,.091,.114));
					EMISSION+=lobby*daylight*vec3(.01,.055,.079);
				}
			}
		}
	}
	ALBEDO = c;
	ROUGHNESS = kind==0 || kind==5 ? .85 : .43;
}
