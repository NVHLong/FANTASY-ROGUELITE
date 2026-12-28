shader_type canvas_item;
uniform vec4 region;
uniform bool circular = true;
uniform bool oracle = false;

void fragment() {
	if (oracle) {
		// Only the cool indigo fabric. Preserve skin, white hair, eyes and gold trim.
		float dye = smoothstep(.048,.115, COLOR.b - COLOR.r) * smoothstep(.07,.18,COLOR.b);
		vec3 jade = vec3(.38,.98,.89)*COLOR.b;
		float trim = smoothstep(.085,.16,COLOR.r-COLOR.b) * smoothstep(.68,.83,COLOR.g) * (1.0-smoothstep(.08,.14,COLOR.r-COLOR.g));
		COLOR.rgb = mix(COLOR.rgb,jade,dye);
		COLOR.rgb = mix(COLOR.rgb,vec3(.97,.77,.38),trim*.8);
	}
	if (circular) {
		vec2 local_uv = (UV - region.xy) / region.zw;
		COLOR.a *= 1.0 - smoothstep(0.485, 0.5, distance(local_uv,vec2(0.5)));
	}
}
