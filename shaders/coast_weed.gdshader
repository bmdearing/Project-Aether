shader_type spatial;
// Seaweed (build_coast.py): wet straps with a pale midrib, rocking with the swell.
// UV = across, along. UV2 = the strap's own random number, how freely this point moves.
render_mode cull_disabled;

uniform float swell = 0.16;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = TIME * 0.9 + (root.x + root.z) * 0.35 + UV2.x * 2.2;
	// glTF flips v.
	float k = clamp(1.0 - UV2.y, 0.0, 1.0);
	k *= k;
	VERTEX += vec3(sin(t), 0.12 * sin(t * 1.7), cos(t * 0.73)) * swell * k * smoothstep(0.02, 0.4, VERTEX.y);
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.85 + 0.25 * sin(UV.y * 40.0) * 0.4);
	ROUGHNESS = 0.38;
	SPECULAR = 0.5;
	BACKLIGHT = COLOR.rgb * 0.5;
}
