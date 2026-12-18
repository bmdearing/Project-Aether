shader_type canvas_item;
render_mode blend_add, unshaded;

// Item card header for the top rarities: motes born at the top border drift
// down across the name block's colour wash and fade out before its end.
// mode 0 Celestial: cold star points that twinkle on a four-point cross.
// mode 1 Divine: warm embers under faint light shafts from the top edge.
// mode 2 Mythic: rose petals that sway as they fall, and a slow sheen.

uniform int mode = 0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 rect_size = vec2(300.0, 400.0);
// Pixels from the overlay's top to the end of the wash.
uniform float header_end = 60.0;

const int COUNT = 26;

// Integer lattice hash: float hashes tear under Forward+.
float hash1(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}

void fragment() {
	vec2 px = UV * rect_size;
	float end = max(header_end, 8.0);
	float depth = clamp(px.y / end, 0.0, 1.0);
	vec3 col = vec3(0.0);
	if (px.y > end) {
		COLOR = vec4(0.0);
	} else {
		vec3 base = tint.rgb;
		vec3 hot = mix(base, vec3(1.0), 0.55);
		// The top border glows faintly, so the motes seem to come out of it.
		col += hot * exp(-px.y * 0.45) * 0.35;
		if (mode == 1) {
			// Light shafts, drifting slowly sideways and dying with depth.
			float s = sin(px.x * 0.045 + TIME * 0.25) * sin(px.x * 0.11 - TIME * 0.4);
			col += base * smoothstep(0.35, 1.0, s) * (1.0 - depth) * 0.16;
		} else if (mode == 2) {
			// A soft diagonal sheen crossing the wash every few seconds.
			float band = fract((px.x + px.y * 1.6) / (rect_size.x + end * 1.6) - TIME * 0.09);
			col += hot * smoothstep(0.08, 0.0, abs(band - 0.5)) * (1.0 - depth) * 0.12;
		}
		for (int i = 0; i < COUNT; i++) {
			uint id = uint(i) * 3u + uint(mode) * 101u;
			float rx = hash1(id + 1u);
			float speed = 0.06 + 0.07 * hash1(id + 2u);
			float life = fract(TIME * speed + hash1(id + 3u));
			vec2 p = vec2(rx * rect_size.x, life * end);
			if (mode == 2) {
				p.x += sin(TIME * (0.6 + rx) + float(i)) * 6.0;
			} else {
				p.x += sin(TIME * 0.3 + float(i) * 1.7) * 1.5;
			}
			// Born bright at the border, gone before the wash ends.
			float fade = smoothstep(0.0, 0.06, life) * (1.0 - smoothstep(0.55, 1.0, life));
			vec2 d = px - p;
			float r = length(d);
			float glow = 0.0;
			if (mode == 0) {
				float tw = 0.55 + 0.45 * sin(TIME * (2.0 + 3.0 * rx) + float(i) * 2.3);
				float core = exp(-r * r * 0.9);
				float cross_ = exp(-abs(d.x) * 1.6) * exp(-d.y * d.y * 0.35) + exp(-abs(d.y) * 1.6) * exp(-d.x * d.x * 0.35);
				glow = (core + cross_ * 0.45 * tw) * tw;
				col += mix(hot, vec3(0.8, 0.9, 1.0), 0.5) * glow * fade;
			} else if (mode == 1) {
				float flick = 0.75 + 0.25 * sin(TIME * 7.0 + float(i) * 3.1);
				glow = exp(-r * r * 0.35) + exp(-r * 0.55) * 0.25;
				col += mix(hot, vec3(1.0, 0.92, 0.6), 0.4) * glow * fade * flick;
			} else {
				// An oval petal turning as it falls.
				float a = TIME * (0.8 + rx) + float(i);
				vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
				q.y *= 1.5 + 0.4 * sin(a * 0.7);
				glow = exp(-dot(q, q) * 0.22);
				col += mix(base, vec3(1.0, 0.82, 0.86), 0.45) * glow * fade * 0.85;
			}
		}
		COLOR = vec4(col * tint.a, 1.0);
	}
}
