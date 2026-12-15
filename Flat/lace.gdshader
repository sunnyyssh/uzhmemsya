shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment(){
	vec3 thread=texture(weave,UV*vec2(1.0,2.0)).rgb;
	float pattern=dot(thread, vec3(0.299,0.587,0.114));
	ALBEDO=vec3(0.63,0.57,0.46);
	ROUGHNESS=0.93;
	ALPHA=clamp(0.065+pattern*0.82,0.0,0.84);
}
