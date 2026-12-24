shader_type spatial;
// Map rocks (tools/blender/build_rocks.py), set up by RockTint. The model
// brings its own carving (paint and normal sheets); its colour is the map's
// cliff sheet, read blurred so the beds of colour carry over without the
// sheet's drawn cracks, and the map's ground settles on top and round the foot.

// R occlusion, G edge wear (0.5 = flat), B facet tone and cracks, A below 1 where Aether glows (ruins)
uniform sampler2D paint : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D carving : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform float stone_metres = 10.0;
// Mip of the cliff sheet that blurs its cracks and mortar away.
uniform float stone_blur = 5.0;
uniform vec4 stone_tint : source_color = vec4(1.0);
uniform float brightness = 1.25;
// Bones keep a colour of their own (alpha: how much), stained by the soil they lie in.
uniform vec4 own_color : source_color = vec4(0.0);
uniform float fine_amount : hint_range(0.0, 1.0) = 0.6;
uniform sampler2D ground : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground_metres = 4.0;
uniform vec4 ground_tint : source_color = vec4(1.0);
// How much ground lies on upward faces (moss, sand, snow), and how high it banks up.
uniform float cover : hint_range(0.0, 1.0) = 0.3;
uniform float bank = 0.18;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grit_strength = 0.35;
uniform vec4 glow_color : source_color = vec4(0.42, 0.16, 0.95, 1.0);
uniform float glow_energy = 1.3;

varying vec3 world_pos;
varying vec3 world_normal;
varying float foot;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	foot = world_pos.y - MODEL_MATRIX[3].y;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec4 sheet = texture(paint, UV);
	vec3 p = sheet.rgb;
	vec3 carved = texture(carving, UV).rgb;
	vec3 tn = carved * 2.0 - 1.0;
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * (TANGENT * tn.x + BINORMAL * tn.y + NORMAL * tn.z));

	vec3 w = pow(abs(world_normal), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 s = world_pos / stone_metres;
	vec3 rock = textureLod(stone, s.zy * vec2(1.0, -1.0), stone_blur).rgb * w.x
			+ textureLod(stone, s.xz, stone_blur).rgb * w.y
			+ textureLod(stone, s.xy * vec2(1.0, -1.0), stone_blur).rgb * w.z;
	// The sheet's fine texture, as light and dark only, at a rock's own scale.
	vec3 f = world_pos / (stone_metres * 0.42);
	vec3 fine_tone = texture(stone, f.zy).rgb * w.x + texture(stone, f.xz).rgb * w.y + texture(stone, f.xy).rgb * w.z;
	vec3 fine_mean = textureLod(stone, f.zy, 6.0).rgb * w.x + textureLod(stone, f.xz, 6.0).rgb * w.y + textureLod(stone, f.xy, 6.0).rgb * w.z;
	rock *= mix(1.0, clamp(dot(fine_tone, vec3(0.333)) / max(dot(fine_mean, vec3(0.333)), 0.02), 0.8, 1.45), fine_amount);
	rock *= stone_tint.rgb * brightness;

	if (own_color.a > 0.0) {
		float grime = value_noise(world_pos.xz * 3.1 + world_pos.y * 2.0);
		vec3 ivory = own_color.rgb * mix(vec3(0.62, 0.5, 0.36), vec3(1.0), smoothstep(-0.05, 0.5, foot + (grime - 0.5) * 0.45));
		rock = mix(rock, ivory, own_color.a);
	}

	float ao = p.r;
	float edge = (p.g - 0.5) * 2.0;
	float tone = (p.b - 0.5) * 2.0;
	// Facets differ in value and a little in warmth; cracks sink to dark.
	rock *= 1.0 + tone * 0.55;
	rock = mix(rock, rock * vec3(1.06, 1.0, 0.92), clamp(tone, 0.0, 1.0));
	rock = mix(rock, rock * vec3(0.9, 0.97, 1.08), clamp(-tone, 0.0, 1.0));
	// Worn edges catch the light, creases hold dirt.
	rock = mix(rock, rock * 1.45 + 0.03, smoothstep(0.08, 0.7, edge) * 0.75);
	rock *= mix(1.0, 0.55, smoothstep(0.05, 0.7, -edge));
	rock *= mix(0.42, 1.0, ao);

	float ragged = value_noise(world_pos.xz * 2.3 + world_pos.y) * 0.6 + value_noise(world_pos.xz * 7.0 - world_pos.y * 3.0) * 0.4;
	float lying = smoothstep(1.02 - cover * 0.6, 1.22 - cover * 0.6, n.y + (ragged - 0.5) * 0.45 + (1.0 - ao) * 0.15 - max(edge, 0.0) * 0.25);
	lying *= step(0.001, cover);
	float banked = 1.0 - smoothstep(0.0, bank, foot - ragged * bank * 0.8);
	float g = max(lying, banked * 0.85);
	vec3 gw = pow(abs(world_normal), vec3(3.0));
	gw /= gw.x + gw.y + gw.z;
	vec3 u = world_pos / ground_metres;
	vec3 soil = texture(ground, u.zy).rgb * gw.x + texture(ground, u.xz).rgb * gw.y + texture(ground, u.xy).rgb * gw.z;
	soil *= ground_tint.rgb * mix(0.6, 1.0, ao);
	ALBEDO = mix(rock, soil, g);
	float lit = clamp((0.97 - sheet.a) / 0.7, 0.0, 1.0);
	if (lit > 0.0) {
		// A slow swell runs up the slot; the foot stays dimmer.
		float swell = 0.62 + 0.38 * sin(world_pos.y * 2.2 - TIME * 0.9);
		swell *= 0.45 + 0.75 * value_noise(vec2(world_pos.x + world_pos.z, world_pos.y * 1.5 - TIME * 0.25) * 4.0);
		ALBEDO = mix(ALBEDO, glow_color.rgb * 0.3, lit);
		EMISSION = glow_color.rgb * lit * swell * glow_energy;
	}

	float cam = length(CAMERA_POSITION_WORLD - world_pos);
	vec3 fine = (texture(grit, world_pos.zy).rgb * w.x + texture(grit, world_pos.xz).rgb * w.y + texture(grit, world_pos.xy).rgb * w.z) * 2.0 - 1.0;
	tn.xy = tn.xy * mix(1.0, 0.45, g) + fine.xy * grit_strength * (1.0 - smoothstep(4.0, 12.0, cam));
	NORMAL_MAP = tn * 0.5 + 0.5;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = mix(0.88, 0.96, g) - max(edge, 0.0) * 0.12;
	SPECULAR = 0.35;
}
