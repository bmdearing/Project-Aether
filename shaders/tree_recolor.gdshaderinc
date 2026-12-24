// Palette recolour for the grove tree doodads (tools/blender/build_trees.py).
// The meshes carry painted light in their vertex colours. This keeps that light
// (the value) and replaces the colour with a 3-stop palette ramp, so one tree mesh
// serves every season or tileset. Set from TreePalette via TreeTint.

uniform vec3 shadow_color : source_color = vec3(0.10, 0.14, 0.06);
uniform vec3 mid_color : source_color = vec3(0.24, 0.42, 0.14);
uniform vec3 light_color : source_color = vec3(0.62, 0.78, 0.30);
// Painted value (0..1, sRGB-ish) that maps to the top of the ramp.
uniform float value_top = 0.8;
uniform float mid_point : hint_range(0.05, 0.95) = 0.5;
// Posterise the ramp into flat bands (0 = smooth). Stylised cel look.
uniform float bands : hint_range(0.0, 8.0, 1.0) = 0.0;
// Patchy blend toward accent_color across the mesh (e.g. red leaves in an autumn canopy).
uniform vec3 accent_color : source_color = vec3(0.7, 0.3, 0.1);
uniform float accent_amount : hint_range(0.0, 1.0) = 0.0;
uniform float accent_scale = 0.45;
// Per-instance shift so repeated trees in a grove differ.
uniform float instance_value_jitter : hint_range(0.0, 0.5) = 0.08;
uniform float instance_accent_jitter : hint_range(0.0, 1.0) = 0.3;
// Bright edge on silhouettes against the sky.
uniform float rim : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.8);
// Light coming through the leaves: how much of their light colour the undersides keep in shade.
uniform float through_light : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
// Wind: sideways sway in metres per metre of height above the model's origin.
uniform float sway = 0.0;
uniform float sway_speed = 1.2;
// Painted bark (tools/blender/bark_textures.py) wrapped round trunks and branches by the
// mesh's UVs. Paint: red value (mean 0.5), green height, blue a random number per ridge.
uniform bool use_bark = false;
uniform sampler2D bark_paint : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bark_strength : hint_range(0.0, 1.5) = 1.0;
uniform float bark_bump : hint_range(0.0, 2.0) = 1.0;
// How far ridges differ in colour: warm brown one way, cool grey the other.
uniform float bark_hues : hint_range(0.0, 1.0) = 0.5;
// Moss (or snow) at the foot, on top of roots and branches, thinning out up the trunk.
uniform vec3 growth_color : source_color = vec3(0.2, 0.28, 0.12);
uniform float growth : hint_range(0.0, 1.0) = 0.0;
// Height the moss at the foot climbs to, metres in the model.
uniform float growth_height = 1.6;

#ifdef LEAF_CARDS
// Cards of painted leaves (tools/blender/leaf_textures.py). Red: painted value, 0.6 on
// average. Blue / red: a random number per leaf. UV2: random number of the card, and how
// far along it (for the flutter), -1 on the solid cores.
uniform sampler2D leaf_sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Second and third colours of the crown: sunlit young leaves, and leaves in the shade.
uniform vec3 warm_color : source_color = vec3(0.6, 0.6, 0.15);
uniform vec3 cool_color : source_color = vec3(0.1, 0.35, 0.25);
uniform float hue_variety : hint_range(0.0, 1.0) = 0.6;
uniform float leaf_contrast : hint_range(0.0, 1.5) = 1.15;
uniform float flutter = 0.03;
// Cards seen edge on thin out instead of drawing as streaks (not for sprays and fronds).
uniform float edge_fade : hint_range(0.0, 1.0) = 0.0;
varying vec2 v_card;
#endif

varying float v_value;
varying float v_patch;
varying float v_inst;
varying vec3 v_opos;
varying vec3 v_onrm;

float lattice_hash3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(65536)) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	return float(n >> 8u) * (1.0 / 16777215.0);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(lattice_hash3(i), lattice_hash3(i + vec3(1, 0, 0)), u.x);
	float b = mix(lattice_hash3(i + vec3(0, 1, 0)), lattice_hash3(i + vec3(1, 1, 0)), u.x);
	float c = mix(lattice_hash3(i + vec3(0, 0, 1)), lattice_hash3(i + vec3(1, 0, 1)), u.x);
	float d = mix(lattice_hash3(i + vec3(0, 1, 1)), lattice_hash3(i + vec3(1, 1, 1)), u.x);
	return mix(mix(a, b, u.y), mix(c, d, u.y), u.z);
}

