shader_type spatial;
// The flat sheets in the map craters, geysers and cracks (build_rocks.py pools),
// set up by RockTint: crusted lava, a steaming spring, or Aether under the floor.
// UV.x runs from 0 in the middle to 1 at the rim.

uniform vec3 deep_color : source_color = vec3(0.09, 0.03, 0.02);
uniform vec3 mid_color : source_color = vec3(0.9, 0.2, 0.03);
uniform vec3 hot_color : source_color = vec3(1.0, 0.72, 0.25);
uniform float glow = 2.0;
// Share of the surface under a dark crust.
uniform float crust : hint_range(0.0, 1.0) = 0.5;
uniform float scale = 2.2;
uniform float speed = 0.05;
uniform float roughness_value = 0.8;
uniform bool rim_from_uv = true;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(ivec2 p) {
	uvec2 q = uvec2(p + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return vec2(float(n >> 8u), float((n * 3812015801u) >> 8u)) / 16777215.0;
}

float vnoise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + ivec2(1, 0)).x, f.x), mix(hash2(i + ivec2(0, 1)).x, hash2(i + ivec2(1)).x, f.x), f.y);
}

// Distance between the nearest two plates: 0 on the seams.
float seams(vec2 p, float t) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 h = hash2(i + ivec2(x, y));
			vec2 d = vec2(float(x), float(y)) + 0.5 + 0.38 * sin(t + h * 6.283) - f;
			float l = dot(d, d);
			if (l < a) {
				b = a;
				a = l;
			} else {
				b = min(b, l);
			}
		}
	}
	return sqrt(b) - sqrt(a);
}

void fragment() {
	float t = TIME * speed;
	vec2 p = world_pos.xz * scale;
	vec2 warp = vec2(vnoise(p * 1.3 + t * 2.0), vnoise(p * 1.3 + 17.0 - t * 2.0)) - 0.5;
	float seam = seams(p + warp * 0.8, TIME * speed * 6.0);
	float flow = vnoise(p * 0.8 + warp * 2.0 + vec2(t * 3.0, -t * 2.0));
	float plate = smoothstep(0.03, 0.3, seam) * smoothstep(0.0, 0.35, crust + flow - 0.55);
	float heat = clamp(1.0 - plate + flow * 0.25, 0.0, 1.0);
	if (rim_from_uv) {
		// Cooler where it meets the stone.
		heat *= mix(1.0, 0.45, smoothstep(0.6, 1.0, UV.x));
	}
	vec3 col = mix(deep_color, mid_color, smoothstep(0.08, 0.6, heat));
	col = mix(col, hot_color, smoothstep(0.62, 1.0, heat));
	ALBEDO = col * 0.6;
	EMISSION = col * glow * smoothstep(0.05, 0.7, heat);
	ROUGHNESS = roughness_value;
}
