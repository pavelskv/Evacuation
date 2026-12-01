shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	float dist = length(UV - vec2(0.5));
	float edge = smoothstep(0.3, 0.7, dist);

	float mask = mix(edge, 1.0, intensity);

	COLOR = vec4(vignette_color.rgb, mask * intensity);
}