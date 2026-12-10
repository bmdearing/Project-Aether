shader_type spatial;
// Campaign world water (WorldClipmap's water levels): the sea at 0 and the
// lakes and rivers of the water map.
// Waves: a sum of travelling crests (sharp tops, flat troughs) that really
// move the surface: a full swell on open sea, a chop on lakes, almost none on
// rivers, all fading out in the shallows and with distance. Rivers flow
// downhill: the slope of the water map sets the direction and speed their
// ripples and foam streaks drift. The bed seen through the surface goes to
// EMISSION, absorbed by colour along the real depth (depth buffer); the
// surface reflects sky, sun and SSR, glittering on fine ripples. Foam washes
// up the shore, caps the bigger crests and streaks fast rivers.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D world_water : filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://shaders/world_height.gdshaderinc"

uniform vec2 level_center;
uniform float spacing = 2.0;
uniform float level_half = 96.0;
uniform float morph_start = 80.0;
uniform bool has_inner = false;
uniform vec2 inner_center;
uniform float inner_half = 0.0;
// Near levels hide water that would sit under the ground (seen from inside a cave).
uniform bool cut_under_ground = false;

uniform vec4 shallow_color : source_color = vec4(0.05, 0.3, 0.33, 0.7);
uniform vec4 deep_color : source_color = vec4(0.012, 0.07, 0.17, 1.0);
uniform vec4 crest_color : source_color = vec4(0.08, 0.42, 0.36, 1.0);
uniform float murk = 0.75;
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

float water_level(vec2 xz) {
	vec2 uv = xz / world_mpp + world_px * 0.5 - 0.5;
	vec2 i = floor(uv);
	vec2 t = uv - i;
	ivec2 ii = ivec2(i);
	float a = mix(texelFetch(world_water, world_wrap(ii), 0).r, texelFetch(world_water, world_wrap(ii + ivec2(1, 0)), 0).r, t.x);
	float b = mix(texelFetch(world_water, world_wrap(ii + ivec2(0, 1)), 0).r, texelFetch(world_water, world_wrap(ii + ivec2(1, 1)), 0).r, t.x);
	return max(mix(a, b, t.y), 0.0);
}

// Five crests: wavelength (m), height (m), direction off the wind.
const vec3 WAVES[5] = vec3[](vec3(58.0, 0.55, 0.0), vec3(33.0, 0.32, -0.7), vec3(19.0, 0.18, 0.6), vec3(11.0, 0.09, -1.2), vec3(6.5, 0.045, 1.5));
const float SHARP = 1.6;

