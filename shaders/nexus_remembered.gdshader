// Laid over the places that drift round the Memory Nexus: a cold glow on
// their outlines and slow bands of light passing up them, so they read as
// remembered and not as really there.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.16, 0.42, 1.0);
uniform float energy = 0.55;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float rim = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	float band = pow(clamp(0.5 + 0.5 * sin(height * 0.9 - TIME * 0.5), 0.0, 1.0), 12.0);
	ALBEDO = color * energy * (0.07 + rim * 0.8 + band * 0.22);
}
