shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float strength = 1.0;
uniform sampler2D noise_tile : repeat_enable, filter_linear_mipmap;

void vertex(){
	// Face the player horizontally so the source stays on the equipment.
	vec3 z = normalize(vec3(INV_VIEW_MATRIX[2].x,0.,INV_VIEW_MATRIX[2].z));
	vec3 up = vec3(0.,1.,0.);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(cross(up,z),0.),vec4(up,0.),vec4(z,0.),MODEL_MATRIX[3]);
}
float noise_at(vec2 p){
	return clamp((textureLod(noise_tile,p,3.6).g-.5)*18.,-1.,1.);
}
void fragment(){
	float h = (1.-UV.y)/max(.02,strength);
	float t = TIME;
	float x = UV.x-.5;
	vec2 p = vec2(x*1.6,h*.47-t*.39);
	float drift = noise_at(p*.35+vec2(.32,.72));
	float eddy = noise_at(p*.95+drift*.046);
	float detail = noise_at(p*1.25+vec2(eddy*.05,-t*.1));
	float r = abs(x + .13*drift*(h+.23)+.024*eddy);
	float fuel = .67 - 2.55*r - .92*h + .42*eddy + .17*detail + .21*drift;
	float edge = smoothstep(0.,.14,h+.065*eddy)*(1.-smoothstep(.39,.50,abs(x)))*(1.-smoothstep(.64,.99,h));
	float heat = smoothstep(-.07,.73,fuel);
	vec3 color = mix(vec3(.86,.10,.014),vec3(1.75,.47,.038),smoothstep(.04,.53,heat));
	color = mix(color,vec3(1.8,1.,.45),smoothstep(.53,.98,heat));
	float glow=.33*exp(-14.*x*x-4.*(h-.28)*(h-.28));
	ALBEDO = color;
	ALPHA = edge*strength*clamp(glow+smoothstep(-.03,.27,fuel),0.,1.);
}
