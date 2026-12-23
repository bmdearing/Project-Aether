shader_type spatial;
// Campaign world water (WorldClipmap's water levels): the sea at 0 and the
// lakes and rivers of the water map (tools/worldmap/water.py).
// Waves: a sum of travelling crests (sharp tops, flat troughs) that really
// move the surface: a full swell on open sea, a chop on lakes, almost none on
// rivers, fading out in the shallows and with distance. A slow warp and wave
// groups keep them from lining up into a grid. Rivers flow down the slope of
// the water map; their ripples and froth ride it in two crossfaded phases, so
// a bend never shears them apart. The bed seen through the surface goes to
// EMISSION, absorbed by colour along the real depth (depth buffer); the surface
// reflects sky, sun and SSR. Foam: breakers rolling up the shore, broken caps on
// high crests, froth in rapids. Far off, where the mesh is too coarse for a
// riverbank, world_terrain.gdshader paints the water and this one stays inside it.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://shaders/world_height.gdshaderinc"
#include "res://shaders/world_water_level.gdshaderinc"

uniform vec2 level_center;
uniform float spacing = 2.0;
uniform float level_half = 96.0;
uniform float morph_start = 80.0;
uniform bool has_inner = false;
uniform vec2 inner_center;
uniform float inner_half = 0.0;

uniform vec4 crest_color : source_color = vec4(0.08, 0.42, 0.36, 1.0);
uniform float murk = 0.8;       // rivers and lakes
uniform float sea_murk = 0.34;
// Wind: where the swell comes from (radians) and how big it is (sea).
uniform float wind_angle = 0.4;
uniform float sea_waves = 1.0;
uniform float lake_waves = 0.22;
uniform float river_waves = 0.06;

global uniform float water_rain;

varying vec3 v_world;      // local xz, wave-free surface height
varying float v_amp;       // wave size here
varying vec2 v_flow;       // river current, m/s
varying float v_wave;      // wave height, -1..1 of v_amp
varying float v_depth;     // still water over the ground
varying float v_slope;     // fall of a river, metres per metre
varying float v_sea;       // 1 = the sea

// Integer lattice hash (a float sin-hash tears into blocks at large coordinates).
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

// Eight crests: wavelength (m), height (m), direction off the wind.
const int WAVE_COUNT = 8;
const vec3 WAVES[8] = vec3[](vec3(91.0, 0.5, 0.15), vec3(61.0, 0.4, -0.35), vec3(43.0, 0.27, 0.6), vec3(29.0, 0.18, -0.85),
		vec3(19.0, 0.12, 0.95), vec3(12.3, 0.07, -0.2), vec3(8.1, 0.04, 1.4), vec3(5.3, 0.022, -1.2));
const float SHARP = 1.6;
const float WAVE_TOP = 1.25;    // height that counts as a full crest

