shader_type spatial;
// Campaign world cave walls (CaveSystem): the world's rock sheet projected
// three ways, floors dustier. COLOR.r is how much daylight reaches the spot
// (1 at the mouth); it scales the sky's ambient light through AO, so deep
// caves are dark except for the lights in them.
render_mode cull_back;

uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int rock_layer = 0;
uniform float rock_metres = 6.0;
uniform vec4 wall_tint : source_color = vec4(0.55, 0.52, 0.5, 1.0);
uniform vec4 floor_tint : source_color = vec4(0.62, 0.56, 0.48, 1.0);
instance uniform vec3 tex_origin;

varying vec3 v_pos;
varying vec3 v_n;
varying float v_open;

void vertex() {
	v_pos = VERTEX + tex_origin;
	v_n = NORMAL;
	v_open = COLOR.r;
}

void fragment() {
	vec3 w = pow(abs(normalize(v_n)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = v_pos / rock_metres;
	float L = float(rock_layer);
	vec3 col = texture(ground_albedo, vec3(p.zy, L)).rgb * w.x
		+ texture(ground_albedo, vec3(p.xz, L)).rgb * w.y
		+ texture(ground_albedo, vec3(p.xy, L)).rgb * w.z;
	float flr = smoothstep(0.55, 0.85, v_n.y);
	ALBEDO = col * mix(wall_tint.rgb, floor_tint.rgb, flr);
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
	AO = mix(0.015, 1.0, v_open);
	AO_LIGHT_AFFECT = 0.0;
}
