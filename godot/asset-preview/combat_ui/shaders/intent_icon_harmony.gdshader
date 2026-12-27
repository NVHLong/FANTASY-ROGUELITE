shader_type canvas_item;

uniform float pixel_grid = 16.0;
uniform vec4 tint_color : source_color = vec4(1.04, 0.98, 0.90, 1.0);
uniform vec4 outline_color : source_color = vec4(0.149, 0.106, 0.102, 1.0);
uniform float outline_px = 1.0;

void fragment() {
	// Snap UV to a crisp chunky pixel grid so the high-res icon matches 5x pixel sprites
	vec2 snapped_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	vec4 col = texture(TEXTURE, snapped_uv);
	if (col.a > 0.35) {
		COLOR = vec4(clamp(col.rgb * tint_color.rgb, 0.0, 1.0), 1.0);
	} else {
		float step_uv = outline_px / pixel_grid;
		float a = 0.0;
		a = max(a, texture(TEXTURE, snapped_uv + vec2(step_uv, 0.0)).a);
		a = max(a, texture(TEXTURE, snapped_uv + vec2(-step_uv, 0.0)).a);
		a = max(a, texture(TEXTURE, snapped_uv + vec2(0.0, step_uv)).a);
		a = max(a, texture(TEXTURE, snapped_uv + vec2(0.0, -step_uv)).a);
		if (a > 0.35) {
			COLOR = outline_color;
		} else {
			discard;
		}
	}
}
