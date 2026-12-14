shader_type spatial;
render_mode unshaded;
uniform bool infill = false;

void fragment() {
	// The stairwells have baked lighting. Approximate the highlights from the
	// pale ceiling, warm tiles and narrow window without another lightmap.
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 r = normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL));
	float window = smoothstep(0.73,0.95,-r.z) * (1.0-smoothstep(0.28,0.72,abs(r.y)));
	float ceiling = smoothstep(-0.05,0.6,r.y);
	float strip = 1.0-smoothstep(0.01,0.12,abs(r.y-0.42));
	float edge = pow(1.0-max(0.,dot(NORMAL, VIEW)),3.);
	if (infill) {
		// Fine vertical fluting on the bronze panels, filtered in the distance.
		float phase = UV.x * 129.0;
		float contrast = 1.0-smoothstep(0.17,0.68,fwidth(phase));
		float rib = sin(phase*6.2831853)*contrast;
		float rim = smoothstep(0.0,0.035,min(UV.y,1.0-UV.y));
		vec3 bronze = mix(vec3(.157,.132,.108),vec3(.385,.317,.255),0.52+.33*rib+.15*n.y);
		ALBEDO = bronze*(.76+.24*rim) + vec3(.09,.088,.084)*(edge+window+.25*ceiling);
	} else {
		vec3 steel = mix(vec3(.34,.307,.27),vec3(.71,.723,.74),ceiling);
		float upright = 1.0 - smoothstep(.04,.3,abs(n.y));
		float streak = 1.0-smoothstep(.02,.28,abs(r.x-.35));
		float glint = 1.0-smoothstep(.01,.18,abs(r.z-.41));
		steel *= .52+.48*smoothstep(.02,.28,abs(r.y+.12));
		steel += vec3(.24,.275,.309)*(strip+.9*window+.38*edge);
		steel += vec3(.48,.5,.505) * upright*(.95*streak+.68*glint+.22*edge);
		ALBEDO = steel*(.89+.11*n.y);
	}
}
