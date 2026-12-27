shader_type canvas_item;

uniform vec2 tilt = vec2(0.0, 0.0); // normalized -1..1
uniform float max_angle_deg = 7.5;
uniform float fov = 3.2;
uniform float edge_glare = 0.10;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float rx = radians(-tilt.y * max_angle_deg);
	float ry = radians(tilt.x * max_angle_deg);

	// Inverse 3D plane projection onto tilted card quad
	float cos_x = cos(rx);
	float sin_x = sin(rx);
	float cos_y = cos(ry);
	float sin_y = sin(ry);

	// Ray from (0, 0, -fov) through (p.x, p.y, 0)
	vec3 ro = vec3(0.0, 0.0, -fov);
	vec3 rd = normalize(vec3(p.x, p.y, fov));

	// Plane normal rotated by ry then rx (card faces -Z)
	vec3 n = vec3(0.0, 0.0, -1.0);
	// Rotate around X
	n = vec3(n.x, n.y * cos_x - n.z * sin_x, n.y * sin_x + n.z * cos_x);
	// Rotate around Y
	n = vec3(n.x * cos_y + n.z * sin_y, n.y, -n.x * sin_y + n.z * cos_y);

	float denom = dot(rd, n);
	if (abs(denom) < 0.0001) {
		discard;
	}
	float t = -dot(ro, n) / denom;
	vec3 hit = ro + rd * t;

	// Inverse-rotate hit point back into card local XY
	vec3 h1 = vec3(hit.x * cos_y - hit.z * sin_y, hit.y, hit.x * sin_y + hit.z * cos_y);
	vec3 local = vec3(h1.x, h1.y * cos_x + h1.z * sin_x, -h1.y * sin_x + h1.z * cos_x);

	vec2 suv = local.xy * 0.5 + 0.5;
	if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
		discard;
	}

	vec4 col = texture(TEXTURE, suv);
	// Subtle specular rim boost along tilt direction
	float sheen = smoothstep(0.22, 0.0, abs((suv.x * 0.72 + suv.y * 0.45) - (0.5 + tilt.x * 0.42 + tilt.y * 0.22)));
	col.rgb += vec3(0.95, 0.90, 0.78) * sheen * edge_glare * col.a * length(tilt);
	COLOR = col;
}
