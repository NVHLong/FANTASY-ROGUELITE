shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV * vec2(1080.,1920.);
	vec3 navy = vec3(.055,.088,.145);
	vec3 brass = vec3(.85,.70,.37);
	vec3 valley = COLOR.rgb;
	float veil = smoothstep(0.,.36,UV.y) * (1.-smoothstep(.46,.66,UV.y));
	float dx = abs(UV.x-.5)*2.;
	vec3 night = mix(navy,vec3(.105,.15,.22),.74-.46*dx);
	vec3 ink = mix(night,valley, .095 + .62 * veil);
	ink += vec3(.12,.066,.014)*exp(-pow(abs(UV.y-.37)*9.,2.))*(1.-dx);
	// Fine woven silk at the foot, recessed under the controls.
	vec2 warp = abs(fract(vec2(p.x + p.y*1.55,p.x-p.y*1.55)/65.)-.5);
	ink += smoothstep(.63,.81,UV.y)*.021*(1.-smoothstep(.0,.029,min(warp.x,warp.y)));
	float side = min(p.x,1080.-p.x);
	float line = (1.-smoothstep(.6,1.5,abs(side-27.)))*smoothstep(80.,190.,p.y)*(1.-smoothstep(1800.,1880.,p.y));
	float diamond = abs(side-27.)+abs(abs(p.y-775.)-348.)*.5;
	ink = mix(ink,brass,max(line*.43,(1.-smoothstep(6.,8.,diamond))*.83));
	COLOR = vec4(ink,1.);
}
