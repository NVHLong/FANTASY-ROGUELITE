shader_type canvas_item;

uniform float period : hint_range(0.2, 8.0) = 1.8;
uniform float phase_offset = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.22;
uniform bool amber_core = true;
uniform bool cyan_runes = true;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec3 c = pixel.rgb;
	// Select saturated highlights before tinting. Ignore moss, stone and outline.
	bool amber = amber_core && c.r > 0.78 && c.g > 0.32
		&& c.g > c.b + 0.25 && c.r > c.b + 0.38 && c.r >= c.g;
	bool cyan = cyan_runes && c.b > 0.68 && c.g > 0.57
		&& min(c.g, c.b) > c.r + 0.26;
	if (amber || cyan) {
		float pulse = 0.5 - 0.5 * cos(TAU * TIME / max(period, 0.01) + phase_offset);
		c = mix(c, vec3(1.0), intensity * pulse);
	}
	COLOR = vec4(mix(c * tint.rgb, vec3(1.0), clamp(flash_amount, 0.0, 1.0)), pixel.a * tint.a);
}