// Height and slope of the waves at p (world metres). Each fades out from `reach`
// of its wavelengths away; the mesh carries them less far than the shading does.
vec3 waves(vec2 p, float t, float amp, float dist, float reach) {
	vec3 out_h = vec3(0.0);
	if (amp <= 0.001) {
		return out_h;
	}
	// Bent crests, and sets of bigger and smaller waves passing through.
	vec2 q = p + (vec2(noise(p / 130.0), noise(p / 130.0 + 37.0)) - 0.5) * 34.0;
	vec2 wind = vec2(cos(wind_angle), sin(wind_angle));
	float sets = 0.45 + 1.1 * noise(p / 210.0 - wind * t * 0.025);
	for (int i = 0; i < WAVE_COUNT; i++) {
		vec3 w = WAVES[i];
		float fade = 1.0 - smoothstep(w.x * reach, w.x * reach * 2.6, dist);
		if (fade <= 0.0) continue;
		float a = wind_angle + w.z;
		vec2 d = vec2(cos(a), sin(a));
		float k = 6.28318 / w.x;
		float c = sqrt(9.8 / k);
		float ph = k * (dot(d, q) - c * t);
		float e = exp(SHARP * (sin(ph) - 1.0));
		float A = w.y * amp * fade * (i < 4 ? sets : 1.0);
		out_h.x += A * (e * 2.0 - 1.0);
		out_h.yz += A * 2.0 * e * SHARP * cos(ph) * k * d;
	}
	return out_h;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 rel = wp.xz - level_center;
	float cheb = max(abs(rel.x), abs(rel.y));
	float morph = clamp((cheb - morph_start) / max(level_half - spacing - morph_start, 0.001), 0.0, 1.0);
	vec2 odd = mod(round(rel / spacing), 2.0);
	vec2 xz = wp.xz - odd * spacing * morph;
	vec2 ab = xz + world_offset;
	float h = water_level(ab);
	// Current: down the water surface's slope.
	vec2 sl = vec2(water_level(ab + vec2(12.0, 0.0)) - water_level(ab - vec2(12.0, 0.0)),
		water_level(ab + vec2(0.0, 12.0)) - water_level(ab - vec2(0.0, 12.0))) / 24.0;
	v_slope = length(sl);
	v_flow = v_slope > 0.0001 ? -sl / v_slope * clamp(sqrt(v_slope) * 14.0, 0.35, 3.0) : vec2(0.0);
	v_depth = h - world_ground(ab);
	v_sea = h < 0.05 ? 1.0 : 0.0;
	float kind = h < 0.05 ? sea_waves : mix(lake_waves, river_waves, smoothstep(0.0001, 0.001, v_slope));
	v_amp = kind * smoothstep(0.2, 9.0, v_depth);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 wv = waves(ab, TIME, v_amp, dist, 5.0);
	VERTEX.xz -= odd * spacing * morph;
	VERTEX.y = h + wv.x;
	v_world = vec3(xz.x, h, xz.y);
	v_wave = v_amp > 0.001 ? wv.x / (v_amp * WAVE_TOP) : 0.0;
}

vec3 noise_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	float k = a - b - c + d;
	return vec3(a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y, du.x * (b - a + k * u.y), du.y * (c - a + k * u.x));
}

// Ripple slope of a patch of surface that has drifted by `d`; the finer ones go with distance.
vec2 ripples(vec2 p, vec2 d, float t, float near, float mid) {
	vec2 s = noise_d((p - d) * 0.45).yz * 0.054 * mix(0.15, 1.0, mid);
	if (mid > 0.0) {
		s += noise_d((p - d * 1.35) * 1.1 + vec2(5.2, 1.3)).yz * 0.066 * mid;
	}
	if (near > 0.0) {
		s += noise_d((p - d * 0.6) * 2.9 + vec2(t * 0.41, -t * 0.33)).yz * 0.064 * near;
		s += noise_d((p - d * 0.6) * 7.3 - vec2(t * 0.6, t * 0.47) + vec2(3.1, 8.7)).yz * 0.05 * near;
	}
	return s;
}

vec2 rain_rings(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 slope = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float h = hash(c);
			vec2 centre = c + vec2(hash(c + 17.3), hash(c + 41.9));
			float age = fract(t * 0.9 + h);
			vec2 d = p - centre;
			float r = length(d);
			float ring = r - age * 0.9;
			float wave = sin(ring * 26.0) * exp(-ring * ring * 60.0) * (1.0 - age) * (1.0 - age);
			slope += wave * d / max(r, 0.001);
		}
	}
	return slope;
}

float caustic(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = vec2(hash(i + o), hash(i + o + 31.7));
			h = 0.5 + 0.4 * sin(TIME * 0.7 + 6.2831 * h);
			float d = length(o + h - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return 1.0 - smoothstep(0.0, 0.18, d2 - d1);
}

vec3 world_at(vec2 uv, mat4 inv_proj, mat4 inv_view) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	return (inv_view * vec4(v.xyz, 1.0)).xyz;
}

