shader_type canvas_item;

// License: CC0
// Author: Ultipuk, https://ultipuk.xyz
// Link: https://godotshaders.com/shader/smoke-or-fog

// Based on "Wind of change" shader by FatumR
// Link: https://www.shadertoy.com/view/ldBSDd

uniform int octaves: hint_range(0, 16) = 8;

uniform sampler2D color_gradient: hint_default_white;

uniform float speed_1: hint_range(0.0, 4.0) = 0.4;
uniform float speed_2: hint_range(0.0, 4.0) = 0.15;

uniform float smoke_persistance: hint_range(0.0, 8.0) = 2.5;
uniform float smoke_amplitude: hint_range(0.0, 4.0) = 0.55;
uniform float smoke_starting_offset: hint_range(0.0, 2.0) = 0.02;

// A periodic table replaces four trigonometric hashes per octave.
// Interpolate at texel centres with the original smoothstep weights.
uniform sampler2D noise_table : repeat_enable, filter_linear;
uniform float density = 0.0;

float value_noise_simple(vec2 p) {
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return texture(noise_table, (floor(p) + f + 0.5) / 128.0).r;
}

float fractal_noise(vec2 vl) {
	float persistance = smoke_persistance;
	float amplitude = smoke_amplitude;
	float result = smoke_starting_offset;
	vec2 p = vl;
	
	for (int i = 0; i < octaves; i++) {
		result += amplitude * value_noise_simple(p);
		amplitude /= persistance;
		p *= persistance;
	}
	
	return result;
}

float complex_fbm(vec2 p) {
	float slow = TIME * speed_1;
	float fast = TIME * speed_2;
	vec2 offset_1 = vec2(slow, 0.0); // Main front
	vec2 offset_2 = vec2(sin(fast) * 0.1, 0.0); // Sub fronts
	
	return fractal_noise(
		p + offset_1 + fractal_noise(
			p + fractal_noise(
				p + 2.0 * fractal_noise(
					p - offset_2
				)
			)
		)
	);
}

void fragment() {
	float fbm = complex_fbm(UV);
	COLOR = texture(color_gradient, vec2(fbm));
	COLOR.a *= density;
}
