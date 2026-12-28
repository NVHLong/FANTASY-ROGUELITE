shader_type canvas_item;

// 1 = Sporecap Grove (damp brown-moss forest floor), 2 = Ashen Ruins (cool ash-slate stone)
uniform int biome_mode = 1;
uniform float pixel_size = 5.0;
varying vec2 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Snap sampling to integer 5x logical pixel grid for zero mixels
	vec2 px = floor(world_pos / pixel_size);
	// Isometric 2:1 coordinate for subtle stone/earth grain
	vec2 iso = vec2(px.x * 0.5 + px.y, px.y - px.x * 0.5);
	float n1 = value_noise(px * 0.075);
	float n2 = value_noise(px * 0.22 + vec2(11.3, 4.7));
	float speck = hash21(px);

	// Soft vignette fade near the outer edges of the courtyard plaza so borders feather softly
	vec2 c = (world_pos - vec2(540.0, 1110.0)) / vec2(430.0, 275.0);
	float feather = 1.0 - smoothstep(0.76, 1.06, length(c));

	vec3 col;
	float alpha;
	if (biome_mode == 1) {
		// Sporecap Grove: damp warm brown soil mottled with soft sage-moss patches
		vec3 soil_dark = vec3(0.30, 0.25, 0.19);
		vec3 soil_mid  = vec3(0.39, 0.33, 0.25);
		vec3 moss_soft = vec3(0.37, 0.44, 0.27);
		vec3 moss_hi   = vec3(0.46, 0.52, 0.32);
		col = mix(soil_dark, soil_mid, smoothstep(0.25, 0.75, n1));
		float moss_mask = smoothstep(0.48, 0.76, n1 * 0.65 + n2 * 0.35);
		col = mix(col, mix(moss_soft, moss_hi, step(0.62, n2)), moss_mask * 0.85);
		// Occasional tiny pale stone/spore pebble
		if (speck > 0.965) {
			col = mix(col, vec3(0.55, 0.57, 0.44), 0.55);
		}
		alpha = 0.82 * (0.55 + 0.45 * feather);
	} else {
		// Ashen Ruins: cool weathered slate stone + subtle pale ash drifts + isometric stone cracks
		vec3 slate_dark = vec3(0.28, 0.28, 0.32);
		vec3 slate_mid  = vec3(0.37, 0.37, 0.41);
		vec3 ash_pale   = vec3(0.50, 0.49, 0.53);
		col = mix(slate_dark, slate_mid, smoothstep(0.22, 0.78, n1));
		float ash_mask = smoothstep(0.54, 0.82, n1 * 0.6 + n2 * 0.4);
		col = mix(col, ash_pale, ash_mask * 0.65);
		// Subtle 2:1 weathered paving seam
		vec2 seam = abs(fract(iso / 14.0) - 0.5);
		float crack = 1.0 - smoothstep(0.0, 0.06, min(seam.x, seam.y));
		col *= (1.0 - 0.16 * crack * step(0.35, n2));
		if (speck > 0.97) {
			col = mix(col, vec3(0.62, 0.61, 0.65), 0.50);
		}
		alpha = 0.85 * (0.55 + 0.45 * feather);
	}
	COLOR = vec4(col, alpha);
}
