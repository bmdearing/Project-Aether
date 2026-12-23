shader_type spatial;
// World Map screen terrain: a plane displaced by the world height map, coloured
// by the painted map, with glossy animated water where the water map is above
// the ground.

#include "res://shaders/world_map_common.gdshaderinc"

uniform sampler2D map_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Painted regions (WorldRegions): an index per cell, and colours by index.
uniform sampler2D map_region : filter_nearest, repeat_enable;
uniform sampler2D region_palette : source_color, filter_nearest;
uniform float region_tint = 0.0;

varying float v_depth;
varying vec2 v_px;

int region_index(vec2 uv, ivec2 rs) {
	ivec2 c = ivec2(floor(uv * vec2(rs)));
	c.x = ((c.x % rs.x) + rs.x) % rs.x;
	c.y = clamp(c.y, 0, rs.y - 1);
	return int(texelFetch(map_region, c, 0).r * 255.0 + 0.5);
}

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
	if (region_tint > 0.0) {
		ivec2 rs = textureSize(map_region, 0);
		int r = region_index(UV, rs);
		vec4 rc = texelFetch(region_palette, ivec2(r, 0), 0);
		if (r > 0) {
			col = mix(col, rc.rgb, region_tint * mix(1.0, 0.75, wet));
		}
		// Borders on land: a land neighbour a couple of screen pixels away is
		// another region (coasts get none, so the coarse mask doesn't stair-step them).
		if (wet < 0.5 && !map_painted_water(v_px)) {
			vec2 d = fwidth(UV) * 1.5;
			bool edge = false;
			for (int k = 0; k < 4; k++) {
				vec2 o = k == 0 ? vec2(d.x, 0.0) : k == 1 ? vec2(-d.x, 0.0) : k == 2 ? vec2(0.0, d.y) : vec2(0.0, -d.y);
				if (region_index(UV + o, rs) != r && !map_painted_water((UV + o) * map_px)) {
					edge = true;
				}
			}
			if (edge) {
				col = r > 0 ? mix(rc.rgb, vec3(1.0), 0.35) : vec3(0.08);
			}
		}
	}
	// Roads: worn earth; WorldMapView puts bridges where they cross water. Never thinner than a
	// couple of screen pixels, so they stay readable zoomed out.
	float road = map_road_distance(v_px);
	float px_size = max(length(dFdx(v_px)), length(dFdy(v_px)));
	// Capped inside the mask's reach (4.25), past which every distance reads the same.
	float half_width = clamp(px_size * 1.1, 0.62, 2.2);
	float soft = clamp(px_size, 0.12, 1.4);
	float rim = 1.0 - smoothstep(half_width, half_width + soft + 0.3, road);
	float bed = 1.0 - smoothstep(half_width - soft, half_width, road);
	vec3 earth = mix(vec3(0.36, 0.23, 0.11), vec3(0.30, 0.21, 0.13), wet) * mix(0.85, 1.12, grain);
	col = mix(col, vec3(0.10, 0.07, 0.04), rim * 0.6);
	col = mix(col, earth, bed * 0.95);
	wet *= 1.0 - bed;
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.6, wet);
	SPECULAR = mix(0.2, 0.25, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
