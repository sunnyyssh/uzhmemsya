shader_type canvas_item;
render_mode unshaded;
uniform float edge_strength = 0.63;
void fragment(){
	vec2 p = UV - 0.5;
	float edge = smoothstep(0.10, 0.47, dot(p,p));
	float top = 1.0 - smoothstep(-0.02,0.145,UV.y);
	float bottom = smoothstep(0.78,1.015,UV.y);
	float alpha = clamp(edge*0.25 + max(top,bottom)*edge_strength,0.0,0.87);
	COLOR=vec4(0.009,0.012,0.021,alpha);
}
