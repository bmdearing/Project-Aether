shader_type spatial;
// One puff of the Starborn Demon's breath, on a CPUParticles3D quad: night-sky
// cloud torn by noise as it ages (INSTANCE_CUSTOM.y, 0..1), bright at the
// mouth, then violet and blue, then a dark veil with stars left in it. The
// stars lie on the screen, so puffs overlap into one sky instead of each
// carrying its own.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.03, 0.03, 0.11);
uniform vec3 blue : source_color = vec3(0.10, 0.17, 0.72);
uniform vec3 violet : source_color = vec3(0.38, 0.10, 0.62);
uniform vec3 starlight : source_color = vec3(0.72, 0.86, 1.0);
uniform float older = 0.0;     // starts this far spent already

varying float age;
varying float seed;

float star_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	return float(n >> 8u) * (1.0 / 16777215.0);
}

// Smooth at any scale; e_noise shows its grid in puffs this big.
float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(star_hash(i), star_hash(i + vec2(1.0, 0.0)), u.x), mix(star_hash(i + vec2(0.0, 1.0)), star_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float stars(vec2 p, float share) {
	vec2 id = floor(p);
	float pick = star_hash(id);
	vec2 at = vec2(star_hash(id + 31.0), star_hash(id + 77.0)) * 0.6 + 0.2;
	float r = 0.05 + 0.09 * star_hash(id + 5.0);
	float twinkle = 0.6 + 0.4 * sin(TIME * 7.0 + pick * 90.0);
	return step(pick, share) * (1.0 - smoothstep(r * 0.2, r, length(fract(p) - at))) * twinkle;
}

void vertex() {
	age = INSTANCE_CUSTOM.y;
	seed = fract(float(INSTANCE_ID) * 0.618034) * 37.0;
	float a = seed * 6.0 + age * 1.2 * (fract(seed) - 0.5);
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV - 0.5;
	float n = cloud_noise(p * 4.0 + seed + vec2(0.0, age * 2.0)) * 0.6 + cloud_noise(p * 10.0 - seed + vec2(age * 2.5, 0.0)) * 0.4;
	float shape = 1.0 - length(p) * 2.0 + (n - 0.5) * 1.2 - age * age * 0.6;
	float body = smoothstep(0.02, 0.5, shape) * (1.0 - smoothstep(0.55, 0.95, length(p) * 2.0));
	float fresh = 1.0 - clamp(age + older, 0.0, 1.0);
	vec3 cloud = mix(blue, violet, smoothstep(0.35, 0.65, cloud_noise(p * 2.0 + seed * 2.0)));
	vec3 col = mix(deep, cloud, clamp(shape * 0.8 + fresh * 0.45 - 0.1, 0.0, 1.0)) * 0.9;
	col = mix(col, starlight * 2.2, smoothstep(0.72, 1.0, fresh) * smoothstep(0.35, 0.8, shape));
	vec2 sky = VERTEX.xy / -VERTEX.z;
	col += starlight * (stars(sky * 26.0, 0.3) * 3.0 + stars(sky * 55.0 + 9.0, 0.25) * 1.6);
	ALBEDO = col;
	ALPHA = body * (1.0 - smoothstep(0.6, 1.0, age)) * smoothstep(0.0, 0.08, age) * 0.8 * smoothstep(0.8, 3.0, -VERTEX.z);
}
