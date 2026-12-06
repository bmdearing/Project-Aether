shader_type spatial;
// Water for rivers, streams, pools, sea shallows and open ocean (WaterBuilder).
// The scene under the surface is read back and bent by the ripples, then
// absorbed by the water's depth along the view ray, so you see the bed
// looking down and mostly sky reflection at a glancing angle. The ground is
// flat under rivers and shallows, so their depth is a profile across the
// mesh (UV.y); the ocean's real depth comes from the depth buffer.
// Channels: UV.x runs downstream in metres, UV.y across (0..1), COLOR.rg the
// flow direction. Sheets and pools: UV.y 0 at the shore rising to 0.5.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.07, 0.2, 0.24, 0.86);
uniform vec4 shallow_color : source_color = vec4(0.22, 0.42, 0.4, 0.62);
uniform float depth = 1.0; // 1 = river, 0 = shallow stream or ford
uniform float flow_speed = 0.6;
uniform float ripple_scale = 0.35;
// Still water (sea, pools): ripples from world position, slow drift.
uniform bool world_ripples = false;
// Shores: a band of broken white foam along the faded edge (UV.y near 0).
uniform float foam = 0.0;
// Pretend depth at the deepest part of the profile, metres.
uniform float depth_m = 1.2;
// 0 channel (UV.y across), 1 rim (UV.y 0 at the edge, 0.5 open), 2 open water.
uniform int profile = 0;
// Channel width in metres (ripples keep their shape across it).
uniform float width_m = 9.0;
// Height of the surface over the flat ground under it: scene points closer
// to the surface than this are something standing in the water (foam ring).
uniform float floor_gap = 0.06;
// Overall murk: how fast light dies in the water.
uniform float murk = 1.0;
uniform float ripple_strength = 1.0;

global uniform float water_rain;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 world_pos;
varying vec2 flow_dir;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow_dir = COLOR.rg * 2.0 - 1.0;
}

// Integer lattice hash: a float sin-hash tears into blocks at the large
// coordinates world-space ripples reach (Forward+).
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

// Value noise with its gradient: (value, d/dx, d/dy).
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
	return vec3(a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y,
		du.x * (b - a + k * u.y),
		du.y * (c - a + k * u.x));
}

// Rain: rings spreading from random points in a 1 m grid. Returns a slope.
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

// Cell-edge caustics on the bed.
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
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 ndc = vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 ndc = vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	vec4 v = inv_proj * ndc;
	v.xyz /= v.w;
	return (inv_view * vec4(v.xyz, 1.0)).xyz;
}

