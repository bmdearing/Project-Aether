// 3D noise for the Memory Nexus model materials. Integer hash: float hashes
// band on some GPUs.

float nx3_hash(ivec3 c) {
	uvec3 q = uvec3(c + ivec3(4096)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	n ^= n >> 15u;
	return float(n & 0xffffu) / 65535.0;
}

float nx3_noise(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(nx3_hash(i), nx3_hash(i + ivec3(1, 0, 0)), f.x), mix(nx3_hash(i + ivec3(0, 1, 0)), nx3_hash(i + ivec3(1, 1, 0)), f.x), f.y),
		mix(mix(nx3_hash(i + ivec3(0, 0, 1)), nx3_hash(i + ivec3(1, 0, 1)), f.x), mix(nx3_hash(i + ivec3(0, 1, 1)), nx3_hash(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}

float nx3_fbm(vec3 p) {
	return nx3_noise(p) * 0.55 + nx3_noise(p * 2.1 + 5.3) * 0.28 + nx3_noise(p * 4.3 + 11.7) * 0.17;
}

// Veins: thin lines where warped noise crosses its middle. 0-1.
float nx3_veins(vec3 p, float width) {
	float n = nx3_noise(p + nx3_fbm(p * 1.7 + 3.1) * 1.6);
	return 1.0 - smoothstep(0.0, width, abs(n - 0.5));
}
