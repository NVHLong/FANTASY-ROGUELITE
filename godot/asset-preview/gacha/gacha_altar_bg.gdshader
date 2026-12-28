shader_type canvas_item;

uniform vec4 sky_top : source_color = vec4(0.035, 0.055, 0.10, 1.0);
uniform vec4 sky_bot : source_color = vec4(0.075, 0.105, 0.165, 1.0);
uniform vec4 glow_col : source_color = vec4(0.95, 0.74, 0.34, 1.0);
uniform float glow_strength = 0.28;

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(sky_top.rgb, sky_bot.rgb, smoothstep(0.0, 1.0, uv.y));

	// Subtle temple sanctuary pillars & pointed gothic arch silhouette in background
	float ax = abs(uv.x - 0.5);
	float pillar_outer = smoothstep(0.36, 0.37, ax) * smoothstep(0.46, 0.45, ax);
	float pillar_inner = smoothstep(0.24, 0.25, ax) * smoothstep(0.285, 0.275, ax) * smoothstep(0.18, 0.24, uv.y);
	float arch_y = 0.18 + ax * ax * 1.45;
	float arch_frame = smoothstep(arch_y + 0.02, arch_y - 0.01, uv.y) * smoothstep(0.48, 0.22, ax);
	float floor_steps = smoothstep(0.76, 0.78, uv.y) * (0.5 + 0.5 * step(0.5, fract(uv.y * 18.0)));
	float temple_mask = clamp(pillar_outer * 0.75 + pillar_inner * 0.45 + arch_frame * 0.65 + floor_steps * 0.25, 0.0, 1.0);
	col = mix(col, vec3(0.02, 0.03, 0.055), temple_mask * 0.65);

	// Warm golden sanctuary glow centered behind summoning circle (0.5, 0.46)
	vec2 d = (uv - vec2(0.5, 0.46)) * vec2(1.0, 1.45);
	float r = length(d);
	float aura = exp(-r * r * 5.2) * glow_strength * (0.92 + 0.08 * sin(TIME * 1.6));
	col += glow_col.rgb * aura;

	// Deep atmospheric edge vignette
	vec2 vd = (uv - vec2(0.5, 0.48)) * vec2(1.15, 1.05);
	float vig = smoothstep(0.38, 0.88, length(vd));
	col *= mix(1.0, 0.38, vig);

	COLOR = vec4(col, 1.0);
}