void fragment() {
	if (has_inner) {
		vec2 dd = abs(v_world.xz - inner_center);
		if (max(dd.x, dd.y) < inner_half - 0.02) {
			discard;
		}
	}
	vec2 ab = v_world.xz + world_offset;
	// The true shoreline, pixel by pixel: a coarse mesh would cut it in steps. It also hides
	// water that would sit under the ground (seen from inside a cave).
	float still = v_depth;
	if (v_depth < 3.0 + spacing) {
		still = water_level(ab) - world_ground(ab);
		if (still < (spacing > 3.0 ? 0.0 : -0.3 - v_amp)) {
			discard;
		}
	}
	vec2 p = v_world.xz + tex_offset;
	float dist = length(VERTEX);
	float near = 1.0 - smoothstep(60.0, 260.0, dist);
	float mid = 1.0 - smoothstep(200.0, 900.0, dist);
	vec3 wv = waves(ab, TIME, v_amp, dist, 12.0);
	float fspeed = length(v_flow);
	float flowing = smoothstep(0.05, 0.35, fspeed);
	vec2 wind = vec2(cos(wind_angle), sin(wind_angle));
	vec2 rip = vec2(0.0);
	// How far the current has carried each of the two phases, and how much of each shows.
	float pa = fract(TIME / 5.0);
	float pb = fract(TIME / 5.0 + 0.5);
	float wb = abs(pa * 2.0 - 1.0);
	vec2 da = v_flow * (pa - 0.5) * 5.0;
	vec2 db = v_flow * (pb - 0.5) * 5.0;
	if (flowing < 1.0) {
		rip += ripples(p, wind * 0.5 * TIME, TIME, near, mid) * (1.0 - flowing);
	}
	if (flowing > 0.0) {
		rip += (ripples(p, da, TIME, near, mid) * (1.0 - wb) + ripples(p + 7.7, db, TIME, near, mid) * wb) * flowing
				* (1.0 + 1.5 * smoothstep(0.01, 0.08, v_slope));
	}
	// Gusts ruffle the open water in broad patches.
	float gust = noise(ab / 190.0 + wind * TIME * 0.02) * 0.6 + noise(ab / 57.0 - wind * TIME * 0.05) * 0.4;
	vec2 slope = wv.yz + rip * mix(1.0, 0.45 + 1.2 * gust, 1.0 - flowing);
	if (water_rain > 0.01) {
		slope += (rain_rings(p * 1.6, TIME) + rain_rings(p * 1.6 + vec2(0.5, 0.37), TIME + 0.5)) * 0.05 * water_rain * near;
	}
	slope *= mix(0.55, 1.0, mid);   // far waves average out
	vec3 n_world = normalize(vec3(-slope.x, 1.0, -slope.y));
	if (!FRONT_FACING) {
		n_world = -n_world;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float cos_v = max(abs(view_w.y), 0.06);
	float surface_lin = -VERTEX.z;
	vec3 wpos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;

	vec2 bend = (VIEW_MATRIX * vec4(n_world.x, 0.0, n_world.z, 0.0)).xy;
	vec2 ruv = SCREEN_UV + bend * 0.05 / max(surface_lin * 0.15, 1.0);
	vec3 bed = world_at(ruv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if ((VIEW_MATRIX * vec4(bed, 1.0)).z > VERTEX.z - 0.02) {
		ruv = SCREEN_UV;
		bed = world_at(ruv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	}
	float water_depth = max(wpos.y - bed.y, 0.0);
	float path = min(water_depth / cos_v, 300.0);

	vec3 body = water_body(max(water_depth, min(still, water_depth + 6.0)));
	vec3 extinct = (vec3(1.08) - deep_color.rgb) * mix(murk, sea_murk, v_sea) * (0.6 + shallow_color.a);
	// The sea takes the red out first.
	extinct *= mix(vec3(1.0), vec3(1.9, 0.8, 0.75), v_sea);
	vec3 trans = exp(-extinct * path);
	vec3 seen = textureLod(screen_tex, ruv, 0.0).rgb;
	float shallow_lit = (1.0 - smoothstep(0.0, 2.5, water_depth)) * near;
	if (shallow_lit > 0.02) {
		vec2 cp = (bed.xz + tex_offset) * 0.45 + n_world.xz * 0.8 - wind * TIME * 0.1;
		float c = caustic(cp) * 0.6 + caustic(cp * 1.7 + 3.1) * 0.4;
		seen *= 1.0 + c * 0.9 * shallow_lit;
	}
	float ndv = clamp(dot(n_world, view_w), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
	vec3 under = seen * trans;
	vec3 scatter = body * (vec3(1.0) - trans);
	// Light through the thin tops of the crests, seen side on.
	scatter += crest_color.rgb * smoothstep(0.25, 1.1, v_wave) * (1.0 - ndv) * 0.32 * mid * v_amp;
	scatter *= mix(1.0, 0.82 + 0.36 * gust, v_sea);

	// Foam. Lace: the net of bubbles all of it is made of.
	float fn = noise(p * 0.9 + wind * TIME * 0.15) * 0.55 + noise(p * 2.7 - wind * TIME * 0.4) * 0.45;
	float f = 0.0;
	float film = min(still, water_depth);
	if (near > 0.0) {
		float lace = caustic(p * 1.5 + n_world.xz) * 0.6 + caustic(p * 3.4 + 5.0) * 0.4;
		// A thin wet edge everywhere, wider and breathing where waves reach.
		float wash = 0.5 + 0.5 * sin(TIME * 0.6 + noise(ab / 17.0) * 6.0);
		float edge = 1.0 - smoothstep(0.0, mix(0.1, 0.22 + 0.35 * wash, v_sea), film);
		f = edge * smoothstep(0.3, 0.6, fn + 0.15 * wash);
		// Breakers: lines of equal depth rolling in, trailing lace.
		if (v_sea > 0.5 && still < 4.5) {
			float ph = still * 1.7 + TIME * 0.5 + noise(ab / 26.0) * 5.0;
			float roll = fract(ph / 6.28318);
			float line = smoothstep(0.0, 0.05, roll) * (1.0 - smoothstep(0.05, 0.42, roll));
			float reach = smoothstep(0.08, 0.4, still) * (1.0 - smoothstep(1.8, 3.6, still)) * smoothstep(0.25, 0.55, noise(ab / 41.0 + TIME * 0.03));
			f = max(f, line * reach * smoothstep(0.35 - 0.3 * line, 0.85, fn * 0.6 + lace * 0.5));
		}
		// Caps torn off the highest crests.
		float cap = smoothstep(0.5, 1.05, v_wave + (fn - 0.5) * 0.7) * step(0.3, v_amp);
		f = max(f, cap * smoothstep(0.2, 0.8, lace * 0.6 + fn * 0.6));
		// Froth where a river runs steep.
		float rapid = smoothstep(0.02, 0.12, v_slope) * flowing;
		if (rapid > 0.0) {
			float fa = noise((p - da) * 0.8) * 0.5 + noise((p - da) * 2.3) * 0.5;
			float fb = noise((p - db) * 0.8 + 9.1) * 0.5 + noise((p - db) * 2.3 + 9.1) * 0.5;
			f = max(f, smoothstep(0.72 - 0.4 * rapid, 0.95 - 0.35 * rapid, mix(fa, fb, wb)) * rapid);
		}
	}
	f = clamp(f * near, 0.0, 1.0);

	ALBEDO = mix(scatter, vec3(0.92, 0.95, 0.95), f);
	EMISSION = under * (1.0 - fresnel) * (1.0 - f);
	// Waves too far to see still scatter the sun.
	ROUGHNESS = mix(mix(0.24, 0.05, mid) + 0.08 * gust * v_sea, 0.75, f);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = smoothstep(0.0, 0.08, water_depth);
}
