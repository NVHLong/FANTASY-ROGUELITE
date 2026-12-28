shader_type canvas_item;
uniform bool twilight;
uniform vec4 biome_dock_override : source_color = vec4(0.0, 0.0, 0.0, 0.0);
varying vec2 canvas;
void vertex(){
	canvas = VERTEX;
}
void fragment(){
	vec3 high = (twilight ? vec3(27.,31.,48.) : vec3(31.,50.,66.))/255.;
	vec3 low = (twilight ? vec3(18.,21.,33.) : vec3(23.,34.,48.))/255.;
	vec3 base = mix(high,low,smoothstep(1210.,1920.,canvas.y));
	base = mix(base, biome_dock_override.rgb, biome_dock_override.a);
	vec2 phase=vec2(canvas.x+2.*canvas.y,canvas.x-2.*canvas.y)/66.;
	vec2 lines=abs(fract(phase)-.5);
	float thread=1.-smoothstep(.01,.075,min(lines.x,lines.y));
	COLOR = vec4(base*(1.+.05*thread),1.);
}
