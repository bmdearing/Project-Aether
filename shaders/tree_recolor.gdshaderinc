// Palette recolour for the grove tree doodads (tools/blender/build_trees.py).
// The meshes carry painted light in their vertex colours. This keeps that light
// (the value) and replaces the colour with a 3-stop palette ramp, so one tree mesh
// serves every season or tileset. Set from TreePalette via TreeTint.

uniform vec3 shadow_color : source_color = vec3(0.10, 0.14, 0.06);
uniform vec3 mid_color : source_color = vec3(0.24, 0.42, 0.14);
uniform vec3 light_color : source_color = vec3(0.62, 0.78, 0.30);
// Painted value (0..1, sRGB-ish) that maps to the top of the ramp.
uniform float value_top = 0.8;
uniform float mid_point : hint_range(0.05, 0.95) = 0.5;
// Posterise the ramp into flat bands (0 = smooth). Stylised cel look.
uniform float bands : hint_range(0.0, 8.0, 1.0) = 0.0;
// Patchy blend toward accent_color across the mesh (e.g. red leaves in an autumn canopy).
uniform vec3 accent_color : source_color = vec3(0.7, 0.3, 0.1);
uniform float accent_amount : hint_range(0.0, 1.0) = 0.0;
uniform float accent_scale = 0.45;
// Per-instance shift so repeated trees in a grove differ.
uniform float instance_value_jitter : hint_range(0.0, 0.5) = 0.08;
uniform float instance_accent_jitter : hint_range(0.0, 1.0) = 0.3;
// Bright edge on silhouettes against the sky.
uniform float rim : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.8);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
// Wind: sideways sway in metres per metre of height above the model's origin.
uniform float sway = 0.0;
uniform float sway_speed = 1.2;

varying float v_value;
varying float v_patch;
varying float v_inst;

float lattice_hash3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(65536)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	return float(n >> 8u) * (1.0 / 16777215.0);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(lattice_hash3(i), lattice_hash3(i + vec3(1, 0, 0)), u.x);
	float b = mix(lattice_hash3(i + vec3(0, 1, 0)), lattice_hash3(i + vec3(1, 1, 0)), u.x);
	float c = mix(lattice_hash3(i + vec3(0, 0, 1)), lattice_hash3(i + vec3(1, 0, 1)), u.x);
	float d = mix(lattice_hash3(i + vec3(0, 1, 1)), lattice_hash3(i + vec3(1, 1, 1)), u.x);
	return mix(mix(a, b, u.y), mix(c, d, u.y), u.z);
}

void vertex() {
	if (sway > 0.0) {
		float h = max(VERTEX.y, 0.0);
		float ph = dot(NODE_POSITION_WORLD.xz, vec2(0.21, 0.17));
		float gust = sin(TIME * sway_speed + ph) + 0.4 * sin(TIME * sway_speed * 2.3 + ph * 1.7 + VERTEX.x);
		VERTEX.x += gust * sway * h;
		VERTEX.z += cos(TIME * sway_speed * 0.8 + ph) * 0.6 * sway * h;
	}
	vec3 painted = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	v_value = max(painted.r, max(painted.g, painted.b));
	v_patch = value_noise(VERTEX * accent_scale);
	v_inst = lattice_hash3(NODE_POSITION_WORLD * 0.37 + vec3(11.0));
}

vec3 ramp(float t) {
	if (bands > 0.5) {
		t = (floor(t * bands) + 0.5) / bands;
	}
	return t < mid_point
		? mix(shadow_color, mid_color, t / mid_point)
		: mix(mid_color, light_color, (t - mid_point) / (1.0 - mid_point));
}

void fragment() {
	float t = clamp(v_value / value_top + (v_inst - 0.5) * 2.0 * instance_value_jitter, 0.0, 1.0);
	vec3 col = ramp(t);
	float acc = accent_amount * clamp(v_patch * 1.6 - 0.3 + (v_inst - 0.5) * instance_accent_jitter, 0.0, 1.0);
	// The accent keeps the painted light: scale it by the ramp's relative brightness.
	float lum = dot(col, vec3(0.3, 0.55, 0.15)) / max(0.001, dot(mid_color, vec3(0.3, 0.55, 0.15)));
	col = mix(col, accent_color * clamp(lum, 0.25, 1.6), acc);
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	if (rim > 0.0) {
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = rim_color * f * rim * 0.4 * t;
	}
}
