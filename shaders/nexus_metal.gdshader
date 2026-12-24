// Gold and blued steel of the Memory Nexus models: worn and tarnished in
// model space. Vertex colour is paint and AO.
shader_type spatial;

#include "res://shaders/nexus_noise3.gdshaderinc"

uniform vec3 base : source_color = vec3(0.92, 0.66, 0.28);
uniform vec3 tarnish : source_color = vec3(0.42, 0.24, 0.12);
uniform float tarnish_amount = 0.5;
uniform float metallic = 0.85;
uniform float roughness = 0.34;
// Self-glow, so gold still reads in the dark of the void.
uniform float lift = 0.05;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float n = nx3_fbm(lp * 3.4);
	float t = smoothstep(0.42, 0.75, n) * tarnish_amount;
	// Occlusion gathers tarnish: dark corners go browner.
	t = clamp(t + (1.0 - max(COLOR.r, max(COLOR.g, COLOR.b))) * 0.5, 0.0, 1.0);
	vec3 col = mix(base, tarnish, t) * COLOR.rgb;
	ALBEDO = col;
	METALLIC = metallic * (1.0 - t * 0.35);
	ROUGHNESS = clamp(roughness + t * 0.35 + (nx3_noise(lp * 14.0) - 0.5) * 0.12, 0.05, 1.0);
	EMISSION = col * lift;
}
