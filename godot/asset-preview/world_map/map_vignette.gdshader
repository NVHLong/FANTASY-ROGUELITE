shader_type canvas_item;

uniform vec4 edge_color : source_color = vec4(0.082, 0.067, 0.055, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	vec2 uv = UV;
	// Soft commander-table vignette darkening 4 edges without tinting the central parchment
	float dx = max(0.0, abs(uv.x - 0.5) - 0.34) / 0.16;
	float dy = max(0.0, abs(uv.y - 0.5) - 0.39) / 0.11;
	float edge = clamp(length(vec2(dx, dy)), 0.0, 1.0);
	float alpha = smoothstep(0.0, 1.0, edge) * vignette_strength;
	COLOR = vec4(edge_color.rgb, alpha);
}
