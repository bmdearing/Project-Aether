shader_type spatial;
// Flowing water for rivers and streams (WaterBuilder). UV.x runs along the
// flow in metres, UV.y across the channel (0..1); the banks fade out and two
// noise layers scroll downstream for ripples and glints.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.07, 0.2, 0.24, 0.86);
uniform vec4 shallow_color : source_color = vec4(0.22, 0.42, 0.4, 0.62);
uniform float depth = 1.0; // 1 = river, 0 = shallow stream or ford
uniform float flow_speed = 0.6;
uniform float ripple_scale = 0.35;
// Still water (sea, pools): ripples from world position instead of the
// strip's along/across UVs, which only vary one way on a flat sheet.
uniform bool world_ripples = false;
// Shores: a band of broken white foam along the faded edge (UV.y near 0).
uniform float foam = 0.0;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Integer lattice hash: a float sin-hash tears into blocks at the large
// coordinates world-space ripples reach (Forward+).
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) * (1.0 / 16777215.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 flow = vec2(UV.x * ripple_scale - TIME * flow_speed * ripple_scale, UV.y * 2.0);
	if (world_ripples) {
		flow = world_xz * ripple_scale * 0.6 + vec2(TIME * flow_speed, TIME * flow_speed * 0.7);
	}
	float n1 = noise(flow * 3.0);
	float n2 = noise(flow * 7.0 + vec2(TIME * 0.21, 3.7));
	float ripple = n1 * 0.6 + n2 * 0.4;
	float edge = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float centre = mix(0.35, 1.0, edge) * depth;
	vec4 water = mix(shallow_color, deep_color, centre);
	ALBEDO = water.rgb + vec3(pow(ripple, 6.0) * 0.6);
	ALPHA = water.a * mix(0.55, 1.0, edge);
	if (foam > 0.0) {
		float surf = 0.5 + 0.5 * sin(TIME * 0.9 + world_xz.x * 0.11 + world_xz.y * 0.07);
		float band = 1.0 - smoothstep(0.0, 0.07 + 0.05 * surf, UV.y);
		float broken = smoothstep(0.35, 0.75, noise(world_xz * 0.9 + vec2(TIME * 0.15, 0.0)));
		float f = band * mix(0.45, 1.0, broken) * foam;
		ALBEDO = mix(ALBEDO, vec3(0.93, 0.95, 0.94), f);
		ALPHA = mix(ALPHA, 0.9, f);
	}
	ROUGHNESS = 0.08 + ripple * 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	// Ripples tilt the normal a little so the sun catches them.
	NORMAL_MAP = normalize(vec3(n1 - 0.5, n2 - 0.5, 2.5)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.6;
}
