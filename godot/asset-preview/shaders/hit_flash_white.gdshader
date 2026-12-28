shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// COLOR already includes the sprite sample and inherited modulation.
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), clamp(flash_amount, 0.0, 1.0));
}
