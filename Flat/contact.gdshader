shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float strength = 0.4;
void fragment(){
	vec2 edge = abs(UV * 2.0 - 1.0);
	float dist = length(max(edge - vec2(0.54),vec2(0.0)));
	ALBEDO = vec3(0.023,0.014,0.02);
	ALPHA = strength * (1.0 - smoothstep(0.01,0.44,dist));
}
