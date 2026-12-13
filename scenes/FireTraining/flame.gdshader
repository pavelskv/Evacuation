shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
uniform float strength = 1.0;
void fragment(){
	float y = (1.0-UV.y)/max(0.02,strength);
	float x = UV.x*2.0-1.0;
	float t = TIME*6.0;
	float swirl = sin(x*13.0 + t-y*8.0)*0.09 + sin(x*26.0-t*1.7+y*9.0)*0.06;
	float heat = 0.91-abs(x+y*sin(t-y*4.0)*0.17)*1.32-y*1.15+swirl;
	ALBEDO = mix(vec3(1.0,0.12,0.015), vec3(1.0,0.94,0.43),smoothstep(0.05,0.72,heat));
	ALPHA = smoothstep(0.0,0.16,heat)*smoothstep(0.0,0.05,y)*strength*smoothstep(0.0,0.12,UV.y);
}

