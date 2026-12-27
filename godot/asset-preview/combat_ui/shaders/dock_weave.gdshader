shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.082, 0.118, 0.176, 1.0);
uniform float weave_density = 24.0;

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(base_color.rgb * 1.15, base_color.rgb * 0.82, uv.y);
	vec2 p = uv * vec2(weave_density, weave_density * 0.55);
	float d1 = abs(fract(p.x + p.y) - 0.5);
	float d2 = abs(fract(p.x - p.y) - 0.5);
	float line = max(smoothstep(0.46, 0.495, d1), smoothstep(0.46, 0.495, d2));
	col += vec3(0.18, 0.25, 0.34) * line * 0.16;
	// Subtle top brass lip highlight
	float lip = smoothstep(0.012, 0.0, uv.y);
	col = mix(col, vec3(0.80, 0.64, 0.40), lip * 0.55);
	COLOR = vec4(col, 1.0);
}
