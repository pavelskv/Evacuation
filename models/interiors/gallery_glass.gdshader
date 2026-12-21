shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	if(COLOR.a>.75){
		vec2 d=max(abs(2.*UV-1.)-vec2(.43,.42),vec2(0.));
		ALBEDO=vec3(.047,.035,.027);
		ALPHA=(1.-smoothstep(.0,.58,length(d)))*COLOR.r;
	}else{
		vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		ALBEDO=vec3(.68,.78,.83)+.15*r.y;
		ALPHA=.078+.18*pow(1.-abs(dot(NORMAL,VIEW)),4.)+.13*pow(abs(r.y),8.);
	}
}
