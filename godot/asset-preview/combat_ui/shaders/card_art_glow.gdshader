shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.92, 0.72, 0.34, 0.28);
uniform float radius = 0.56;

void fragment() {
	vec2 d = (UV - vec2(0.5, 0.5)) * vec2(1.0, 1.15);
	float g = exp(-dot(d, d) / max(0.001, radius * radius));
	COLOR = vec4(glow_color.rgb, glow_color.a * g);
}
