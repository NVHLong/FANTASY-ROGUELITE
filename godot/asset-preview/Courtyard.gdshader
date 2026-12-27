shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform bool modular;
uniform bool twilight;

// Feather the pool of light along the two axes of the paving.
void fragment() {
	vec2 p = UV * vec2(1080.,1920.);
	vec2 center = modular ? vec2(540.,1152.) : vec2(514.,1094.);
	vec2 q = (p-center)/(modular ? vec2(490.,245.) : vec2(730.,354.));
	float radius = abs(q.x)+abs(q.y);
	float base = modular ? center.y + 252. - abs(p.x-center.x)*.47 : 1415.-abs(p.x-370.)*.42;
	float coverage = smoothstep(-425.,-230.,p.y-center.y)*(1.-smoothstep(base-52.,base+5.,p.y));
	float plaza = 1.-smoothstep(.44,1.01,radius);
	vec2 recess = (p-(modular ? vec2(921.,1003.) : vec2(916.,768.)))/vec2(156.,116.);
	float alcove = exp(-dot(recess,recess));
	float ambient = clamp((1.-plaza)*.63+.47*alcove,0.,1.);
	vec3 c = texture(scene,SCREEN_UV).rgb;
	float value = dot(c,vec3(.299,.587,.114));
	float paint = smoothstep(.09,.35,value);
	vec3 shade = c * (twilight ? vec3(.66,.67,.87) : vec3(.68,.78,.93));
	vec3 lit = mix(c,shade,ambient);
	lit += (1.-c)*vec3(.18,.124,.065)*plaza;
	vec3 final_color=mix(c,lit,coverage*paint);
	if(!modular && !twilight){
		float architecture=smoothstep(155.,510.,p.y)*(1.-smoothstep(805.,1000.,p.y));
		// Keep the tile clusters distinct, soften the high contrast on the rear wall.
		final_color=mix(final_color,vec3(.72,.60,.45),.115*architecture);
		final_color*=1.-.05*plaza*coverage;
	}
	COLOR=vec4(final_color,1.);
}
