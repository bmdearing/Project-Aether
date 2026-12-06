shader_type spatial;
// Warcraft III terrain sheets mapped by world position. A "wide" sheet
// (2048x1024) holds 16 interchangeable full tiles in its right half; a
// "narrow" one (1024x1024) is a transition sheet whose cells 0 and 15 are
// full. Each world cell picks one tile by hash so the ground doesn't visibly
// repeat. Layer B is blended in as noise patches. Walls (wall_mode) project
// along their facing axis instead of from above.

uniform sampler2D albedo_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool wide_a = true;
// One seamless sheet covering sheet_metres (a baked floor kit) instead of an
// atlas of WC3 cells; broad light/dark drifts hide where it repeats.
uniform bool seamless_a = false;
uniform float sheet_metres = 8.0;
uniform float drift_amount : hint_range(0.0, 1.0) = 0.0;
// Seamless sheets only: a height map (1 = stone top) marched for parallax
// up to parallax_depth metres deep, faded out with distance.
uniform sampler2D height_a : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float parallax_depth = 0.0;
uniform float parallax_fade = 16.0;
// Fine grit normal covering detail_metres, blended in near the camera.
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_metres = 1.0;
uniform float detail_strength = 0.0;
uniform float detail_fade = 9.0;

uniform sampler2D albedo_b : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm_b : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool wide_b = true;
uniform float b_amount : hint_range(0.0, 1.0) = 0.0;
uniform float b_patch_size = 9.0;
// Seamless patch sheet (a baked kit) covering sheet_metres_b. Its edges follow
// layer A's height map, so tall grass pokes into the dirt instead of fading.
uniform bool seamless_b = false;
uniform float sheet_metres_b = 4.0;
// Patch glow (molten cracks): emission_b mask x colour x energy, flickering slowly
// and unevenly across the floor.
uniform sampler2D emission_b : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 emission_b_color : source_color = vec3(1.0, 0.35, 0.06);
uniform float emission_b_energy = 0.0;

uniform float tile_size = 2.3;   // metres per WC3 terrain cell (128 units at the units' 0.018 scale)
uniform bool wall_mode = false;
uniform vec4 tint : source_color = vec4(1.0);
// Pulls the sheets toward grey before tinting (the Pale family's bone white).
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
// Walls: grime darkening toward the base, top and ends of each wall box
// (BoxMesh 3x2 UV layout), edge_band metres wide.
uniform float edge_darken : hint_range(0.0, 1.0) = 0.0;
uniform float edge_band = 1.3;

#include "res://shaders/pale_pits.gdshaderinc"

varying vec3 world_pos;
varying vec3 world_normal;

const float CELL_INSET = 0.004;  // keeps mip filtering from bleeding the neighbouring atlas cell

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Atlas UV of the tile this world cell uses, plus the atlas size of one cell
// (for texture gradients).
vec2 atlas_uv(vec2 uv, bool wide, float salt, out vec2 cell_size) {
	vec2 cell = floor(uv);
	vec2 f = clamp(fract(uv), CELL_INSET, 1.0 - CELL_INSET);
	float h = hash(cell + salt);
	int index;
	if (wide) {
		index = int(h * 16.0);
		cell_size = vec2(0.125, 0.25);
		return vec2(0.5 + (float(index % 4) + f.x) * 0.125, (float(index / 4) + f.y) * 0.25);
	}
	index = h < 0.5 ? 0 : 15;
	cell_size = vec2(0.25);
	return vec2((float(index % 4) + f.x) * 0.25, (float(index / 4) + f.y) * 0.25);
}

