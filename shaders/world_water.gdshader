shader_type spatial;
// Campaign world water (WorldClipmap's water levels): the sea at 0 and the
// lakes and rivers of the water map. The surface sits at max(0, water map);
// where that is below the ground the terrain simply hides it. Depth along the
// view ray (from the depth buffer) fades shallow water clear and deep water dark.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D world_water : filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 world_px = vec2(4000.0, 2000.0);
uniform float world_mpp = 32.0;
uniform vec2 world_offset;
uniform vec2 tex_offset;

uniform vec2 level_center;
uniform float spacing = 2.0;
uniform float level_half = 96.0;
uniform float morph_start = 80.0;
uniform bool has_inner = false;
uniform vec2 inner_center;
uniform float inner_half = 0.0;

uniform vec4 shallow_color : source_color = vec4(0.2, 0.42, 0.42, 1.0);
uniform vec4 deep_color : source_color = vec4(0.04, 0.13, 0.2, 1.0);
uniform float murk = 0.35;

varying vec3 v_world;

ivec2 wwrap(ivec2 p) {
	int w = int(world_px.x);
	return ivec2(((p.x % w) + w) % w, clamp(p.y, 0, int(world_px.y) - 1));
}

float water_level(vec2 xz) {
	vec2 uv = xz / world_mpp + world_px * 0.5 - 0.5;
	vec2 i = floor(uv);
	vec2 t = uv - i;
	ivec2 ii = ivec2(i);
	float a = mix(texelFetch(world_water, wwrap(ii), 0).r, texelFetch(world_water, wwrap(ii + ivec2(1, 0)), 0).r, t.x);
	float b = mix(texelFetch(world_water, wwrap(ii + ivec2(0, 1)), 0).r, texelFetch(world_water, wwrap(ii + ivec2(1, 1)), 0).r, t.x);
	return max(mix(a, b, t.y), 0.0);
}

float h21(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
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

float ripple(vec2 p, float t) {
	return vnoise(p * 0.35 + vec2(t * 0.11, t * 0.07)) * 0.6 + vnoise(p * 1.1 - vec2(t * 0.17, -t * 0.13)) * 0.3
			+ vnoise(p * 3.3 + vec2(-t * 0.3, t * 0.25)) * 0.1;
}

void fragment() {
	vec2 xz = v_world.xz + tex_offset;
	if (has_inner) {
		vec2 d = abs(v_world.xz - inner_center);
		if (max(d.x, d.y) < inner_half - 0.02) {
			discard;
		}
	}
	float t = TIME;
	float e = 0.15;
	float r0 = ripple(xz, t);
	vec3 rn = normalize(vec3(r0 - ripple(xz + vec2(e, 0.0), t), e * 4.0, r0 - ripple(xz + vec2(0.0, e), t)));
	NORMAL = normalize((VIEW_MATRIX * vec4(rn, 0.0)).xyz);

	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	sp.xyz /= sp.w;
	float thickness = max(length(sp.xyz) - length(VERTEX), 0.0);
	float absorb = 1.0 - exp(-thickness * murk);
	vec3 below = texture(screen_tex, SCREEN_UV + rn.xz * 0.012 * clamp(thickness, 0.0, 1.0)).rgb;
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 1.0, absorb));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 col = mix(below, water_col, clamp(absorb * 1.1, 0.0, 1.0));
	// A soft line of foam where the water meets the ground.
	float foam = (1.0 - smoothstep(0.0, 0.35, thickness)) * smoothstep(0.35, 0.7, vnoise(xz * 2.0 + t * 0.4));
	col = mix(col, vec3(0.85, 0.9, 0.92), foam * 0.6);
	ALBEDO = col * (1.0 - fres * 0.3);
	EMISSION = vec3(0.0);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	// The bed seen through it is already in col; only the very edge fades out.
	ALPHA = clamp(thickness * 6.0, 0.0, 1.0);
}
