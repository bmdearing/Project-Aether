shader_type spatial;
// Flesh of the Starborn (tools/blender/build_starborn.py): a window onto a
// night sky. The stars lie on flat layers behind the body, measured in metres
// from its middle, so they hold still while the body moves across them.
// Vertex red burns as starlight: the breast, the eyes, the star in the horns.
render_mode specular_disabled;

uniform vec3 deep : source_color = vec3(0.012, 0.014, 0.04);
uniform vec3 nebula_a : source_color = vec3(0.10, 0.16, 0.62);
uniform vec3 nebula_b : source_color = vec3(0.46, 0.10, 0.50);
uniform vec3 starlight : source_color = vec3(0.72, 0.86, 1.0);
uniform float energy = 1.0;
// 1 as it climbs out of the crater, cooling to 0 (Starborn.gd).
instance uniform float molten = 0.0;

varying vec3 middle;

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

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 5.3) * 0.3 + noise(p * 4.3 + 11.7) * 0.15;
}

// One star at most per cell; `px` keeps far ones from flickering.
float stars(vec2 p, float cell, float share, float size, float px) {
	vec2 g = p / cell;
	vec2 id = floor(g);
	float pick = hash(id);
	if (pick > share) {
		return 0.0;
	}
	vec2 at = vec2(hash(id + 31.0), hash(id + 77.0)) * 0.6 + 0.2;
	float d = length(fract(g) - at) * cell;
	float r = max(size * (0.4 + pick / share), px * 0.8);
	float dim = min(1.0, size / r);
	float twinkle = 0.7 + 0.3 * sin(TIME * (1.5 + 3.0 * hash(id + 13.0)) + pick * 90.0);
	return (1.0 - smoothstep(r * 0.3, r, d)) * dim * twinkle;
}

void vertex() {
	middle = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
}

void fragment() {
	vec2 p = VERTEX.xy * (middle.z / VERTEX.z) - middle.xy;
	float px = length(fwidth(p)) * 0.7;
	float cloud = fbm(p * 2.6 + vec2(TIME * 0.03, -TIME * 0.02));
	float cloud_b = fbm(p * 3.4 + vec2(-TIME * 0.025, 7.0));
	vec3 sky = deep;
	sky += nebula_a * smoothstep(0.45, 0.9, cloud) * 0.6;
	sky += nebula_b * smoothstep(0.5, 0.9, cloud_b) * 0.8;
	float s = stars(p, 0.055, 0.45, 0.0055, px) * 1.6;
	s += stars(p * 0.8 + 3.7, 0.12, 0.5, 0.010, px) * 3.0;
	sky += starlight * s;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	sky += mix(nebula_a, starlight, 0.35) * rim * 0.9;
	float hot = smoothstep(0.2, 1.0, molten);
	vec3 burning = mix(starlight, vec3(1.0, 0.5, 0.16), hot);
	sky += burning * COLOR.r * COLOR.r * 5.0;
	sky = mix(sky, sky * vec3(1.0, 0.45, 0.2), hot) + vec3(1.0, 0.24, 0.03) * hot * (0.1 + cloud * 0.7);
	ALBEDO = deep;
	ROUGHNESS = 1.0;
	EMISSION = sky * energy;
}
