shader_type spatial;
// Glacier ice (tools/blender/build_ice.py), set up by RockTint. Opaque: the depth is
// painted, with pale fractures and bubbles that slide under the surface as you move.
// Wears the rocks' sheets, and the map's snow on top and round the foot.

// R occlusion, G edge wear (0.5 = flat), B facet tone and cracks
uniform sampler2D paint : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D carving : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ground : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground_metres = 4.0;
uniform vec4 ground_tint : source_color = vec4(1.0);
uniform float cover : hint_range(0.0, 1.0) = 0.6;
uniform float bank = 0.2;
uniform vec3 deep : source_color = vec3(0.05, 0.22, 0.34);
uniform vec3 clear : source_color = vec3(0.26, 0.55, 0.68);
uniform vec3 rime : source_color = vec3(0.78, 0.88, 0.94);

varying vec3 world_pos;
varying vec3 world_normal;
varying float foot;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	foot = world_pos.y - MODEL_MATRIX[3].y;
}

float hash(vec3 p) {
	uvec3 q = uvec3(ivec3(p) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return float(h >> 8u) / 16777215.0;
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)));
	vec4 high = vec4(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)));
	vec4 m = mix(low, high, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}

// Pale sheets of fracture: flat planes through the ice, each broken off where the noise says.
float fracture(vec3 p, vec3 dir, float seed, float width) {
	float d = dot(p, dir) + (value_noise(p * 1.3 + seed) - 0.5) * 0.22;
	float line = 1.0 - smoothstep(0.0, width, abs(fract(d) - 0.5));
	return line * smoothstep(0.52, 0.72, value_noise(p * 0.9 + seed * 3.0));
}

void fragment() {
	vec3 p = texture(paint, UV).rgb;
	vec3 tn = texture(carving, UV).rgb * 2.0 - 1.0;
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * (TANGENT * tn.x + BINORMAL * tn.y + NORMAL * tn.z));
	float ao = p.r;
	float edge = (p.g - 0.5) * 2.0;
	float tone = (p.b - 0.5) * 2.0;

	vec3 look = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 into = refract(look, n, 0.76);
	float cam = length(CAMERA_POSITION_WORLD - world_pos);
	float near = 1.0 - smoothstep(14.0, 40.0, cam);

	// Thin and worn places let the light through; the body of the ice is deep.
	float thin = clamp(0.42 + tone * 0.5 + max(edge, 0.0) * 0.8 + (value_noise(world_pos * 0.9) - 0.5) * 0.5, 0.0, 1.0);
	vec3 ice = mix(deep, clear, thin);
	float inner = fracture(world_pos + into * 0.1, vec3(0.74, 0.5, 0.33), 1.0, 0.012) * 0.7
			+ fracture(world_pos + into * 0.25, vec3(-0.42, 0.62, 0.8), 5.0, 0.03) * 0.45
			+ fracture(world_pos + into * 0.4, vec3(0.5, -0.35, 0.72), 9.0, 0.06) * 0.3;
	float bubbles = smoothstep(0.8, 0.95, value_noise((world_pos + into * 0.08) * vec3(24.0, 9.0, 24.0))) * smoothstep(0.45, 0.75, value_noise(world_pos * 1.7 + 3.0));
	ice = mix(ice, rime, clamp((inner + bubbles * 0.35) * near, 0.0, 0.6));

	// Rime in the cracks, along the edges, and in wind-blown patches.
	float blown = smoothstep(0.5, 0.85, value_noise(world_pos * vec3(1.3, 2.6, 1.3) + 11.0) * 0.7 + value_noise(world_pos * 9.0) * 0.3);
	float frost = clamp(smoothstep(0.1, 0.7, -tone) * 0.5 + smoothstep(0.08, 0.6, edge) * 0.6 + blown * 0.45, 0.0, 0.85);
	ice = mix(ice, rime, frost);
	ice *= mix(0.5, 1.0, ao);

	float ragged = value_noise(world_pos * vec3(2.3, 1.0, 2.3)) * 0.6 + value_noise(world_pos * 7.0) * 0.4;
	float lying = smoothstep(1.02 - cover * 0.6, 1.2 - cover * 0.6, n.y + (ragged - 0.5) * 0.4) * step(0.001, cover);
	float banked = 1.0 - smoothstep(0.0, bank, foot - ragged * bank * 0.8);
	float g = max(lying, banked * 0.9);
	vec3 w = pow(abs(world_normal), vec3(3.0));
	w /= w.x + w.y + w.z;
	vec3 u = world_pos / ground_metres;
	vec3 soil = texture(ground, u.zy).rgb * w.x + texture(ground, u.xz).rgb * w.y + texture(ground, u.xy).rgb * w.z;
	soil *= ground_tint.rgb * mix(0.65, 1.0, ao);

	ALBEDO = mix(ice, soil, g);
	// Light that has wandered through the ice, strongest where it is thin.
	BACKLIGHT = mix(clear * (0.25 + 0.35 * thin), vec3(0.0), g);
	tn.xy *= mix(1.0, 0.5, g);
	NORMAL_MAP = tn * 0.5 + 0.5;
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
	ROUGHNESS = mix(mix(0.14, 0.55, frost), 0.95, g);
	SPECULAR = mix(0.6, 0.3, g);
}
