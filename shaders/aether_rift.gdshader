shader_type spatial;
// A tear in the air (AetherRift): a jagged vertical wound on a flat quad.
// Inside it, layered at different depths so it shifts like a window as the
// camera moves: a blue and violet nebula, stars and crystal facets. A
// white-hot broken edge, then a falling-off glow with thin cracks running
// through the air around it. `open` 0 is a hairline, 1 fully torn.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.56, 0.36, 1.0);
uniform vec3 color_deep : source_color = vec3(0.12, 0.28, 0.95);
uniform float open = 0.0;
// Brief surge as something steps through.
uniform float flare = 0.0;
uniform float alpha = 1.0;
uniform float seed = 0.0;
// Size of the quad in metres, and half the tear's height and width.
uniform vec2 quad_size = vec2(5.0, 6.0);
uniform vec2 tear_half = vec2(0.95, 2.35);

varying vec3 local_pos;
varying vec3 local_cam;

// Integer lattice hash: the float one tears into blocks under Forward+.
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.07 + vec2(3.1, 7.7);
		a *= 0.5;
	}
	return v;
}

// Straight-edged zigzag, -1..1: broken glass rather than smoke.
float jag(float y, float lane) {
	float i = floor(y);
	return mix(hash(vec2(i, lane)), hash(vec2(i + 1.0, lane)), fract(y)) * 2.0 - 1.0;
}

// Distance to the nearest cell border, and that cell's id.
vec2 facets(vec2 p) {
	vec2 cell = floor(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 at = c + vec2(hash(c), hash(c + vec2(37.0, 11.0)));
			float d = distance(p, at);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash(c + vec2(5.0, 71.0));
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}

float stars(vec2 p, float t) {
	vec2 c = floor(p);
	vec2 at = vec2(hash(c), hash(c + vec2(19.0, 47.0))) * 0.7 + 0.15;
	float lit = step(0.72, hash(c + vec2(83.0, 3.0)));
	float twinkle = 0.6 + 0.4 * sin(t * 3.0 + hash(c + vec2(9.0, 9.0)) * 40.0);
	return lit * twinkle * smoothstep(0.13, 0.0, distance(fract(p), at));
}

void vertex() {
	local_pos = VERTEX;
	local_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	float t = mod(TIME, 600.0);
	vec2 p = local_pos.xy;
	float v = clamp(p.y / tear_half.y, -1.0, 1.0);
	float s = floor(seed);

	// The tear: a wandering centre line, each side broken on its own.
	float centre = jag(p.y * 1.1 + 40.0, s) * 0.22;
	float side = p.x < centre ? 1.0 : 2.0;
	float edge = jag(p.y * 2.6 + 90.0, s + side) * 0.22 + jag(p.y * 7.0 + 160.0, s + side + 4.0) * 0.09;
	float breathe = 1.0 + 0.05 * sin(t * 2.1) + flare * 0.18;
	float taper = pow(max(1.0 - v * v, 0.0), 0.75);
	float width = max(tear_half.x * open * breathe * taper * (1.0 + edge * 1.6), 0.0) + 0.012 * step(abs(p.y), tear_half.y);
	float height = tear_half.y * mix(0.45, 1.0, open);
	width *= smoothstep(height, height * 0.8, abs(p.y));
	float d = length(vec2(max(abs(p.x - centre) - width, 0.0), max(abs(p.y) - height, 0.0)));
	float depth_in = width - abs(p.x - centre);

	// Through the tear: each layer sits further behind the quad.
	vec3 dir = normalize(local_pos - local_cam);
	vec2 slope = dir.xy / max(abs(dir.z), 0.2);
	vec2 near_p = p + slope * 0.7;
	vec2 mid_p = p + slope * 2.2;
	vec2 far_p = p + slope * 6.0;
	float cloud = fbm(mid_p * 0.75 + vec2(t * 0.05, -t * 0.09) + s);
	float wisps = fbm(mid_p * 1.9 - vec2(t * 0.07, t * 0.16) + cloud * 2.0);
	vec3 inside = mix(color_deep * 0.10, color_deep * 0.8, smoothstep(0.3, 0.7, cloud));
	inside += color * pow(smoothstep(0.35, 0.8, wisps), 2.0) * 1.5;
	inside += vec3(0.85, 0.9, 1.0) * (stars(far_p * 1.7, t) * 2.2 + stars(far_p * 3.4 + 17.0, t) * 1.1);
	vec2 cr = facets(near_p * 1.5 + s);
	inside += mix(color_deep, color, cr.y) * smoothstep(0.07, 0.0, cr.x) * 0.55;
	inside += color * step(0.8, cr.y) * 0.18;

	// The broken edge, white hot, inside and out.
	float lip = exp(-max(depth_in, 0.0) * 13.0) * step(0.0, depth_in);
	vec3 hot = mix(color, vec3(1.0), 0.7);
	inside += hot * lip * (2.4 + flare * 2.5);

	// Around it: glow, and cracks through the air that flicker on and off.
	float power = mix(0.4, 1.0, open) + flare * 0.7;
	float glow = exp(-d * mix(9.0, 2.6, open)) * 0.5 + exp(-d * 24.0) * 0.8;
	vec2 cr2 = facets(p * 1.25 + s * 3.0 + 20.0);
	float flick = 0.35 + 0.65 * step(0.45, hash(vec2(floor(t * 7.0), floor(p.y * 1.2) + s)));
	float crack = smoothstep(0.035, 0.0, cr2.x) * exp(-d * 2.3) * open * flick;
	float around = (glow + crack * 0.9) * power;

	// Nothing may reach the quad's border.
	vec2 border = 1.0 - smoothstep(vec2(0.7), vec2(1.0), abs(p) / (quad_size * 0.5));
	around *= border.x * border.y;

	float inner = smoothstep(-0.01, 0.01, depth_in) * step(abs(p.y), height);
	ALBEDO = mix(mix(color, hot, clamp(crack + exp(-d * 24.0), 0.0, 1.0)) * (1.2 + flare), inside, inner);
	ALPHA = clamp(mix(around, 1.0, inner), 0.0, 1.0) * alpha;
}