void vertex() {
	if (sway > 0.0) {
		float h = max(VERTEX.y, 0.0);
		// MultiMesh trees (WorldFlora) carry their own random number in custom data.
		float ph = INSTANCE_CUSTOM.y > 0.5 ? INSTANCE_CUSTOM.x * 40.0 : dot(NODE_POSITION_WORLD.xz, vec2(0.21, 0.17));
		float gust = sin(TIME * sway_speed + ph) + 0.4 * sin(TIME * sway_speed * 2.3 + ph * 1.7 + VERTEX.x);
		VERTEX.x += gust * sway * h;
		VERTEX.z += cos(TIME * sway_speed * 0.8 + ph) * 0.6 * sway * h;
	}
#ifdef LEAF_CARDS
	// Exported upside down: glTF flips v, so along the card is 1 - v and cores come back to -1.
	v_card = vec2(UV2.x, 1.0 - UV2.y);
	float fl = TIME * 2.6 + UV2.x * 40.0 + dot(NODE_POSITION_WORLD.xz, vec2(0.7, 0.4));
	// Tips sway to and fro in the wind; along the normal the whole crown would seem to breathe.
	VERTEX += vec3(sin(fl) + 0.4 * sin(fl * 2.3), 0.35 * sin(fl * 1.7), 0.7 * cos(fl * 0.8)) * flutter * max(v_card.y, 0.0);
#endif
	v_opos = VERTEX;
	v_onrm = NORMAL;
	vec3 painted = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	v_value = max(painted.r, max(painted.g, painted.b));
	v_patch = value_noise(VERTEX * accent_scale);
	v_inst = INSTANCE_CUSTOM.y > 0.5 ? INSTANCE_CUSTOM.x : lattice_hash3(NODE_POSITION_WORLD * 0.37 + vec3(11.0));
}

vec3 ramp(float t) {
	if (bands > 0.5) {
		t = (floor(t * bands) + 0.5) / bands;
	}
	return t < mid_point
		? mix(shadow_color, mid_color, t / mid_point)
		: mix(mid_color, light_color, (t - mid_point) / (1.0 - mid_point));
}

// Bumps a view-space normal by a tangent-space one, taking the tangents from the UVs.
vec3 bumped(vec3 n, vec3 pos, vec2 uv, vec3 bump) {
	vec3 px = dFdx(pos);
	vec3 py = dFdy(pos);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	vec3 t = a * ux.x + b * uy.x;
	vec3 v = a * ux.y + b * uy.y;
	float k = inversesqrt(max(max(dot(t, t), dot(v, v)), 1e-12));
	// Rows of the sheet run down as v grows, and its green points up.
	return normalize(t * k * bump.x - v * k * bump.y + n * max(bump.z, 0.05));
}

void fragment() {
	float value = v_value;
	float speckle = 0.0;
#ifdef LEAF_CARDS
	vec4 leaf = texture(leaf_sheet, UV);
	float one_leaf = 0.5;
	if (v_card.y > -0.5) {
		vec2 texel = UV * vec2(textureSize(leaf_sheet, 0));
		float mip = max(0.0, 0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))));
		// Smaller mips average the gaps in; without this far crowns would go bald.
		ALPHA = leaf.a * (1.0 + mip * 0.3);
		float facing = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW));
		ALPHA *= mix(1.0, smoothstep(0.08, 0.3, facing), edge_fade);
		ALPHA_SCISSOR_THRESHOLD = 0.45;
		vec3 painted = pow(max(leaf.rgb, vec3(0.0)), vec3(1.0 / 2.2));
		one_leaf = clamp((painted.b / max(painted.r, 0.02) - 0.5) * 2.0, 0.0, 1.0);
		value *= mix(1.0, painted.r / 0.6, leaf_contrast);
		speckle = one_leaf - 0.5;
	}
	// The shading normal belongs to the crown, not the card: keep it on the back too.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
