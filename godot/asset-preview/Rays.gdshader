shader_type canvas_item;
render_mode blend_add;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 sun : source_color;
void fragment(){
	vec2 p=UV*vec2(1080.,1920.);
	float x=p.x-.79*p.y+13.*sin(TIME*.14);
	vec3 delta=(vec3(x)-vec3(-173.,-47.,41.))/vec3(96.,57.,42.);
	float band=dot(exp(-delta*delta),vec3(.115,.091,.075));
	float fade=1.-smoothstep(368.,911.,p.y);
	float value=dot(texture(scene,SCREEN_UV).rgb,vec3(.299,.587,.114));
	// Keep the darkest painted contours intact.
	COLOR=vec4(sun.rgb,band*fade*smoothstep(.075,.47,value));
}
