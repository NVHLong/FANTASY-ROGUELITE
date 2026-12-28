shader_type canvas_item;
uniform vec2 light_dir = vec2(0.5, 1.0);
uniform float flicker_speed : hint_range(0.0, 20.0) = 7.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.49, 0.13, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.65;
uniform bool pixel_snap = true;
varying vec4 tint;

void vertex() {
    tint = COLOR;
}

void fragment() {
    vec2 px = TEXTURE_PIXEL_SIZE;
    vec2 p = pixel_snap ? (floor(UV / px) + 0.5) * px : UV;
    vec4 c = texture(TEXTURE, p);
    vec2 dir = light_dir / max(length(light_dir), 0.0001);
    vec2 step_uv = sign(dir) * px;
    vec2 qx = p + vec2(step_uv.x, 0.0);
    vec2 qy = p + vec2(0.0, step_uv.y);
    vec2 q = p + 2.0 * step_uv;
    float ax = texture(TEXTURE, qx).a * step(0.0, qx.x) * (1.0 - step(1.0, qx.x));
    float ay = texture(TEXTURE, qy).a * step(0.0, qy.y) * (1.0 - step(1.0, qy.y));
    float edge = min(1.0, dot(vec2(1.0 - ax, 1.0 - ay), abs(dir)));
    float inner = 1.0 - texture(TEXTURE, q).a;
    float t = TIME * flicker_speed;
    float pulse = 0.8 + 0.13 * sin(t) + 0.07 * sin(2.37 * t);
    float mask = smoothstep(0.13, 0.31, max(c.r, max(c.g, c.b)));
    float amount = max(edge, inner * 0.6) * mask * rim_strength * rim_color.a * pulse;
    COLOR = vec4(mix(c.rgb, max(c.rgb, rim_color.rgb), amount), c.a) * tint;
}

