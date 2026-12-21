shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, blend_mix, shadows_disabled;

uniform int sample_count : hint_range(12,64) = 64;
uniform sampler3D turbulence : repeat_enable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 eye;
varying vec3 surface;

void vertex() {
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.,0.,0.,1.)).xyz;
	surface = VERTEX;
}

// In doorway space, z=0 is the corridor side of the frame. The hot gas
// flows out below the lintel, rises and spreads under the ceiling.
vec4 sample_plume(vec3 p, float time) {
	float z = max(p.z,0.);
	float rise = smoothstep(0.06,1.23,z);
	float top = 2.02 + smoothstep(-0.04,0.98,z)*1.32;
	float width = 0.445 + 0.45*z + 0.78*smoothstep(2.12,3.24,p.y);
	float border = (1.-smoothstep(width-0.1-z*0.45,width,abs(p.x)))
		* (1.-smoothstep(top-0.08,top,p.y))
		* smoothstep(0.34,0.96,p.y) * smoothstep(-1.04,-0.6,p.z)
		* (1.-smoothstep(1.1,1.91,z));
	if (border < 0.002) return vec4(0.);

	// Shear eddies around the upper edge of the doorway.
	vec3 q = vec3(p.x, p.y - 0.4*rise, p.z);
	q.yz -= vec2(0.88,0.74)*time;
	float curl = texture(turbulence,q*0.35).r-0.5;
	float wave = texture(turbulence,q.zxy*0.43 + vec3(0.17,0.5,time*0.09)).r-0.5;
	q += vec3(wave,curl,wave*0.67)*0.4;
	float billow = texture(turbulence,q*vec3(0.57,0.32,0.49)).r - 0.5;
	float detail = texture(turbulence,q*1.42+vec3(0.,0.,time*0.23)).r - 0.5;
	float n = 0.78*billow + 0.34*detail + curl*0.38;
	float axis = 1.55 + 1.04*rise + 0.45*curl;
	float core = 1.-abs(p.x+wave*0.46)/(0.52+z*0.19);
	float pulse = 0.065*sin(time*4.2-z*3.8) + 0.04*sin(time*7.1+p.x*6.);
	float heat = 0.19 + 0.23*core + 1.48*n + pulse - 0.46*z
		- abs(p.y-axis)*(0.57+z*0.21) - 0.20*min(p.z,0.);
	float burning = smoothstep(-0.09,0.20,heat)*(1.-smoothstep(0.72,1.32,z));
	vec3 fire = mix(vec3(0.98,0.047,0.002),vec3(1.25,0.32,0.008),smoothstep(-0.04,0.21,heat));
	fire = mix(fire,vec3(1.25,1.03,0.64),smoothstep(0.105,0.47,heat));
	float soot = smoothstep(1.72,2.57,p.y+n+0.23*core) * smoothstep(-0.26,0.18,n+0.13*core+0.09*smoothstep(2.4,3.2,p.y));
	vec3 smoke = mix(vec3(0.075,0.067,0.061),vec3(0.50,0.145,0.033),smoothstep(-0.46,0.1,heat));
	float density = border*(burning*6.4+soot*3.0);
	return vec4(mix(smoke,fire,burning),density);
}

void fragment() {
	vec3 half_box = vec3(2.15,1.7,1.5);
	vec3 ray = normalize(surface-eye);
	vec3 t0 = (-half_box-eye)/(ray+vec3(0.000001));
	vec3 t1 = (half_box-eye)/(ray+vec3(0.000001));
	vec3 enter = min(t0,t1);
	float near_t = max(0.,max(enter.x,max(enter.y,enter.z)));
	float depth = texture(scene_depth,SCREEN_UV).x;
	vec4 world = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,depth),1.);
	float far_t = min(length(surface-eye), length(world.xyz/world.w)/length(mat3(VIEW_MATRIX*MODEL_MATRIX)*ray));
	if (far_t <= near_t) discard;
	// A fixed sampling interval keeps the noise stable across door-frame depth discontinuities.
	float stride = max(0.065, (length(surface-eye)-near_t)/float(sample_count));
	float jitter = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.06711,0.00584))));
	vec4 accum = vec4(0.);
	for (int i=0; i<sample_count; i++) {
		float t = near_t+stride*float(i);
		if (t>=far_t) break;
		float step_len = min(stride,far_t-t);
		vec3 p = eye+ray*(t+step_len*(0.4+jitter*0.2))+vec3(0.,1.7,0.43);
		vec4 volume = sample_plume(p,TIME);
		float a = (1.-accum.a)*(1.-exp(-volume.a*step_len));
		accum += vec4(volume.rgb,1.)*a;
		if (accum.a>0.985) break;
	}
	ALBEDO = accum.rgb/max(0.001,accum.a);
	ALPHA = accum.a;
}
