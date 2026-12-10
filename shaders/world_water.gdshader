shader_type spatial;
// Campaign world water (WorldClipmap's water levels): the sea at 0 and the
// lakes and rivers of the water map. The surface sits at max(0, water map);
// where that is below the ground the terrain simply hides it.
// Shading follows river_water.gdshader: the bed seen through the surface goes
// to EMISSION (already lit), absorbed by colour along the real depth from the
// depth buffer; the surface itself only reflects (sky, sun, SSR), more at a
// glancing angle. Foam rims the shore.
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

uniform vec4 shallow_color : source_color = vec4(0.16, 0.36, 0.36, 0.6);
uniform vec4 deep_color : source_color = vec4(0.03, 0.12, 0.18, 1.0);
uniform float murk = 0.55;
uniform float ripple_scale = 0.3;

global uniform float water_rain;

varying vec3 v_world;

float water_level(vec2 xz) {
	vec2 uv = xz / world_mpp + world_px * 0.5 - 0.5;
	vec2 i = floor(uv);
	vec2 t = uv - i;
	ivec2 ii = ivec2(i);
	float a = mix(texelFetch(world_water, world_wrap(ii), 0).r, texelFetch(world_water, world_wrap(ii + ivec2(1, 0)), 0).r, t.x);
	float b = mix(texelFetch(world_water, world_wrap(ii + ivec2(0, 1)), 0).r, texelFetch(world_water, world_wrap(ii + ivec2(1, 1)), 0).r, t.x);
	return max(mix(a, b, t.y), 0.0);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 rel = wp.xz - level_center;
	float cheb = max(abs(rel.x), abs(rel.y));
	float morph = clamp((cheb - morph_start) / max(level_half - spacing - morph_start, 0.001), 0.0, 1.0);
	vec2 odd = mod(round(rel / spacing), 2.0);
	vec2 xz = wp.xz - odd * spacing * morph;
	float h = water_level(xz + world_offset);
	VERTEX.xz -= odd * spacing * morph;
	VERTEX.y = h;
	v_world = vec3(xz.x, h, xz.y);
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
	if (cut_under_ground && world_ground(v_world.xz + world_offset) > v_world.y + 0.3) {
		discard;
	}
	vec2 p = v_world.xz + tex_offset;
	float dist = length(VERTEX);
	// Ripples fade with distance so far water reads as a calm sheet, not noise.
	float near = 1.0 - smoothstep(60.0, 400.0, dist);
	vec2 drift = vec2(0.6, 0.42);
	float s = ripple_scale * 1.7;
	vec3 o1 = noise_d((p - drift * TIME) * s);
	vec3 o2 = noise_d((p - drift * TIME * 1.3) * s * 2.3 + vec2(5.2, 1.3));
	vec3 o3 = noise_d(p * s * 5.1 + vec2(TIME * 0.31, -TIME * 0.23));
	vec2 slope = o1.yz * s * 0.18 + (o2.yz * s * 2.3 * 0.07 + o3.yz * s * 5.1 * 0.025) * near;
	// A broad swell, seen from far off as slow light and dark bands.
	vec3 sw = noise_d(p * 0.012 + vec2(TIME * 0.02, TIME * 0.013));
	slope += sw.yz * 0.012 * 0.25;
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
	float path = min(water_depth / cos_v, 200.0);

	vec3 body = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 3.0, water_depth));
	vec3 extinct = (vec3(1.08) - deep_color.rgb) * murk * (0.6 + shallow_color.a);
	vec3 trans = exp(-extinct * path);
	vec3 seen = textureLod(screen_tex, ruv, 0.0).rgb;
	float shallow_lit = (1.0 - smoothstep(0.0, 1.6, water_depth)) * near;
	if (shallow_lit > 0.02) {
		vec2 cp = (bed.xz + tex_offset) * 0.55 + n_world.xz * 0.6;
		float c = caustic(cp) * 0.6 + caustic(cp * 1.7 + 3.1) * 0.4;
		seen *= 1.0 + c * 0.5 * shallow_lit;
	}
	float ndv = clamp(dot(n_world, view_w), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
	vec3 under = seen * trans;
	vec3 scatter = body * (vec3(1.0) - trans);

	// Foam where the water meets the ground.
	float fn = noise(p * 1.3 + vec2(TIME * 0.2, -TIME * 0.13)) * 0.6 + noise(p * 3.7 - drift * TIME * 1.5) * 0.4;
	float contact = 1.0 - smoothstep(0.0, 0.25, water_depth);
	float f = clamp(contact * smoothstep(0.3, 0.7, fn) * 0.8 * near, 0.0, 1.0);

	ALBEDO = mix(scatter, vec3(0.9, 0.93, 0.93), f);
	EMISSION = under * (1.0 - fresnel) * (1.0 - f);
	ROUGHNESS = mix(0.03, 0.7, f);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.08, water_depth);
}
