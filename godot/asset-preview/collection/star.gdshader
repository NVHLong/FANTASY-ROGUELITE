shader_type canvas_item;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float theta = atan(p.x, -p.y + 0.00001);
	float angle = abs(mod(theta + 0.62831853, 1.25663706) - 0.62831853);
	vec2 folded = length(p) * vec2(cos(angle),sin(angle));
	float edge = dot(folded - vec2(0.97,0.0),vec2(0.43,0.90));
	COLOR.a *= 1.0 - smoothstep(-0.022,0.022,edge);
}
