shader_type spatial;
// Fountain water (assets/materials/building/water.tres). Vertex colour red 1 = falling
// sheet, scrolling down its UVs and broken into strands; 0 = still pool with ripples.
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec4 tint : source_color = vec4(0.10, 0.17, 0.22, 1.0);
uniform vec4 aether : source_color = vec4(0.34, 0.16, 0.72, 1.0);
uniform float glow = 0.16;

varying vec3 v_pos;

float hash(vec2 p) {
	ivec2 i = ivec2(p);
	uint h = uint(i.x) * 374761393u + uint(i.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float(h >> 8u) / 16777215.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_pos = VERTEX;
}

void fragment() {
	float fall = step(0.5, COLOR.r);
	// Falling: long strands racing down.
	vec2 s = vec2(UV.x * 64.0, UV.y * 1.7 - TIME * 2.6);
	float strand = vnoise(s) * 0.6 + vnoise(s * vec2(2.3, 1.7)) * 0.4;
	// Pool: rings running out from the middle, chopped by noise.
	float r = length(v_pos.xz);
	float ring = sin(r * 9.0 - TIME * 5.0 + vnoise(v_pos.xz * 2.0 + TIME * 0.4) * 5.0);
	float rip = vnoise(v_pos.xz * 5.0 + vec2(TIME * 0.7, -TIME * 0.5));
	float foam = mix(smoothstep(0.78, 1.05, rip + ring * 0.1) * 0.6, smoothstep(0.5, 0.95, strand) * 0.7, fall);
	vec3 violet = aether.rgb * (0.35 + 0.65 * vnoise(v_pos.xz * 0.9 + TIME * 0.15));
	ALBEDO = mix(tint.rgb, vec3(0.85, 0.9, 1.0), foam * 0.75);
	EMISSION = violet * glow * (1.0 - foam * 0.4);
	ALPHA = mix(0.86, 0.32 + 0.4 * smoothstep(0.2, 0.8, strand), fall);
	if (fall < 0.5) {
		vec2 out_dir = r > 0.01 ? v_pos.xz / r : vec2(0.0);
		vec3 n = normalize(vec3(-out_dir.x * cos(r * 9.0 - TIME * 5.0) * 0.12 + (rip - 0.5) * 0.25, 1.0, -out_dir.y * cos(r * 9.0 - TIME * 5.0) * 0.12 + (rip - 0.5) * 0.2));
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	}
	ROUGHNESS = mix(0.08, 0.35, foam);
	SPECULAR = 0.6;
}
