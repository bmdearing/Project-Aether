shader_type spatial;
// Mist lying on low ground (SwampAir): one full-screen pass that walks each view ray through
// the air near the ground, up to whatever the ray hits. Dense in a thin layer over the land,
// with a much thinner haze above it that shows sunbeams. In the open world the land's height
// and kind come from the grass's map of the ground round the player; in a Figment the mist
// lies at one level and the banks stand out of it.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

uniform float amount = 0.0;       // 0 = none
uniform float height = 0.8;       // metres in which the mist thins to a third
uniform vec3 mist_color = vec3(0.6);
uniform vec3 sun_color = vec3(1.0);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform float beams = 0.0;
uniform float level = 0.0;        // ground height without a map
uniform vec2 noise_offset;        // the floating origin, wrapped to NOISE_METRES
uniform float reach = 85.0;

uniform bool has_field = false;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 field_at;
uniform float base_height;
uniform float layer_mist[24];     // per ground layer, how much lies on it

const float NOISE_METRES = 96.0;
const int STEPS = 14;
const float HAZE_TOP = 9.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float puffs(vec2 xz, float y) {
	vec2 at = (xz + noise_offset) / NOISE_METRES;
	float drift = TIME / NOISE_METRES;
	float broad = textureLod(noise, at * 2.0 + vec2(0.35, 0.12) * drift * 2.0, 0.0).r;
	float fine = textureLod(noise, at * 9.0 + vec2(-0.3, 0.4) * drift * 5.0 + y * 0.09, 0.0).r;
	return smoothstep(0.28, 0.78, broad * 0.68 + fine * 0.32);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = depth * 2.0 - 1.0;
#endif
	vec4 hit = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 seen = hit.xyz / hit.w;
	float far = min(length(seen), reach);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * seen);

	// Looking down from above, start where the ray comes into the layer.
	float start = 0.0;
	if (dir.y < -0.02) {
		float floor_y = has_field ? eye.y + dir.y * far : level;
		float top = floor_y + HAZE_TOP * (has_field ? 1.6 : 1.0);
		start = clamp((eye.y - top) / -dir.y, 0.0, far);
	} else if (!has_field && dir.y > 0.02) {
		far = min(far, max(level + HAZE_TOP - eye.y, 0.0) / dir.y);
	}

	float toward = max(dot(dir, to_sun), 0.0);
	float phase = 0.25 + 1.6 * pow(toward, 6.0);
	float jitter = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	float through = 1.0;
	vec3 light = vec3(0.0);
	float last = start;
	for (int i = 0; i < STEPS; i++) {
		float f = (float(i) + 1.0) / float(STEPS);
		// Shorter steps close by.
		float next = mix(start, far, mix(f, f * f, 0.6));
		float len = next - last;
		float t = last + len * jitter;
		last = next;
		vec3 p = eye + dir * t;
		float ground = level;
		float here = 1.0;
		if (has_field) {
			vec2 uv = (p.xz - field_at) / vec2(textureSize(field, 0));
			ground = textureLod(field, uv, 0.0).r + base_height;
			// Which ground it is, blended between texels by hand (the kind is a whole number).
			vec2 fp = p.xz - field_at - 0.5 + (jitter - 0.5) * 6.0;
			here = layer_mist[int(texelFetch(field, clamp(ivec2(fp), ivec2(0), textureSize(field, 0) - 1), 0).a + 0.5) & 31];
			if (here <= 0.0) {
				continue;
			}
		}
		float up = max(p.y - ground, 0.0);
		float low = 0.0;
		if (up < height * 6.0) {
			float thick = puffs(p.xz, p.y);
			low = exp(-up / (height * mix(0.5, 1.5, thick))) * mix(0.12, 1.0, thick) * 0.13;
		}
		float haze = exp(-up / 4.0) * 0.006;
		// The fight in front of you stays clear, and it ends before the ground map does.
		float dens = (low + haze) * here * amount * smoothstep(1.2, 9.0, t) * (1.0 - smoothstep(reach * 0.65, reach, t));
		float lit = 1.0;
		if (beams > 0.0 && dens > 0.0005) {
			// Gaps in the leaves, carried down along the light.
			vec2 q = p.xz - to_sun.xz / max(to_sun.y, 0.2) * up;
			lit = mix(1.0, smoothstep(0.42, 0.62, textureLod(noise, (q + noise_offset) / NOISE_METRES * 6.0, 0.0).r) * 1.9, beams);
		}
		float cut = 1.0 - exp(-dens * len);
		light += through * cut * (mist_color + sun_color * phase * lit);
		through *= 1.0 - cut;
	}
	float cover = 1.0 - through;
	ALPHA = min(cover, 0.82);
	ALBEDO = cover > 0.001 ? light / cover : vec3(0.0);
}