void fragment() {
	// ---- Ripples: a height field's slope in pattern space, then in world.
	vec2 along = normalize(flow_dir + vec2(0.0001));
	vec2 across = vec2(-along.y, along.x);
	vec2 p;
	vec2 drift;
	if (world_ripples) {
		p = world_pos.xz;
		drift = vec2(1.0, 0.7) * flow_speed;
	} else {
		p = vec2(UV.x, UV.y * width_m);
		drift = vec2(flow_speed * 2.2, 0.0);
	}
	float s = ripple_scale * 1.7;
	// Three octaves; channels stretch theirs along the current.
	vec2 stretch = world_ripples ? vec2(1.0) : vec2(0.55, 1.0);
	vec3 o1 = noise_d((p - drift * TIME) * stretch * s);
	vec3 o2 = noise_d((p - drift * TIME * 1.3) * stretch * s * 2.3 + vec2(5.2, 1.3));
	vec3 o3 = noise_d(p * s * 5.1 + vec2(TIME * 0.31, -TIME * 0.23) + vec2(-drift.x * TIME * 2.0, 0.0));
	vec2 g = o1.yz * stretch * s * 0.18 + o2.yz * stretch * s * 2.3 * 0.07 + o3.yz * s * 5.1 * 0.025;
	g *= ripple_strength;
	vec2 slope = world_ripples ? g : g.x * along + g.y * across;
	if (water_rain > 0.01) {
		slope += rain_rings(world_pos.xz * 1.6, TIME) * 0.05 * water_rain;
		slope += rain_rings(world_pos.xz * 1.6 + vec2(0.5, 0.37), TIME + 0.5) * 0.05 * water_rain;
	}
	vec3 n_world = normalize(vec3(-slope.x, 1.0, -slope.y));
	if (!FRONT_FACING) {
		n_world = -n_world;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	// ---- How deep the water is here.
	float prof;
	if (profile == 0) {
		prof = pow(sin(3.14159 * clamp(UV.y, 0.0, 1.0)), 0.6);
	} else if (profile == 1) {
		prof = smoothstep(0.0, 0.5, UV.y);
	} else {
		prof = 1.0;
	}
	float edge = profile == 0 ? smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.9, UV.y) : (profile == 1 ? smoothstep(0.0, 0.08, UV.y) : 1.0);
	float fake_depth = depth_m * mix(0.25, 1.0, depth) * prof;

	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float cos_v = max(abs(view_w.y), 0.08);
	float surface_lin = -VERTEX.z;

	// Refraction: bend the screen lookup by the ripples, but never pick up
	// something in front of the surface.
	vec2 bend = (VIEW_MATRIX * vec4(n_world.x, 0.0, n_world.z, 0.0)).xy;
	vec2 ruv = SCREEN_UV + bend * 0.06 * clamp(fake_depth + 0.15, 0.0, 1.0) / max(surface_lin * 0.15, 1.0);
	vec3 bed = world_at(ruv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if ((VIEW_MATRIX * vec4(bed, 1.0)).z > VERTEX.z - 0.02) {
		ruv = SCREEN_UV;
		bed = world_at(ruv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	}
	float real_depth = max(world_pos.y - bed.y, 0.0);
	float water_depth = max(fake_depth, real_depth);
	float path = water_depth / cos_v;

	// Light dies by colour: red first, so deep water turns the style's tone.
	vec3 body = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 1.5, water_depth));
	vec3 extinct = (vec3(1.08) - deep_color.rgb) * murk * (0.6 + shallow_color.a);
	vec3 trans = exp(-extinct * path);
	vec3 seen = textureLod(screen_tex, ruv, 0.0).rgb;
	// Caustics where the bed is close.
	float shallow_lit = (1.0 - smoothstep(0.0, 1.6, water_depth)) * prof;
	if (shallow_lit > 0.02) {
		vec2 cp = bed.xz * 0.55 + n_world.xz * 0.6;
		float c = caustic(cp) * 0.6 + caustic(cp * 1.7 + 3.1) * 0.4;
		seen *= 1.0 + c * 0.55 * shallow_lit;
	}

	// Fresnel: how much of the sky the surface shows at this angle.
	float ndv = clamp(dot(n_world, view_w), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);

	vec3 under = seen * trans;
	vec3 scatter = body * (vec3(1.0) - trans);

	// ---- Foam: shores (UV), the current along the banks, and a ring around
	// anything standing in the water.
	float f = 0.0;
	float fn = noise(world_pos.xz * 1.3 + vec2(TIME * 0.2, -TIME * 0.13)) * 0.6 + noise(world_pos.xz * 3.7 - drift * TIME * 1.5) * 0.4;
	if (foam > 0.0) {
		float surf = 0.5 + 0.5 * sin(TIME * 0.9 + world_pos.x * 0.11 + world_pos.z * 0.07);
		float band = 1.0 - smoothstep(0.0, 0.07 + 0.05 * surf, UV.y);
		float wash = (1.0 - smoothstep(0.0, 0.03, abs(UV.y - (0.09 + 0.06 * surf)))) * 0.5;
		f = max(f, (band + wash) * smoothstep(0.3, 0.7, fn) * foam);
	}
	if (profile == 0 && !world_ripples) {
		float bank = 1.0 - smoothstep(0.0, 0.09, min(UV.y, 1.0 - UV.y));
		f = max(f, bank * smoothstep(0.45, 0.8, fn) * flow_speed * 0.9);
	}
	float contact = 1.0 - smoothstep(0.0, floor_gap * 0.55, real_depth);
	contact *= step(real_depth, floor_gap * 0.8);
	f = max(f, contact * smoothstep(0.25, 0.65, fn) * 0.85);
	f = clamp(f, 0.0, 1.0);

	ALBEDO = mix(scatter, vec3(0.9, 0.93, 0.93), f);
	EMISSION = under * (1.0 - fresnel) * (1.0 - f);
	ROUGHNESS = mix(0.04, 0.7, f);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	// Melt into the ground at the very rim.
	ALPHA = mix(edge, 1.0, f * edge);
}
