shader_type canvas_item;

uniform vec4 shadow_color : source_color = vec4(0.035, 0.051, 0.078, 0.48);
uniform float softness = 0.42;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d);
	float a = 1.0 - smoothstep(1.0 - softness, 1.0, r);
	COLOR = vec4(shadow_color.rgb, shadow_color.a * a);
}
