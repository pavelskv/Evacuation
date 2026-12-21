shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 p = abs(2.*UV-1.);
	float d = length(max(p-vec2(.33,.35),vec2(0.)));
	ALBEDO = vec3(.052,.034,.022);
	ALPHA = (1.-smoothstep(0.,.64,d))*COLOR.a;
}