// Height and slope of the waves at p (world metres), each fading out past a
// few dozen of its wavelengths from the camera.
vec3 waves(vec2 p, float t, float amp, float dist) {
	vec3 out_h = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec3 w = WAVES[i];
		float fade = 1.0 - smoothstep(w.x * 6.0, w.x * 16.0, dist);
		if (fade <= 0.0) continue;
		float a = wind_angle + w.z;
		vec2 d = vec2(cos(a), sin(a));
		float k = 6.28318 / w.x;
		float c = sqrt(9.8 / k);
		float ph = k * (dot(d, p) - c * t);
		float e = exp(SHARP * (sin(ph) - 1.0));
		float A = w.y * amp * fade;
		out_h.x += A * (e * 2.0 - 1.0);
		vec2 g = A * 2.0 * e * SHARP * cos(ph) * k * d;
		out_h.yz += g;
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
	float slope = length(sl);
	v_flow = slope > 0.0002 ? -sl / slope * clamp(slope * 500.0, 0.3, 1.8) : vec2(0.0);
	float depth = h - world_ground(ab);
	float kind = h < 0.05 ? sea_waves : mix(lake_waves, river_waves, smoothstep(0.0003, 0.002, slope));
	v_amp = kind * smoothstep(0.2, 7.0, depth);
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 wv = waves(ab, TIME, v_amp, dist);
	VERTEX.xz -= odd * spacing * morph;
	VERTEX.y = h + wv.x;
	v_world = vec3(xz.x, h, xz.y);
	v_wave = v_amp > 0.001 ? wv.x / (v_amp * 1.2) : 0.0;
}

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
	if (cut_under_ground && world_ground(ab) > v_world.y + 0.3) {
		discard;
	}
	vec2 p = v_world.xz + tex_offset;
	float dist = length(VERTEX);
	float near = 1.0 - smoothstep(80.0, 500.0, dist);
	vec3 wv = waves(ab, TIME, v_amp, dist);
	// Ripples ride the current on rivers, the wind elsewhere.
	float fspeed = length(v_flow);
	vec2 drift = fspeed > 0.05 ? v_flow : vec2(cos(wind_angle), sin(wind_angle)) * 0.5;
	vec3 o1 = noise_d((p - drift * TIME) * 0.45);
	vec3 o2 = noise_d((p - drift * TIME * 1.35) * 1.1 + vec2(5.2, 1.3));
	vec3 o3 = noise_d(p * 2.9 + vec2(TIME * 0.41, -TIME * 0.33));
	vec3 o4 = noise_d(p * 7.3 - vec2(TIME * 0.6, TIME * 0.47) + vec2(3.1, 8.7));
	vec2 slope = wv.yz + (o1.yz * 0.45 * 0.12 + o2.yz * 1.1 * 0.06) * mix(0.35, 1.0, near)
		+ (o3.yz * 2.9 * 0.022 + o4.yz * 7.3 * 0.007) * near;
	if (water_rain > 0.01) {
		slope += (rain_rings(p * 1.6, TIME) + rain_rings(p * 1.6 + vec2(0.5, 0.37), TIME + 0.5)) * 0.05 * water_rain * near;
	}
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

	vec3 body = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.5, 6.0, water_depth));
	vec3 extinct = (vec3(1.08) - deep_color.rgb) * murk * (0.6 + shallow_color.a);
	vec3 trans = exp(-extinct * path);
	vec3 seen = textureLod(screen_tex, ruv, 0.0).rgb;
	float shallow_lit = (1.0 - smoothstep(0.0, 2.5, water_depth)) * near;
	if (shallow_lit > 0.02) {
		vec2 cp = (bed.xz + tex_offset) * 0.45 + n_world.xz * 0.8 - drift * TIME * 0.2;
		float c = caustic(cp) * 0.6 + caustic(cp * 1.7 + 3.1) * 0.4;
		seen *= 1.0 + c * 0.9 * shallow_lit;
	}
	float ndv = clamp(dot(n_world, view_w), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
	vec3 under = seen * trans;
	vec3 scatter = body * (vec3(1.0) - trans);
	// Light through the thin tops of the crests.
	float crest = smoothstep(0.2, 0.9, v_wave);
	scatter += crest_color.rgb * crest * 0.6;

	// Foam: washing up the shore, capping the high crests, streaking fast rivers.
	float fn = noise(p * 0.9 + drift * TIME * 0.3) * 0.55 + noise(p * 2.7 - drift * TIME * 0.8) * 0.45;
	float wash = 0.5 + 0.5 * sin(TIME * 0.7 - (ab.x * 0.6 + ab.y * 0.8) * 0.15);
	float shore = 1.0 - smoothstep(0.0, 0.3 + 0.9 * wash * (0.3 + v_amp), water_depth);
	float f = shore * smoothstep(0.35, 0.65, fn + 0.2 * wash);
	f = max(f, smoothstep(0.62, 0.95, v_wave) * smoothstep(0.45, 0.75, fn) * step(0.3, v_amp));
	if (fspeed > 0.6) {
		vec2 along = v_flow / fspeed;
		vec2 q = vec2(dot(p, along), dot(p, vec2(-along.y, along.x)));
		// Soft patches of froth carried downstream.
		float froth = noise(vec2(q.x * 0.18 - TIME * fspeed * 0.18, q.y * 0.45)) * 0.6 + noise(p * 1.7 - v_flow * TIME * 0.9) * 0.4;
		f = max(f, smoothstep(0.7, 0.88, froth) * smoothstep(0.7, 1.5, fspeed) * 0.45);
	}
	f = clamp(f * near, 0.0, 1.0);

	ALBEDO = mix(scatter, vec3(0.92, 0.95, 0.95), f);
	EMISSION = under * (1.0 - fresnel) * (1.0 - f);
	ROUGHNESS = mix(0.02, 0.75, f);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = smoothstep(0.0, 0.08, water_depth);
}
