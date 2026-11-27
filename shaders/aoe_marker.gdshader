shader_type spatial;
// Ground warning for an enemy area attack (BossTelegraph). A faint area with
// a bright outline; a wave front sweeps out from the origin and reaches the
// outline exactly when the attack lands (progress 1), leaving the area it
// has crossed filled behind it. Then a flash. Shapes, in the mesh's local
// XZ (origin at the circle centre / strip start / cone point, forward -Z):
// 0 circle (size_a radius), 1 strip (size_a length, size_b half width),
// 2 cone (size_a length, size_b half angle in radians).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.15, 1.0);
uniform int shape = 0;
uniform float size_a = 1.0;
uniform float size_b = 1.0;
uniform float progress = 0.0;
uniform float flash = 0.0;
uniform float hold = 0.0;
uniform float opacity = 1.0;

varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float d;       // 0 at the origin, 1 at the far edge
	float side;    // distance in to the nearest side edge, in metres
	if (shape == 0) {
		d = length(p) / size_a;
		side = (1.0 - d) * size_a;
	} else if (shape == 1) {
		d = -p.y / size_a;
		side = min(size_b - abs(p.x), min(-p.y, size_a + p.y));
	} else {
		d = length(p) / size_a;
		float ang = abs(atan(p.x, -p.y));
		side = min((size_b - ang) * length(p), (1.0 - d) * size_a);
	}
	if (d > 1.0 || d < 0.0 || side < 0.0) {
		discard;
	}
	float edge_w = 0.12;
	float outline = 1.0 - smoothstep(0.0, edge_w, side);
	float behind = step(d, progress);
	// Faint diagonal bands drifting outward inside the crossed area.
	float bands = 0.5 + 0.5 * sin((d * size_a - TIME * 1.5) * 6.2831);
	float front = exp(-pow((d - progress) * size_a / 0.18, 2.0)) * step(progress, 1.0);
	float trail = behind * smoothstep(progress - 0.35, progress, d) * 0.5;
	float a = 0.1 + behind * (0.16 + bands * 0.05) + trail * 0.25 + front * 0.75 + outline * 0.75;
	a = mix(a, 0.22 + 0.08 * sin(TIME * 5.0) + outline * 0.6, hold);
	a += flash * 0.55;
	vec3 col = tint.rgb * (1.0 + front * 1.6 + outline * 0.6 + flash * 1.5);
	ALBEDO = col;
	ALPHA = clamp(a * opacity * tint.a, 0.0, 1.0);
}
