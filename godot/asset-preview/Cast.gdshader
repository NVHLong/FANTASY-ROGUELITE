shader_type canvas_item;
uniform bool modular;
varying vec4 tint;
varying vec2 ground;
void vertex(){
	tint=COLOR;
	ground=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
}
void fragment(){
	float limit=modular ? 1377.-.49*abs(ground.x-540.) : 1397.-.42*abs(ground.x-371.);
	float mask=1.-smoothstep(limit-16.,limit,ground.y);
	COLOR=vec4(tint.rgb,tint.a*texture(TEXTURE,UV).a*mask);
}
