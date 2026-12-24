shader_type spatial;
// Glowing mushrooms and the ember lily (build_fungi.py). The painted colour with its surface
// drawn over it; which surface comes from UV.x: 0 stalk, 1 cap, 2 gills, 3 leaf, 4 pure light.
// UV2.x runs round a cap or across a leaf, UV2.y outward. Grain works in the model's own metres.
render_mode cull_disabled;

uniform float glow = 1.0;
uniform vec3 ember : source_color = vec3(1.0, 0.36, 0.08);

varying vec3 v_at;
varying flat float v_kind;
varying flat float v_phase;

float hash(ivec3 p) {
	uvec3 q = uvec3(p + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return float((h ^ (h >> 13u)) & 0xffffu) / 65535.0;
}

float vnoise(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + ivec3(1, 0, 0)), f.x), mix(hash(i + ivec3(0, 1, 0)), hash(i + ivec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + ivec3(0, 0, 1)), hash(i + ivec3(1, 0, 1)), f.x), mix(hash(i + ivec3(0, 1, 1)), hash(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}

// Round flecks of mixed size in a loose grid: 1 in the middle of one.
float flecks(vec3 p) {
	ivec3 c = ivec3(floor(p));
	vec3 off = (vec3(hash(c), hash(c + ivec3(7, 0, 0)), hash(c + ivec3(0, 7, 0))) - 0.5) * 0.4;
	float r = hash(c + ivec3(0, 0, 7)) * 0.34;
	return smoothstep(r, r * 0.55, length(fract(p) - 0.5 - off)) * step(0.1, r);
}

void vertex() {
	v_at = VERTEX;
	v_kind = floor(UV.x * 8.0);
	v_phase = dot(MODEL_MATRIX[3].xz, vec2(0.37, 0.71));
}

void fragment() {
	float near = 1.0 - smoothstep(10.0, 28.0, length(VERTEX));
	float out_at = 1.0 - UV2.y;   // glTF flips v
	float pulse = 0.8 + 0.2 * sin(TIME * 0.7 + v_phase + v_at.y * 0.5);
	vec3 col = COLOR.rgb * mix(0.72, 1.2, vnoise(v_at * 2.3));
	vec3 light = vec3(0.0);
	float rough = 0.75;
	if (v_kind < 0.5) {
		float fibre = vnoise(v_at * vec3(34.0, 1.6, 34.0)) * 0.6 + vnoise(v_at * vec3(80.0, 4.0, 80.0)) * 0.4;
		col *= mix(1.0, mix(0.5, 1.35, fibre), max(near, 0.3));
	} else if (v_kind < 1.5) {
		// Skin: cloudy, streaked toward the rim, with pale glowing flecks.
		float streak = vnoise(vec3(UV2.x * 40.0, out_at * 2.0, 1.0));
		col *= mix(0.75, 1.2, streak * smoothstep(0.2, 0.9, out_at) + (1.0 - smoothstep(0.2, 0.9, out_at)) * 0.5);
		float f = max(flecks(v_at * 3.4), flecks(v_at * 7.5 + 4.0) * 0.8);
		vec3 pale = mix(COLOR.rgb, vec3(0.7, 0.85, 0.85), 0.6);
		col = mix(col, pale, f * 0.75);
		light = pale * f * 0.22;
		rough = 0.42;
	} else if (v_kind < 2.5) {
		// Gills: thin bright leaves with dark between, brightest toward the rim.
		float across = UV2.x * 64.0;
		float g = abs(fract(across) - 0.5) * 2.0;
		// Fades to an even glow where the leaves get thinner than a pixel.
		g = mix(smoothstep(0.2, 0.85, g), 0.55, smoothstep(0.2, 0.6, fwidth(across)));
		col *= mix(0.35, 1.0, g);
		light = COLOR.rgb * g * mix(0.35, 0.95, out_at);
	} else if (v_kind < 3.5) {
		// A strap leaf: ember in the rib and the veins that leave it, fading outward.
		float across = abs(UV2.x - 0.5) * 2.0;
		float rib = 1.0 - smoothstep(0.0, 0.16, across);
		float vein = 1.0 - smoothstep(0.0, 0.3, abs(fract(out_at * 9.0 - across * 1.4) - 0.5) * 2.0);
		float lit = max(rib, vein * near * (1.0 - across) * 0.7) * (1.0 - smoothstep(0.35, 0.95, out_at));
		col *= mix(1.0, 0.75, vein * near);
		light = ember * lit * 0.9;
		rough = 0.45;
	} else {
		light = COLOR.rgb * 1.5;
		rough = 0.3;
	}
	ALBEDO = col;
	EMISSION = light * pulse * glow;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	// Flesh lets some light through.
	BACKLIGHT = col * 0.25;
}
