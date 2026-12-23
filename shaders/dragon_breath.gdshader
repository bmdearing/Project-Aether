shader_type spatial;
// One billow of a dragon's breath, on a CPUParticles3D quad. Noise tears the
// puff apart as it ages (INSTANCE_CUSTOM.y, 0..1): white-hot, then its
// colour, then a dark rag of smoke. Mixed, not added, so it stays solid in
// daylight.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/spell_energy.gdshaderinc"

uniform vec3 hot : source_color = vec3(1.0, 0.85, 0.5);
uniform vec3 mid : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 cool : source_color = vec3(0.35, 0.05, 0.02);
uniform vec3 smoke : source_color = vec3(0.07, 0.06, 0.06);
uniform float intensity = 1.5;
uniform float older = 0.0;     // starts this far burnt already

varying float age;
varying float seed;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	seed = fract(float(INSTANCE_ID) * 0.618034) * 37.0;
	float a = seed * 6.0 + age * 1.6 * (fract(seed) - 0.5);
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV - 0.5;
	float n = e_noise(p * 5.0 + seed + vec2(0.0, age * 3.0)) * 0.55 + e_noise(p * 11.0 - seed + vec2(age * 4.0, 0.0)) * 0.3 + e_noise(p * 23.0 + seed) * 0.15;
	float shape = 1.0 - length(p) * 2.0 + (n - 0.5) * 1.3 - age * age * 0.75;
	float body = smoothstep(0.02, 0.3, shape) * (1.0 - smoothstep(0.7, 0.98, length(p) * 2.0));
	float heat = clamp(shape * 1.1 + 0.55 - (age + older) * 1.35, 0.0, 1.0);
	vec3 col = heat > 0.6 ? mix(mid, hot, (heat - 0.6) * 2.5) : mix(cool, mid, heat / 0.6);
	col *= intensity * (0.5 + heat);
	col = mix(col, smoke, smoothstep(0.55, 1.0, age) * (1.0 - heat));
	ALBEDO = col;
	ALPHA = body * (1.0 - smoothstep(0.7, 1.0, age)) * smoothstep(0.0, 0.06, age) * 0.92 * smoothstep(0.8, 3.0, length(VERTEX));
}
