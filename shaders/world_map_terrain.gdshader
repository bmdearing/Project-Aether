shader_type spatial;
// World Map screen terrain: a plane displaced by the world height map, coloured
// by the painted map, with glossy animated water where the water map is above
// the ground.

#include "res://shaders/world_map_common.gdshaderinc"

uniform sampler2D map_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying float v_depth;
varying vec2 v_px;

void vertex() {
	v_px = UV * map_px;
	float g = map_ground_m(v_px);
	float w = map_water_m(v_px);
	// Secret land (and any pond on it) sits under the painted sea, at sea level.
	if (map_secret_at(v_px)) {
		w = 0.0;
		g = -2.0;
	}
	v_depth = w - g;
	VERTEX.y = map_units(max(g, w));
}

void fragment() {
	vec3 col = texture(map_color, UV).rgb;
	float e = 1.5;
	float hl = map_ground_m(v_px - vec2(e, 0.0));
	float hr = map_ground_m(v_px + vec2(e, 0.0));
	float hu = map_ground_m(v_px - vec2(0.0, e));
	float hd = map_ground_m(v_px + vec2(0.0, e));
	vec3 n = normalize(vec3(map_units(hl - hr), 2.0 * e, map_units(hu - hd)));
	// Fine colour breakup so close zooms don't read as one blurred texel.
	float grain = map_noise(v_px * 1.7) * 0.6 + map_noise(v_px * 5.3) * 0.4;
	col *= mix(0.9, 1.08, grain);
	float wet = smoothstep(0.2, 1.5, v_depth);
	if (wet > 0.0) {
		float t = TIME * 0.25;
		vec2 q = v_px * 0.12;
		float a = map_noise(q + vec2(t, t * 0.7));
		float b = map_noise(q * 1.9 - vec2(t * 0.8, -t));
		vec3 ripple = vec3(a - 0.5, 0.0, b - 0.5) * 0.06;
		n = normalize(mix(n, normalize(vec3(0.0, 1.0, 0.0) + ripple), wet));
		col = mix(col, col * vec3(0.85, 0.93, 1.05), wet);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.6, wet);
	SPECULAR = mix(0.2, 0.25, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
