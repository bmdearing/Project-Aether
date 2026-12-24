shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strands : source_color, filter_linear_mipmap;
void fragment(){
	vec4 sample_color = texture(strands,UV);
	float strand = clamp(dot(sample_color.rgb,vec3(0.32,0.45,0.23))*48.0,0.0,1.0);
	ALBEDO = mix(vec3(.52,.55,.6),vec3(.9,.92,.96),strand);
	ROUGHNESS = .52;
	ALPHA = sample_color.a;
	ALPHA_SCISSOR_THRESHOLD = .42;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
