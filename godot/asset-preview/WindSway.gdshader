shader_type canvas_item;
uniform float phase;
varying vec4 tint;
void vertex(){ tint = COLOR; }
void fragment(){
	vec2 p = UV;
	float sway = sin(TIME*1.35 + phase + UV.y*1.8);
	float bend = max(0.0, 1.0 - UV.y);
	p.x += sway * 1.75 * TEXTURE_PIXEL_SIZE.x * bend * bend;
	COLOR = texture(TEXTURE,p) * tint;
}
