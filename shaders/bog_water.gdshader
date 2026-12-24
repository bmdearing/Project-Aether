shader_type spatial;
// Peat water of the bog pools (build_bog.py): near black, still, with rafts of duckweed
// that gather at the bank. COLOR.r runs from 0 at the bank to 1 in the middle.
render_mode cull_back;

uniform vec3 peat : source_color = vec3(0.045, 0.035, 0.02);
uniform vec3 shallow : source_color = vec3(0.15, 0.115, 0.055);
uniform vec3 weed : source_color = vec3(0.32, 0.42, 0.12);

varying vec2 v_at;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return float((h ^ (h >> 13u)) & 0xffffu) / 65535.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// The pool's own metres, so nothing swims when the world's origin moves.
	v_at = VERTEX.xz + vec2(INSTANCE_CUSTOM.x * 91.0, 40.0);
}

void fragment() {
	float deep = COLOR.r;
	vec2 slow = vec2(TIME * 0.05, TIME * 0.037);
	float raft = vnoise(v_at * 0.55) * 0.65 + vnoise(v_at * 1.7) * 0.35;
	float weedy = smoothstep(0.5, 0.56, raft + (1.0 - deep) * 0.16 - 0.1);
	// Single leaves, fading to an even green with distance.
	float leaf = mix(smoothstep(0.25, 0.5, vnoise(v_at * 34.0)), 0.8, smoothstep(6.0, 22.0, length(VERTEX)));
	weedy *= leaf;
	vec2 ripple = vec2(vnoise(v_at * 2.2 + slow) - vnoise(v_at * 2.2 + slow + vec2(0.35, 0.0)),
		vnoise(v_at * 2.2 + slow) - vnoise(v_at * 2.2 + slow + vec2(0.0, 0.35)));
	vec3 n = normalize(vec3(ripple.x * 0.12, 1.0, ripple.y * 0.12));
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, vec3(0.0, 1.0, 0.0), weedy), 0.0)).xyz);
	ALBEDO = mix(mix(shallow, peat, smoothstep(0.0, 0.7, deep)), weed * (0.6 + 0.6 * hash(v_at * 34.0)), weedy);
	ROUGHNESS = mix(0.06, 0.85, weedy);
	SPECULAR = mix(0.6, 0.2, weedy);
}
