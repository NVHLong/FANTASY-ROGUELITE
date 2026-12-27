shader_type canvas_item;
uniform vec4 rim : source_color;
uniform vec4 shade : source_color;
uniform bool enabled = true;
uniform float strength = 0.0;
void fragment(){
	vec4 c=COLOR;
	if(enabled && c.a>.5){
		vec2 x=vec2(TEXTURE_PIXEL_SIZE.x,0.);
		vec2 y=vec2(0.,TEXTURE_PIXEL_SIZE.y);
		float l=dot(c.rgb,vec3(.299,.587,.114));
		float sun=1.-min(texture(TEXTURE,UV-x).a,texture(TEXTURE,UV-y).a);
		float dark=1.-min(texture(TEXTURE,UV+x).a,texture(TEXTURE,UV+y).a);
		c.rgb=mix(c.rgb,shade.rgb,.135*max(dark,1.-l));
		c.rgb+=vec3(.105,.089,.055)*smoothstep(.14,.62,l);
		c.rgb=mix(c.rgb,rim.rgb,.34*sun*smoothstep(.08,.34,l));
	}
	COLOR=vec4(mix(c.rgb,vec3(1.),strength),c.a);
}
