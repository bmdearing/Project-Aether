shader_type spatial;
render_mode cull_disabled;
// World Map screen forests: one MultiMesh instance per grid cell, placed and
// kept or dropped entirely on the GPU from the surface map's ground layer.
// Instance transforms are identity; the cell comes from INSTANCE_ID.

#include "res://shaders/world_map_common.gdshaderinc"

uniform float cell = 5.0;
uniform int cols = 800;
uniform float tree_size = 1.0;
// Per ground layer: chance a cell has a tree, and its kind
// (0 broadleaf, 1 conifer, 2 autumn, 3 jungle, 4 dry).
uniform float layer_density[32];
uniform int layer_kind[32];

varying vec3 v_col;

void vertex() {
	vec2 c = vec2(float(INSTANCE_ID % cols), float(INSTANCE_ID / cols));
	vec2 px = (c + vec2(map_hash(c), map_hash(c + 17.3))) * cell;
	vec4 s = texelFetch(map_surface, ivec2(px), 0);
	int layer = clamp(int(round(s.r * 255.0)), 0, 31);
	float g = map_ground_m(px);
	float w = map_water_m(px);
	float keep = step(map_hash(c + 5.1), layer_density[layer]);
	keep *= step(w, g - 0.5) * step(1.0, g) * step(s.g, 0.45);
	if (map_secret_at(px) || map_painted_water(px) || map_road_distance(px) < 2.2) {
		keep = 0.0;
	}
	float sc = mix(0.7, 1.35, map_hash(c + 9.7)) * tree_size * keep;
	int kind = layer_kind[layer];
	vec3 base = vec3(0.16, 0.34, 0.12);
	if (kind == 1) base = vec3(0.09, 0.22, 0.13);
	else if (kind == 2) base = mix(vec3(0.62, 0.38, 0.1), vec3(0.55, 0.5, 0.12), map_hash(c + 3.3));
	else if (kind == 3) base = vec3(0.12, 0.38, 0.1);
	else if (kind == 4) base = vec3(0.36, 0.33, 0.18);
	v_col = base * mix(0.75, 1.15, map_hash(c + 1.9));
	// Snow on the upper boughs where the ground has some.
	v_col = mix(v_col, vec3(0.85, 0.9, 0.95), smoothstep(0.1, 0.45, s.g) * step(0.9, VERTEX.y));
	VERTEX = VERTEX * sc + vec3(px.x - map_px.x * 0.5, map_units(g) - 0.15, px.y - map_px.y * 0.5);
}

void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
