shader_type canvas_item;
render_mode blend_add;

uniform vec2 tilt = vec2(0.0, 0.0);
uniform float intensity = 0.16;
uniform float band_width = 0.16;
uniform vec4 warm_color : source_color = vec4(1.0, 0.88, 0.62, 1.0);
uniform vec4 cyan_color : source_color = vec4(0.48, 0.90, 1.0, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}
	// Diagonal sweep driven by tilt vector
	float sweep_pos = 0.48 + tilt.x * 0.46 + tilt.y * 0.24;
	float diag = UV.x * 0.72 + UV.y * 0.48;
	float dist = abs(diag - sweep_pos);
	float band = smoothstep(band_width, 0.0, dist);
	// Secondary thinner glint line
	float glint = smoothstep(band_width * 0.35, 0.0, abs(diag - (sweep_pos + 0.08)));

	// Emphasize top crystal crest & bright brass bevels
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float crest_boost = smoothstep(0.18, 0.02, length((UV - vec2(0.5, 0.06)) * vec2(1.4, 1.0))) * 0.55;
	vec3 tint = mix(warm_color.rgb, cyan_color.rgb, clamp(UV.x * 0.55 + crest_boost, 0.0, 1.0));
	float alpha = (band * 0.75 + glint * 0.55 + crest_boost * 0.35) * intensity * smoothstep(0.15, 0.75, luma) * tex.a;
	COLOR = vec4(tint, clamp(alpha, 0.0, 0.32));
}
