shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Aurelia's wings of elemental power: ribbons that never flap but ripple, a slow wave running
// from the root to the tip, every strand out of step with its neighbours.
// UV2 (baked by tools/blender/hero_characters.py): x = 0 at the root to 1 at the tip, y = strand phase.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap;
uniform float emission_energy = 2.0;
uniform float sway = 0.16;      // back-and-forth reach at the tip (m)
uniform float lift = 0.08;      // up-and-down reach at the tip (m)
uniform float speed = 1.3;      // wave speed (rad/s)
uniform float waves = 4.0;      // wave phase across one strand (rad)
uniform float flicker = 0.25;   // glow pulse riding the same wave

varying float v_wave;

void vertex() {
	float t = UV2.x;
	float ph = UV2.y * TAU;
	float reach = t * t * (0.6 + 0.4 * t);  // the root holds still, the tip swings widest
	float w = TIME * speed - t * waves + ph;
	VERTEX.z -= sin(w) * sway * reach;  // the body faces +Z: this is back and forth
	VERTEX.y += cos(w * 0.8 + ph) * lift * reach;
	VERTEX.x += sin(w * 0.6 + ph * 2.0) * lift * 0.5 * reach;
	v_wave = sin(w);
}

void fragment() {
	// additive glow: the texture's alpha carries the soft falloff across and along each tendril
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * t.a * emission_energy * 0.5 * (1.0 + flicker * v_wave);
}
