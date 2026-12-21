shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 axis;
varying vec3 tint;
void vertex(){
	local = VERTEX;
	axis = NORMAL;
	tint = COLOR.rgb;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	vec3 base = tint;
	// The white patch at (.996,.992) marks solid faces, including the wood.
	if(UV.x<.37 || UV.y<.63) {
		vec2 b = texture(relief, UV).rg * 2.0 - 1.0;
		n = normalize(n + (TANGENT*b.x + BINORMAL*b.y)*.82);
		vec3 patch_color = texture(atlas, UV).rgb;
		base *= (UV.x>.18 && UV.y>.63) ? .92 + patch_color*.55 : patch_color;
	} else if (UV.x<.991 || UV.y<.985) {
		base *= texture(atlas,UV).rgb;
	}
	bool timber = tint.r > tint.b * 1.31;
	vec3 a = abs(axis);
	vec2 st = a.y>.65 ? local.zx : (a.x>.65 ? local.yz : local.yx);
	vec3 tex = texture(grain, st * (timber ? vec2(.77,1.83) : vec2(3.1))).rgb;
	if(timber){
		base *= .99 + (tex.r-.5)*1.08;
	} else {
		base *= .985 + (tex.g-.5)*.46;
	}
	vec3 up = normalize(mat3(INV_VIEW_MATRIX)*n);
	float light = .65 + .31*max(up.y,0.) + .16*dot(up,normalize(vec3(.6,.64,-.65)));
	float edge = pow(1.-abs(dot(VIEW,n)),4.);
	vec3 r = reflect(-VIEW,n);
	vec3 rw = mat3(INV_VIEW_MATRIX)*r;
	float spec = smoothstep(.84,.99,rw.y)*.085 + smoothstep(.82,.98,abs(rw.z))*.048;
	vec3 lit = base*light + (spec+edge*.072)*vec3(.86,.93,1.);
	if(UV.x>.37 && UV.x<.81 && UV.y>.63) {
		// Bounce from the light wall on the printed sheets.
		lit = texture(atlas,UV).rgb * .97;
	} else if(UV.x>.81 && UV.x<.989 && UV.y>.63) {
		lit = base * 1.18;
	} else if(tint.b>.56 && tint.b<.93 && tint.g>.57 && abs(axis.z)>.94) {
		lit += .18*base;
	}
	if(UV.x>.991 && UV.y>.985) {
		if(UV.x<.9945) {
			// Thin, backlit cloth. The side folds remain darker.
			lit += vec3(.23,.25,.26)*(.38+.62*abs(axis.z));
		} else if(UV.y<.989) {
			// Frosted glass with a soft, view-dependent highlight.
			float band = smoothstep(-.25,.13,rw.y);
			vec3 reflected = mix(vec3(.22,.28,.31),vec3(.71,.74,.68),band);
			reflected += vec3(.18,.22,.24)*smoothstep(.55,1.,abs(rw.z));
			lit = reflected * (.78+.2*abs(axis.z)) + spec;
		}
	}
	if(tint.b>0.97 && tint.r<0.6) lit=tint;
	if(tint.r>.99 && tint.b>.91 && tint.b<.97) lit=vec3(1.35,1.34,1.3);
	NORMAL=n;
	ALBEDO=base*.38;
	ROUGHNESS=timber?.44:.53;
	SPECULAR=.28;
	EMISSION=lit*.84;
	if(tint.b>.97 || (tint.r>.99 && tint.b>.91)) { EMISSION=lit; ALBEDO=vec3(0.); }
}
