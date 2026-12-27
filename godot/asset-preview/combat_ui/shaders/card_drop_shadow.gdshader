shader_type canvas_item;

uniform vec4 shadow_color : source_color = vec4(0.02, 0.035, 0.06, 0.52);
uniform float softness = 0.14;

void fragment() {
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	vec2 q = max(d - vec2(1.0 - softness), vec2(0.0)) / max(0.001, softness);
	float a = 1.0 - smoothstep(0.0, 1.0, length(q));
	COLOR = vec4(shadow_color.rgb, shadow_color.a * a);
}
