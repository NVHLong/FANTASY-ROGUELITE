shader_type canvas_item;

uniform vec4 color_top : source_color = vec4(0.086, 0.129, 0.188, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.114, 0.165, 0.227, 1.0);
uniform vec4 glow_color : source_color = vec4(0.92, 0.72, 0.34, 1.0);
uniform vec2 glow_center = vec2(0.50, 0.48);
uniform float glow_radius = 0.25;
uniform float glow_strength = 0.28;
uniform float weave_density = 18.0;
uniform float weave_strength = 0.045;

void fragment() {
	vec2 uv = UV;
	// Base vertical slate-navy gradient with gentle vignette
	vec3 col = mix(color_top.rgb, color_bottom.rgb, smoothstep(0.0, 1.0, uv.y));
	float vig = smoothstep(0.92, 0.18, length((uv - vec2(0.5, 0.5)) * vec2(1.15, 1.0)));
	col *= mix(0.76, 1.04, vig);

	// Low-contrast 2:1 isometric diamond weave
	vec2 p = uv * vec2(weave_density, weave_density * 2.0);
	float d1 = abs(fract(p.x + p.y) - 0.5);
	float d2 = abs(fract(p.x - p.y) - 0.5);
	float line = max(smoothstep(0.455, 0.495, d1), smoothstep(0.455, 0.495, d2));
	col += vec3(0.45, 0.56, 0.68) * line * weave_strength;

	// Warm amber-gold radial aura behind hero
	vec2 gp = (uv - glow_center) * vec2(1.0, 1.32);
	float g = exp(-dot(gp, gp) / max(0.001, glow_radius * glow_radius));
	col += glow_color.rgb * g * glow_strength;

	COLOR = vec4(col, 1.0);
}
