shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A Champion's aura on the ground: a bright rim at its reach, a slowly
// turning ring of dashes inside it, a faint fill toward the edge and a wave
// that rolls out from the Champion. Measured in world space, so the pattern
// doesn't turn when the Champion does.

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float radius = 10.0;
uniform float intensity = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float band(float d, float at, float width) {
	float x = (d - at) / width;
	return exp(-x * x);
}

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 p = world_pos.xz - NODE_POSITION_WORLD.xz;
	float d = length(p);
	if (d > radius + 0.4) {
		discard;
	}
	float a = atan(p.y, p.x) / TAU + 0.5;

	// Rim: a sharp line with a soft glow, breathing a little.
	float rim = band(d, radius - 0.05, 0.025) * 1.2 + band(d, radius - 0.06, 0.14) * 0.2;
	rim *= 0.85 + 0.15 * sin(TIME * 2.2);

	// Dashes of uneven length a little inside the rim, turning slowly.
	float n = floor(radius * 3.0);
	float s = a * n + TIME * 0.12 * n / radius;
	float cell = floor(s);
	float len = 0.35 + 0.4 * hash(cell);
	float dash = step(fract(s), len) * band(d, radius - 0.3, 0.035);
	// A finer counter-turning tick ring just outside the dashes.
	float t = a * n * 2.0 - TIME * 0.08 * n / radius;
	float tick = step(fract(t), 0.15) * band(d, radius - 0.18, 0.02) * 0.6;

	// Fill: rises toward the edge, with a wave rolling outward every few seconds.
	float fill = smoothstep(radius * 0.6, radius, d) * smoothstep(radius * 0.6, radius, d) * 0.015;
	float wave_at = fract(TIME * 0.33) * radius;
	float wave = band(d, wave_at, 0.25) * 0.05 * (1.0 - wave_at / radius) * step(0.8, d);

	float m = (rim + dash + tick + fill + wave) * intensity;
	ALBEDO = color.rgb * (1.0 + rim * 0.6);
	ALPHA = clamp(m, 0.0, 1.0);
}
