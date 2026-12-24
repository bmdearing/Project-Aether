// Marble of the Memory Nexus models: clouded stone with fine veins, in model
// space so it runs through the whole piece. Vertex colour is paint and AO.
shader_type spatial;

#include "res://shaders/nexus_noise3.gdshaderinc"

uniform vec3 base : source_color = vec3(0.62, 0.61, 0.72);
uniform vec3 cloud : source_color = vec3(0.42, 0.41, 0.54);
uniform vec3 vein : source_color = vec3(0.22, 0.2, 0.32);
uniform float scale = 1.3;
uniform float vein_amount = 0.7;
uniform float roughness = 0.38;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 p = lp * scale;
	float n = nx3_fbm(p * 1.4);
	float v = nx3_veins(p * 0.9, 0.035) * vein_amount + nx3_veins(p * 2.3 + 9.0, 0.03) * vein_amount * 0.4;
	vec3 col = mix(base, cloud, smoothstep(0.35, 0.7, n));
	col = mix(col, vein, clamp(v, 0.0, 1.0) * 0.8);
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = roughness + 0.25 * (n - 0.5);
	SPECULAR = 0.55;
}
