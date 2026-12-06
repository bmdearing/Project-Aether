shader_type spatial;
// A ripple ring spreading from something moving through water (WaterWakes).
// `age` runs 0..1 over the ring's life; the quad is scaled up as it ages.
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform float age = 0.0;
instance uniform float strength = 1.0;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) * (1.0 / 16777215.0);
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float lead = 0.78;
	float ring = exp(-pow((r - lead) * 14.0, 2.0)) + 0.45 * exp(-pow((r - lead * 0.72) * 18.0, 2.0));
	// Broken up a little, so it reads as foam on the water rather than a decal.
	float a = atan(d.y, d.x) * 9.0;
	float broken = mix(0.55, 1.0, hash(vec2(floor(a + age * 3.0), 3.0)));
	float fade = (1.0 - age) * (1.0 - age) * smoothstep(0.0, 0.08, age);
	ALBEDO = vec3(0.86, 0.92, 0.94);
	ALPHA = clamp(ring * broken * fade * 0.55 * strength, 0.0, 1.0) * step(r, 1.0);
}
