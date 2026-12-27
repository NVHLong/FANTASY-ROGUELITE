shader_type canvas_item;
uniform vec4 zenith : source_color;
uniform vec4 haze : source_color;
uniform vec4 cloud : source_color;
uniform vec4 shade : source_color;
uniform bool modular;

float puff(vec2 p,vec2 c,vec2 r){
	return length((p-c)/r);
}
float mass(vec2 p) {
	float d=puff(p,vec2(-18.,1.),vec2(167.,11.));
	d=min(d,puff(p,vec2(-93.,-5.),vec2(47.,17.)));
	d=min(d,puff(p,vec2(-63.,-14.),vec2(25.,23.)));
	d=min(d,puff(p,vec2(-29.,-14.),vec2(39.,32.)));
	d=min(d,puff(p,vec2(4.,-21.),vec2(38.,46.)));
	d=min(d,puff(p,vec2(46.,-6.),vec2(37.,31.)));
	d=min(d,puff(p,vec2(94.,-4.),vec2(31.,18.)));
	return min(d,puff(p,vec2(33.,7.),vec2(62.,18.)));
}
vec3 bank(vec3 sky,vec2 p,vec2 anchor,vec2 size,float drift,float opacity){
	p=(p-anchor-vec2(21.*sin(TIME*drift),0.))/size;
	p.y+=2.*sin(.13*p.x)+1.1*sin(.31*p.x);
	float d=mass(p);
	float lit=mass(p+vec2(30.,24.+6.*sin(p.x*.1)));
	float ridge=mass(p+vec2(9.,17.));
	float shelf=mass(p-vec2(23.,24.));
	if(p.y > -18. && shelf < .995) lit = max(lit,1.05);
	vec3 color=mix(shade.rgb,cloud.rgb,lit<.99 ? .98 : (ridge<1.01 ? .58 : .045));
	if(size.y>1.5){
		float fold=mass(p+vec2(-18.,11.));
		if(fold>1. && p.x>0.) color=mix(shade.rgb,cloud.rgb,.48);
		if(p.y > -23.) color=mix(color,shade.rgb,.25);
	}
	return mix(sky,color,opacity*(1.-smoothstep(.97,1.04,d)));
}
void fragment(){
	vec2 p=floor(UV*vec2(360.,640.))*3.;
	if(modular) p.y *= .57;
	vec3 sky=mix(zenith.rgb,haze.rgb,smoothstep(.0,.37,p.y/1920.));
	sky+=vec3(.16,.125,.06)*exp(-length(p/vec2(490.,335.)));
	sky=bank(sky,p,vec2(288.,137.),vec2(.82,.76),.034,.93);
	sky=bank(sky,p,vec2(418.,181.),vec2(.32,.24),.05,.53);
	sky=bank(sky,p,vec2(818.,157.),vec2(-1.11,1.13),-.031,.97);
	sky=bank(sky,p,vec2(541.,335.),vec2(3.42,1.62),.019,.32);
	sky=bank(sky,p,vec2(39.,398.),vec2(2.45,3.48),-.024,1.);
	sky=bank(sky,p,vec2(1087.,358.),vec2(-2.62,2.93),.027,.98);
	sky=bank(sky,p,vec2(873.,400.),vec2(-1.88,2.15),.03,.94);
	COLOR=vec4(sky,1.);
}
