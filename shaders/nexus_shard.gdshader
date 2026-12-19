// A flake breaking off the Hub's eroding edge (MemoryNexus crumbling):
// the same darkened marble, navy border and blue edge glow as the floor's
// fringe flakes (nexus_floor.gdshader). UV.x is 0 at the shard's centre and
// 1 on its rim and sides. `fade` (per instance, 0-1) eats it away in noisy
// specks whose edges flare, so it dissolves into glow.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.78, 0.6, 0.44, 1.0);
uniform vec4 glow_color : source_color = vec4(0.18, 0.48, 1.0, 1.0);
uniform float glow_energy = 3.0;
instance uniform float fade = 0.0;
instance uniform float seed = 0.0;

varying vec3 local_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos.xz + vec2(seed * 17.0, seed * 31.0);
	float n = vnoise(p * 9.0) * 0.65 + vnoise(p * 23.0) * 0.35;
	// Dissolve: the rim goes first, then specks across the face.
	float eat = n * 0.8 + (1.0 - UV.x) * 0.2;
	float cut = fade * 1.05;
	if (eat < cut) discard;
	float burn = 1.0 - smoothstep(0.0, 0.08, eat - cut);

	vec3 marble = texture(albedo_tex, p * 0.45).rgb * tint.rgb;
	vec3 col = marble * 0.18 + vec3(0.0, 0.02, 0.06);
	float border = smoothstep(0.8, 0.94, UV.x);
	col = mix(col, vec3(0.01, 0.03, 0.09), border);
	float pulse = 0.85 + 0.15 * sin(TIME * 1.3 + seed * 25.0);
	vec3 emit = glow_color.rgb * glow_energy * (border * 0.9 * pulse + burn * step(0.001, fade) * 1.4 + fade * 0.12);

	ALBEDO = col;
	ROUGHNESS = 0.8;
	EMISSION = emit;
}
