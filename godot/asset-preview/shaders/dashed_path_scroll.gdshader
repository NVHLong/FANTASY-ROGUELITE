shader_type canvas_item;
uniform vec4 dash_color : source_color = vec4(1.0, 0.83, 0.37, 1.0);
uniform float dash_count : hint_range(1.0, 256.0) = 32.0;
uniform float gap_ratio : hint_range(0.0, 1.0) = 0.45;
uniform float scroll_speed = 0.9;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.45;

void fragment() {
    float x = abs(fract(UV.x * dash_count - TIME * scroll_speed) - 0.5) * 2.0;
    float y = abs(UV.y * 2.0 - 1.0);
    float solid = 1.0 - step(1.0 - gap_ratio, x);
    float core = 1.0 - smoothstep(0.30, 0.52, y);
    float halo = (1.0 - smoothstep(0.0, 1.0, y)) * glow_strength;
    vec3 rgb = mix(dash_color.rgb, vec3(1.0), glow_strength * core);
    COLOR *= vec4(rgb, dash_color.a * solid * max(core, halo));
}