#endif
	float t = clamp(value / value_top + (v_inst - 0.5) * 2.0 * instance_value_jitter, 0.0, 1.0);
	vec3 bark = vec3(0.5);
	if (use_bark) {
		// Through the ramp, not over it: furrows take the shadow colour, edges the light one.
		bark = texture(bark_paint, UV).rgb;
		t = clamp(t * mix(1.0, bark.r * 2.0, bark_strength), 0.0, 1.0);
	}
	vec3 col = ramp(t);
	float acc = accent_amount * clamp(v_patch * 1.6 - 0.3 + speckle * 1.1 + (v_inst - 0.5) * instance_accent_jitter, 0.0, 1.0);
	// The accent keeps the painted light: scale it by the ramp's relative brightness.
	float lum = dot(col, vec3(0.3, 0.55, 0.15)) / max(0.001, dot(mid_color, vec3(0.3, 0.55, 0.15)));
#ifdef LEAF_CARDS
	// Warm to cool: by leaf, by card, by tree, and by how much light the spot gets.
	float turn = speckle * 1.1 + (v_card.x - 0.5) * 0.9 + (v_inst - 0.5) * 1.0 + (v_value / value_top - 0.5) * 1.3;
	col = mix(col, warm_color * clamp(lum, 0.2, 1.7), clamp(turn, 0.0, 1.0) * hue_variety);
	col = mix(col, cool_color * clamp(lum, 0.2, 1.7), clamp(-turn, 0.0, 1.0) * hue_variety);
#endif
	col = mix(col, accent_color * clamp(lum, 0.25, 1.6), acc);
	if (use_bark) {
		col *= mix(1.0, 0.45 + bark.r * 1.1, bark_strength);
		float turn_b = (bark.b - 0.5) * 1.6 + (v_patch - 0.5) * 1.4 + (v_inst - 0.5) * 0.6;
		vec3 tint = turn_b > 0.0 ? vec3(1.22, 0.98, 0.74) : vec3(0.8, 0.98, 1.12);
		col *= mix(vec3(1.0), tint, clamp(abs(turn_b), 0.0, 1.0) * bark_hues);
		vec3 up = normalize(v_onrm);
		float foot = 1.0 - clamp(v_opos.y / growth_height, 0.0, 1.0);
		float patches = value_noise(v_opos * 1.7 + v_inst * 30.0) * 0.6 + value_noise(v_opos * 5.3) * 0.4;
		float grown = foot * 0.5 + smoothstep(0.25, 0.9, up.y) * 0.5 + (patches - 0.5) * 1.3 + (bark.g - 0.5) * 0.45;
		grown = smoothstep(0.42, 0.62, grown) * growth;
		float tufts = value_noise(v_opos * 26.0) * 0.6 + value_noise(v_opos * 61.0) * 0.4;
		col = mix(col, growth_color * (0.25 + bark.r * 0.8 + tufts * 0.7) * mix(0.75, 1.15, v_patch), grown);
		vec3 bk = texture(bark_normal, UV).xyz * 2.0 - 1.0;
		bk.z = sqrt(max(0.0, 1.0 - dot(bk.xy, bk.xy)));
		bk.xy *= bark_bump * (1.0 - grown * 0.5);
		NORMAL = bumped(normalize(NORMAL), VERTEX, UV, bk);
	}
	ALBEDO = col;
	ROUGHNESS = roughness_value;
#ifdef LEAF_CARDS
	SPECULAR = 0.2;
	BACKLIGHT = col * 0.45;
#endif
	if (rim > 0.0) {
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = rim_color * f * rim * 0.4 * t;
	}
	if (through_light > 0.0) {
		float under = 0.45 - 0.55 * normalize(v_onrm).y;
		vec3 glow = mix(light_color, accent_color, acc) * (0.4 + 0.6 * v_patch);
#ifdef LEAF_CARDS
		// The glow shows the painted leaves too, or undersides wash out flat.
		glow = mix(glow, turn > 0.0 ? warm_color : cool_color, clamp(abs(turn), 0.0, 1.0) * hue_variety);
		float paint = value / max(v_value, 0.02);
		glow *= v_card.y > -0.5 ? clamp(paint * paint * paint, 0.08, 1.8) : 0.1;
#endif
		EMISSION += glow * max(under, 0.0) * through_light;
	}
}
