shader_type spatial;
// Overlay pass on an enemy's meshes for its ailments (AilmentVisuals):
// smouldering embers under a charred crust (Ignite, and a burnt corpse),
// crawling lightning veins (Shock; brighter and faster for Electrocute) and
// a frost skin (Chill/Freeze, and a frozen corpse). Strengths run 0-1.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform float burn = 0.0;
uniform float charred = 0.0;
uniform float shock = 0.0;
uniform float frost = 0.0;
uniform float seed = 0.0;

varying vec3 local_pos;

void vertex() {
	// In metres from the model's origin: imported models' local units can be
	// far from metres, which made the noise a fine glitter.
	local_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - NODE_POSITION_WORLD;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 p = local_pos * 3.2 + vec3(seed);
	// Scrolling time kept small: large float coords tear the hash into blocks.
	float t = mod(TIME, 60.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = vec3(0.0);
	float a = 0.0;

	// Ignite: a smoulder, not a coat of lava. A soft flickering orange glow at
	// the body's edges, strongest low down where the flames lick up, broken by
	// slow rising noise. The flames and embers themselves are particles.
	if (burn > 0.0) {
		float low = clamp(1.0 - local_pos.y / 2.2, 0.2, 1.0);
		float n = fbm(p * 0.9 + vec3(0.0, -t * 1.4, 0.0));
		float flick = 0.7 + 0.3 * sin(t * 11.0 + n * 9.0);
		float g = (fres * 1.3 + 0.15) * low * smoothstep(0.25, 0.6, n) * flick * burn;
		col = vec3(1.0, 0.42, 0.1) * 1.6;
		a = max(a, clamp(g, 0.0, 0.7));
	}
	// A burnt corpse: a dark crust with a few thin cracks still glowing.
	if (charred > 0.0) {
		float n = fbm(p * 1.6 + vec3(0.0, -t * 0.3, 0.0));
		float crack = smoothstep(0.56, 0.6, n) * (1.0 - smoothstep(0.6, 0.64, n));
		vec3 crust = vec3(0.03, 0.02, 0.015);
		vec3 ember = vec3(1.0, 0.3, 0.05) * 1.8 * (0.7 + 0.3 * sin(t * 4.0 + n * 10.0));
		float glow = crack * 0.6;
		col = mix(crust, ember, glow);
		a = max(a, clamp(charred * 0.8 + glow * 0.2, 0.0, 0.9));
	}
	// Shock: only a faint rim that flickers with the arcs; the arcs themselves
	// (AilmentVisuals) carry the look.
	if (shock > 0.0) {
		float beat = step(0.55, hash(vec3(mod(floor(TIME * 14.0), 257.0), seed, 1.7)));
		float s = fres * (0.12 + 0.25 * beat) * shock;
		col = mix(col, vec3(0.7, 0.85, 1.0) * 2.6, clamp(s, 0.0, 1.0));
		a = max(a, clamp(s, 0.0, 0.95));
	}
	// Frost: a pale rime thickest at the edges, with glinting crystals.
	if (frost > 0.0) {
		float n = fbm(p * 2.8);
		float rime = smoothstep(0.35, 0.75, n * 0.7 + fres * 0.6);
		float glint = step(0.92, noise(p * 14.0 + vec3(mod(floor(TIME * 3.0), 97.0)))) * rime;
		vec3 ice = mix(vec3(0.45, 0.7, 0.95), vec3(0.92, 0.97, 1.0), rime) + glint * 0.8;
		float f = frost * (0.35 + rime * 0.55);
		col = mix(col, ice, clamp(f * 1.2, 0.0, 1.0));
		a = max(a, clamp(f, 0.0, 0.9));
	}
	ALBEDO = col;
	ALPHA = a;
}
