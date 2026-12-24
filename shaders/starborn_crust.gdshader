shader_type spatial;
// Meteoric iron of the Starborn and of the meteors they come in. Vertex red
// is the plate's tone, green its heat: light leaking from under broken edges.
render_mode diffuse_burley;

uniform vec3 iron : source_color = vec3(0.115, 0.11, 0.125);
uniform vec3 scorched : source_color = vec3(0.30, 0.235, 0.20);
uniform vec3 leak : source_color = vec3(0.30, 0.52, 1.0);
uniform vec3 ember : source_color = vec3(1.0, 0.34, 0.06);
uniform float energy = 1.6;
instance uniform float molten = 0.0;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	return float(n >> 8u) * (1.0 / 16777215.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float coarse = noise(UV * 26.0) * 0.6 + noise(UV * 61.0) * 0.4;
	float pits = smoothstep(0.62, 0.8, noise(UV * 95.0 + 9.0));
	// The crossed bands etched iron meteorites show, faint.
	float band = max(smoothstep(0.86, 1.0, sin(dot(UV, vec2(0.87, 0.5)) * 420.0)), smoothstep(0.88, 1.0, sin(dot(UV, vec2(-0.5, 0.87)) * 360.0)));
	vec3 col = mix(iron, scorched, smoothstep(0.35, 0.8, coarse) * 0.7) * (0.45 + COLOR.r * 1.1);
	col += band * 0.05 * (1.0 - pits);
	col *= 1.0 - pits * 0.55;
	ALBEDO = col;
	METALLIC = 0.45;
	ROUGHNESS = clamp(0.62 - band * 0.2 + pits * 0.25, 0.0, 1.0);
	float heat = COLOR.g * COLOR.g;
	float pulse = 0.85 + 0.15 * sin(TIME * 1.7 + coarse * 6.0);
	// The orange dies down before the starlight shows: mixed, they turn pink.
	float hot = smoothstep(0.2, 1.0, molten);
	EMISSION = ember * hot * (heat * pulse * 4.0 + 0.04 + 0.35 * pits * coarse) + leak * heat * pulse * energy * (1.0 - smoothstep(0.0, 0.3, molten));
}