// Steep parallax with a linear refine: where the view ray, entering at `uv`
// and travelling `step_uv` per unit of depth, first goes below the height map.
vec2 parallax(vec2 uv, vec2 step_uv, float view_z, vec2 dx, vec2 dy) {
	float layers = mix(24.0, 8.0, view_z);
	float layer = 1.0 / layers;
	vec2 delta = step_uv * layer;
	float depth = 0.0;
	vec2 p = uv;
	float surface = 1.0 - textureGrad(height_a, p, dx, dy).r;
	for (int i = 0; i < 24 && depth < surface; i++) {
		p -= delta;
		depth += layer;
		surface = 1.0 - textureGrad(height_a, p, dx, dy).r;
	}
	vec2 prev = p + delta;
	float before = (1.0 - textureGrad(height_a, prev, dx, dy).r) - (depth - layer);
	float after = surface - depth;
	float w = after / (after - before);
	return mix(p, prev, clamp(w, 0.0, 1.0));
}

void fragment() {
	vec2 uv;
	// World directions of +u and of -v (Godot's binormal) for the projection used.
	vec3 axis_u = vec3(1.0, 0.0, 0.0);
	vec3 axis_b = vec3(0.0, 0.0, -1.0);
	if (wall_mode) {
		vec3 n = abs(world_normal);
		// Baked sheets have strata, so only near-flat tops take the top-down projection.
		if (n.y > (seamless_a ? 0.85 : 0.5)) {
			uv = world_pos.xz;  // wall tops
		} else if (n.x > n.z) {
			uv = world_pos.zy * vec2(1.0, -1.0);
			axis_u = vec3(0.0, 0.0, 1.0);
			axis_b = vec3(0.0, 1.0, 0.0);
		} else {
			uv = world_pos.xy * vec2(1.0, -1.0);
			axis_b = vec3(0.0, 1.0, 0.0);
		}
	} else {
		uv = world_pos.xz;
	}
	uv /= tile_size;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float cam_dist = length(CAMERA_POSITION_WORLD - world_pos);

	vec2 size_a;
	vec2 ua;
	if (seamless_a) {
		// The mesh's own tangents don't follow a world projection; use the projection's.
		TANGENT = normalize((VIEW_MATRIX * vec4(axis_u, 0.0)).xyz);
		BINORMAL = normalize((VIEW_MATRIX * vec4(axis_b, 0.0)).xyz);
		vec2 sheet_uv = uv * tile_size / sheet_metres;
		size_a = vec2(tile_size / sheet_metres);
		float fade = 1.0 - smoothstep(parallax_fade * 0.6, parallax_fade, cam_dist);
		if (parallax_depth > 0.0 && fade > 0.0) {
			vec3 v = normalize(CAMERA_POSITION_WORLD - world_pos);
			vec3 v_ts = vec3(dot(v, axis_u), -dot(v, axis_b), max(dot(v, world_normal), 0.05));
			vec2 step_uv = v_ts.xy / v_ts.z * parallax_depth * fade / sheet_metres;
			sheet_uv = parallax(sheet_uv, step_uv, v_ts.z, dx * size_a, dy * size_a);
		}
		ua = fract(sheet_uv);
	} else {
		ua = atlas_uv(uv, wide_a, 0.0, size_a);
	}
	vec3 col = textureGrad(albedo_a, ua, dx * size_a, dy * size_a).rgb;
	vec3 nrm = textureGrad(normal_a, ua, dx * size_a, dy * size_a).rgb;
	vec3 orm = textureGrad(orm_a, ua, dx * size_a, dy * size_a).rgb;
	vec3 glow = vec3(0.0);

	if (b_amount > 0.0) {
		vec2 patch_p = (wall_mode ? uv * tile_size : world_pos.xz) / b_patch_size;
		float edge = seamless_b ? 0.2 : 0.08;
		float mask = smoothstep(1.0 - b_amount - edge, 1.0 - b_amount + edge, value_noise(patch_p) + (seamless_b ? value_noise(patch_p * 5.3) * 0.12 - 0.06 : 0.0));
		if (seamless_b && mask > 0.0 && mask < 1.0) {
			float ha = textureGrad(height_a, ua, dx * size_a, dy * size_a).r;
			mask = smoothstep(0.35, 0.65, mask * 1.6 - ha * 0.6);
		}
		if (mask > 0.0) {
			vec2 size_b;
			vec2 ub;
			if (seamless_b) {
				ub = fract(uv * tile_size / sheet_metres_b);
				size_b = vec2(tile_size / sheet_metres_b);
			} else {
				ub = atlas_uv(uv, wide_b, 17.0, size_b);
			}
			col = mix(col, textureGrad(albedo_b, ub, dx * size_b, dy * size_b).rgb, mask);
			nrm = mix(nrm, textureGrad(normal_b, ub, dx * size_b, dy * size_b).rgb, mask);
			orm = mix(orm, textureGrad(orm_b, ub, dx * size_b, dy * size_b).rgb, mask);
			if (emission_b_energy > 0.0) {
				vec2 gq = (wall_mode ? uv * tile_size : world_pos.xz) * 0.35;
				float flicker = 0.65 + 0.35 * sin(TIME * 0.9 + value_noise(gq) * 9.0) * value_noise(gq * 0.6 + vec2(TIME * 0.05));
				glow = emission_b_color * textureGrad(emission_b, ub, dx * size_b, dy * size_b).r * mask * emission_b_energy * flicker;
			}
		}
	}

	if (drift_amount > 0.0) {
		vec2 q = (wall_mode ? uv * tile_size : world_pos.xz) / 11.0;
		col *= 1.0 + (value_noise(q) + value_noise(q * 2.7 + 5.1) * 0.5 - 0.75) * drift_amount;
	}
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), desaturate);
	if (wall_mode && edge_darken > 0.0 && abs(world_normal.y) < 0.5) {
		vec2 fuv = fract(UV * vec2(3.0, 2.0));
		vec3 side_u = abs(world_normal.x) > abs(world_normal.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		float wu = dot(world_pos, side_u);
		float per_u = length(vec2(dFdx(wu), dFdy(wu))) / max(length(vec2(dFdx(fuv.x), dFdy(fuv.x))), 1e-5);
		float per_v = length(vec2(dFdx(world_pos.y), dFdy(world_pos.y))) / max(length(vec2(dFdx(fuv.y), dFdy(fuv.y))), 1e-5);
		float ends = min(fuv.x, 1.0 - fuv.x) * per_u;
		float top = min(fuv.y, 1.0 - fuv.y) * per_v;
		float base = world_pos.y * 0.75;  // grime pools at the floor
		float d = min(min(ends, top), base);
		d += (value_noise(vec2(wu, world_pos.y) * 1.7) - 0.5) * edge_band * 0.6;
		col *= mix(1.0 - edge_darken, 1.0, smoothstep(0.0, edge_band, d));
	}
	col *= tint.rgb;
	if (pit_amount > 0.0) {
		float hole;
		float rim;
		vec2 tilt;
		pale_pits(wall_mode ? uv * tile_size : world_pos.xz, pit_amount, hole, rim, tilt);
		col = pale_pit_albedo(col, hole, rim);
		vec3 n = nrm * 2.0 - 1.0;
		n.xy += tilt;
		nrm = normalize(n) * 0.5 + 0.5;
		orm.r *= 1.0 - hole * 0.7;
	}
	if (detail_strength > 0.0) {
		float k = detail_strength * (1.0 - smoothstep(detail_fade * 0.4, detail_fade, cam_dist));
		if (k > 0.0) {
			// Only xy matter: the renderer rebuilds z from them.
			vec2 d = texture(detail_normal, uv * tile_size / detail_metres).rg * 2.0 - 1.0;
			nrm.rg = clamp(nrm.rg + d * k * 0.5, 0.0, 1.0);
		}
	}

	ALBEDO = col;
	NORMAL_MAP = nrm;
	AO = orm.r;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	EMISSION = glow;
}
