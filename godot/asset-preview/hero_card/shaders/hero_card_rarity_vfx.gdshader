shader_type canvas_item;
render_mode blend_add;

// 0 = SSR (Aurelia Astral Vanguard), 1 = SR (Veyra Solstice Oracle), 2 = R (Cael Frostcrow Hunter)
uniform int rarity_mode = 0;
uniform vec2 tilt = vec2(0.0, 0.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 center = vec2(0.5, 0.43) + tilt * vec2(0.055, 0.040);
	vec2 d = (uv - center) * vec2(1.0, 1.32);
	float r = length(d);
	float ang = atan(d.y, d.x);
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (rarity_mode == 0) {
		// SSR: Radiant slow-rotating golden radial god-rays + warm sunburst corona + sword-tip cyan spark (#78E3F2)
		float rays = sin(ang * 10.0 + TIME * 0.45) * 0.5 + 0.5;
		float rays2 = sin(ang * 16.0 - TIME * 0.30) * 0.5 + 0.5;
		float rays3 = pow(sin(ang * 6.0 + TIME * 0.20) * 0.5 + 0.5, 2.0);
		float ray_mask = (rays * 0.50 + rays2 * 0.25 + rays3 * 0.45) * smoothstep(0.98, 0.04, r) * smoothstep(0.01, 0.12, r);
		col += vec3(1.0, 0.84, 0.38) * ray_mask * 0.64;

		// Rich golden inner corona behind Aurelia
		float corona = exp(-r * r * 7.5) * (0.50 + 0.08 * sin(TIME * 2.4));
		col += vec3(1.0, 0.87, 0.48) * corona;

		// Subtle golden rim sheen + tilt-reactive foil sweep inside the SSR window
		float ssr_rim = smoothstep(0.32, 0.52, max(abs(uv.x - 0.5), abs(uv.y - 0.5))) * 0.22;
		float ssr_sweep = smoothstep(0.20, 0.0, abs((uv.x * 0.72 + uv.y * 0.48) - (0.48 + tilt.x * 0.34 + tilt.y * 0.18)));
		col += vec3(1.0, 0.86, 0.42) * (ssr_rim + ssr_sweep * (0.08 + 0.16 * length(tilt)));

		// Periodic cyan lightning spark at sword tip (~0.71, 0.40)
		vec2 tip_d = (uv - vec2(0.71, 0.40)) * vec2(1.0, 1.32);
		float tip_r = length(tip_d);
		float pulse = pow(max(0.0, sin(TIME * 5.2) * 0.5 + 0.5), 4.0);
		float cross_star = (exp(-abs(tip_d.x) * 48.0) * exp(-abs(tip_d.y) * 14.0) +
			exp(-abs(tip_d.y) * 48.0) * exp(-abs(tip_d.x) * 14.0)) * smoothstep(0.18, 0.0, tip_r);
		float tip_core = exp(-tip_r * tip_r * 340.0);
		col += vec3(0.471, 0.890, 0.949) * (cross_star * 1.05 + tip_core * 1.2) * (0.40 + 0.60 * pulse);
		alpha = clamp(max(max(col.r, col.g), col.b), 0.0, 0.95);
	} else if (rarity_mode == 1) {
		// SR: Counter-rotating eclipse halo + warm lotus lantern glow + periodic expanding ripple waves
		float ring = exp(-pow((r - 0.21) * 26.0, 2.0));
		float arc = smoothstep(0.2, 0.9, sin(ang * 3.0 - TIME * 0.95) * 0.5 + 0.5);
		col += mix(vec3(0.24, 0.84, 0.66), vec3(0.98, 0.72, 0.30), arc) * ring * 0.44;

		// Periodic expanding circular pulse wave
		float wave_r = fract(TIME * 0.34) * 0.68;
		float wave = exp(-pow((r - wave_r) * 32.0, 2.0)) * (1.0 - wave_r / 0.68);
		col += vec3(0.42, 0.94, 0.76) * wave * 0.34;

		// Warm amber lotus lantern pulse (~0.71, 0.35) + tilt-reactive jade sheen
		vec2 lan_d = (uv - vec2(0.70, 0.34)) * vec2(1.0, 1.32);
		float lan = exp(-dot(lan_d, lan_d) * 75.0) * (0.45 + 0.18 * sin(TIME * 3.4));
		float sr_sweep = smoothstep(0.20, 0.0, abs((uv.x * 0.72 + uv.y * 0.48) - (0.48 + tilt.x * 0.32 + tilt.y * 0.18)));
		col += vec3(1.0, 0.74, 0.28) * lan + vec3(0.42, 0.94, 0.76) * sr_sweep * (0.06 + 0.14 * length(tilt));
		alpha = clamp(max(max(col.r, col.g), col.b), 0.0, 0.82);
	} else {
		// R: Restrained drifting cold mist + subtle diagonal silver top-left sheen + icy tilt rim
		float mist1 = sin(uv.x * 7.5 + TIME * 0.55 + sin(uv.y * 4.0) * 0.7) * 0.5 + 0.5;
		float mist2 = sin(uv.x * 12.0 - TIME * 0.38 + uv.y * 5.0) * 0.5 + 0.5;
		float mist_band = smoothstep(0.15, 0.85, uv.y) * smoothstep(0.98, 0.55, uv.y);
		col += vec3(0.56, 0.82, 0.96) * (mist1 * 0.6 + mist2 * 0.4) * mist_band * 0.14;

		// Restrained diagonal top-left silver sheen
		float diag = abs((uv.x * 0.75 + uv.y * 0.55) - (0.36 + tilt.x * 0.22));
		float sheen = smoothstep(0.18, 0.0, diag) * 0.12;
		col += vec3(0.84, 0.93, 1.0) * sheen;

		// Subtle icy edge rim reacting to tilt
		float edge = smoothstep(0.32, 0.52, max(abs(uv.x - 0.5), abs(uv.y - 0.5)));
		col += vec3(0.52, 0.86, 1.0) * edge * (0.06 + 0.16 * length(tilt));
		alpha = clamp(max(max(col.r, col.g), col.b), 0.0, 0.55);
	}

	COLOR = vec4(col, alpha);
}
