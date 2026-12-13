shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
uniform sampler2D twigs : source_color,filter_linear_mipmap,repeat_disable;
void fragment(){
	vec4 blade=texture(twigs,UV);
	ALBEDO=COLOR.rgb*(.51+blade.r*.48);
	ALPHA=blade.a;
	ALPHA_SCISSOR_THRESHOLD=.28;
}
