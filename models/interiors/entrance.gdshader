shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 p;

void vertex(){
	p=VERTEX;
}

void fragment(){
	int kind=int(COLOR.a*10.+.5);
	vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float occlusion=.73+.27*smoothstep(0.,.52,p.y);
	vec2 st=vec2(p.x+p.z,-p.y);
	float fleck=texture(grain,st*2.1).g-.5;
	vec3 c=COLOR.rgb*(.86+.11*n.y-.058*n.z+.043*n.x+.13*fleck)*occlusion;
	if(kind==1){
		vec2 uv=abs(mod(st/vec2(2.,1.28),2.)-1.);
		c=texture(atlas,(vec2(1032.,536.)+uv*vec2(640.,480.))/vec2(2048.,1024.)).rgb*occlusion*.89;
	}else if(kind==2){
		c=texture(atlas,UV).rgb;
	}else if(kind==3){
		float sky=smoothstep(-.23,.09,ray.y);
		c=COLOR.rgb*(.32+.52*sky+.29*pow(abs(ray.x),10.))+.62*pow(abs(ray.z),14.)+.41*pow(abs(ray.y),25.);
	}else if(kind==4){
		float shine=pow(max(0.,ray.y),5.);
		c=COLOR.rgb*(.64+.42*n.y-.09*n.z+.22*fleck)+vec3(.12,.133,.142)*(shine+.8*edge);
		c*=.78+.22*smoothstep(.15,.7,p.y);
		c+=.05*pow(max(.0,ray.y),2.);
	}else if(kind==9){
		// Backlit linen. Physical gaps between the strips let the view change on approach.
		float side=smoothstep(.01,.125,UV.x)*(1.-smoothstep(.91,1.,UV.x));
		float day=smoothstep(.54,1.21,p.y)*(1.-smoothstep(2.63,3.14,p.y));
		float hem=1.-smoothstep(.012,.014,1.-UV.y);
		float light=.718+.155*day+.089*(UV.x-.5)+.069*side+.14*fleck-.067*hem;
		light+=.017*sin(194.*UV.x)*(1.-smoothstep(.002,.012,fwidth(UV.x)));
		light*=.89+.11*smoothstep(.0,.38,p.y);
		c=mix(vec3(.998,.965,.899),vec3(.979,.993,1.),day)*light;
	}else if(kind==10){
		// No viewport textures. Project the floor pattern into the idle kiosk glass.
		float t=p.y/max(-ray.y,.001);
		vec2 hit=(p.xz+t*ray.xz)/.6;
		vec2 cell=abs(fract(hit)-.5);
		float brown=mod(floor(hit.x),2.)*mod(floor(hit.y),2.);
		vec3 tile=mix(vec3(.86,.795,.68),vec3(.61,.423,.28),brown);
		tile*=1.-.2*smoothstep(.487,.499,max(cell.x,cell.y));
		float floor_view=1.-smoothstep(3.8,6.5,t);
		c=vec3(.047,.046,.058)+COLOR.r*tile*floor_view*.32+edge*.12+.033*UV.y;
	}
	ALBEDO=c;
}
