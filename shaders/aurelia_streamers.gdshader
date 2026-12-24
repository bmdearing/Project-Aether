shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform mat4 bend = mat4(1.0);
uniform mat4 tail = mat4(1.0);
uniform float emission_energy = 2.65;
varying float pulse;

void vertex() {
	float t = UV2.x;
	float phase = UV2.y * TAU;
	float wave = TIME * 2.6 - t * 8.0 + phase;
	float reach = smoothstep(0.0, 1.0, t);
	vec4 p = vec4(VERTEX, 1.0);
	vec3 past = mix((bend*p).xyz, (tail*p).xyz, reach);
	VERTEX = mix(VERTEX, past, reach * (0.90 + 0.09*sin(phase)));
	// A broad rolling swell carries finer waves down individual filaments.
	float swell = sin(TIME*1.75 - 4.5*t + UV.y*2.0);
	VERTEX += reach * vec3(0.095*sin(wave*0.64+phase),
		0.16*swell + 0.115*cos(wave*0.81+phase), -0.27*sin(wave)-0.18*swell);
	pulse = 1.0 + 0.23*sin(wave);
}

void fragment() {
	vec4 strand = texture(albedo_tex, UV);
	ALBEDO = strand.rgb * strand.a * emission_energy * 0.5 * pulse;
}
