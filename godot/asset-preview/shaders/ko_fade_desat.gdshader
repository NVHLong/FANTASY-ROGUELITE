shader_type canvas_item;

uniform float desat_amount : hint_range(0.0, 1.0) = 0.65;
uniform float fade_alpha : hint_range(0.0, 1.0) = 0.85;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 c = COLOR;
    float gray = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    vec3 faded = mix(c.rgb, vec3(gray), desat_amount);
    COLOR = vec4(mix(faded, vec3(1.0), flash_amount), c.a * fade_alpha);
}
