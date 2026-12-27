shader_type canvas_item;
render_mode blend_add;

uniform vec4 rim_color : source_color = vec4(1.0, 0.94, 0.78, 1.0);
uniform float intensity = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05 || intensity <= 0.001) {
		discard;
	}
	// Highlight bright metallic/bevel pixels subtly on playable hover
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float mask = smoothstep(0.18, 0.75, luma);
	COLOR = vec4(rim_color.rgb, mask * intensity * tex.a);
}
