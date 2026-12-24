shader_type spatial;
// Peat moss and mud of the bogs (build_bog.py): the painted colour broken up into small
// tufts, with matching bumps. Works in the model's own metres.
render_mode cull_back;

varying vec3 v_at;
varying vec3 v_up;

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

float tufts(vec3 p) {
	return vnoise(p * 9.0) * 0.5 + vnoise(p * 27.0) * 0.5;
}

void vertex() {
	v_at = VERTEX;
	v_up = NORMAL;
}

void fragment() {
	float near = 1.0 - smoothstep(8.0, 30.0, length(VERTEX));
	float t = mix(0.5, tufts(v_at), near);
	float patch_tone = vnoise(v_at * 2.3);
	ALBEDO = COLOR.rgb * mix(0.35, 1.45, t) * mix(0.75, 1.15, patch_tone);
	vec3 grad = vec3(tufts(v_at + vec3(0.02, 0.0, 0.0)), tufts(v_at + vec3(0.0, 0.02, 0.0)), tufts(v_at + vec3(0.0, 0.0, 0.02))) - tufts(v_at);
	vec3 n = normalize(v_up) - grad * 1.6 * near;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
