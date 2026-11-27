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
	local_pos = VERTEX;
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

	// Ignite / charred: dark crust broken by glowing cracks that pulse upward.
	float heat = max(burn, charred);
	if (heat > 0.0) {
		float n = fbm(p * 1.6 + vec3(0.0, -t * 0.6, 0.0));
		float crack = smoothstep(0.52, 0.6, n) * (1.0 - smoothstep(0.6, 0.7, n));
		float flick = 0.75 + 0.25 * sin(t * 9.0 + n * 12.0);
		vec3 ember = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.62, 0.15), n) * 2.4 * flick;
		vec3 crust = vec3(0.035, 0.02, 0.015);
		float glow = crack * (burn + charred * 0.35) + fres * burn * 0.6;
		col = mix(crust, ember, clamp(glow, 0.0, 1.0));
		a = max(a, clamp(burn * 0.35 + charred * 0.85 + glow, 0.0, 0.95));
	}
	// Shock: thin veins of light crawling over the body, flickering on and off.
	if (shock > 0.0) {
		float beat = step(0.35, hash(vec3(mod(floor(TIME * 18.0), 257.0), seed, 1.7)));
		float v = abs(fbm(p * 2.2 + vec3(t * 2.5, t * 1.3, 0.0)) - 0.5);
		float vein = 1.0 - smoothstep(0.0, 0.03 + 0.02 * shock, v);
		float s = (vein * (0.5 + 0.5 * beat) + fres * 0.35) * shock;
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
