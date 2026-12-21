shader_type spatial;
// Spell energy gathering in a casting hand: a camera-facing disc at the palm.
// Filaments spiral in toward a white-hot core that swells with `charge`;
// `element` (Constants.DamageType) gives each element its own shape:
// fire licks upward, cold sets into six-fold shards, lightning crackles in
// thin arcs, aetheric turns a ring of rune ticks, entropic smoulders dark at
// the rim, pale drifts in slow wisps, physical grinds in grit.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/spell_energy.gdshaderinc"
#include "res://shaders/viewmodel.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6, 0.85, 1.0);
uniform int element = 6;
uniform float charge : hint_range(0.0, 1.0) = 0.5;
uniform float intensity = 2.2;
uniform float alpha = 1.0;
uniform float seed = 0.0;

void vertex() {
	viewmodel_projection(PROJECTION_MATRIX);
	// Billboard, keeping the node's scale.
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
}

float ring_ticks(float a, float n, float width) {
	float f = fract(a / 6.2831853 * n);
	return smoothstep(width, 0.0, abs(f - 0.5) - (0.5 - width));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// wrapped: the float hash tears at large coordinates under Forward+
	float t = mod(TIME, 120.0) + seed * 13.0;
	float c = clamp(charge, 0.0, 1.0);

	// fire leans the whole shape upward into tongues
	if (element == 3) {
		float lick = e_fbm(vec2(p.x * 3.0 + seed, p.y * 2.0 - t * 2.6));
		p.y += (lick - 0.45) * 0.55 * (0.4 + max(-p.y, 0.0));
		p.x *= 1.0 + max(p.y, 0.0) * 0.6;
	}
	float r = length(p);
	float a = atan(p.y, p.x);

	// in-flowing spiral filaments
	float twist = element == 8 ? 1.2 : 2.6;
	float inflow = element == 8 ? 0.35 : (element == 5 ? 2.4 : 1.1);
	vec2 sp = vec2(a * 1.5915 + r * twist, r * 3.0 + t * inflow);
	float fil = e_churn(sp * vec2(2.0, 1.0) + seed, t * 0.5);
	fil = smoothstep(0.35, 0.95, fil) * smoothstep(1.0, 0.25, r) * smoothstep(0.0, 0.25, r);

	float core_r = mix(0.12, 0.34, c);
	float core = exp(-pow(r / core_r, 2.0) * 2.2);
	float halo = exp(-r * r * 4.0) * 0.35;
	float shape = core + fil * 0.8 + halo;
	vec3 tint = color;
	if (element == 3) {
		// the fire damage colour is a deep red; flame reads orange-gold
		tint = mix(color, vec3(1.0, 0.42, 0.08), 0.65);
	}

	if (element == 4) {
		// six-fold shards: sharp rays folded into sixths
		float fold = abs(fract(a / 6.2831853 * 6.0 + 0.5) - 0.5) * 2.0;
		float ray = smoothstep(0.22, 0.0, fold * r * 2.0) * smoothstep(0.95, 0.35, r);
		float sparkle = step(0.97, e_noise(p * 24.0 + floor(t * 6.0)));
		shape = core + ray * 0.9 * (0.6 + c) + fil * 0.35 + sparkle * smoothstep(0.9, 0.3, r);
		tint = mix(color, vec3(0.85, 0.95, 1.0), 0.4);
	} else if (element == 5) {
		// lightning: thin arcs from the core, re-struck several times a second
		float strike = floor(t * 11.0);
		float arcs = 0.0;
		for (int i = 0; i < 3; i++) {
			float ang = e_hash(vec2(strike, float(i) + seed)) * 6.2831853;
			vec2 u = vec2(cos(ang), sin(ang));
			float along = dot(p, u);
			float across = p.x * u.y - p.y * u.x;
			float wob = (e_noise(vec2(along * 9.0, strike + float(i) * 7.0)) - 0.5) * 0.35 * along;
			arcs += smoothstep(0.03, 0.0, abs(across - wob)) * step(0.0, along) * smoothstep(0.95, 0.6, along);
		}
		shape = core * (0.8 + 0.4 * e_hash(vec2(strike, 3.0))) + clamp(arcs, 0.0, 1.5) * 1.2 + halo * 0.5;
		tint = mix(color, vec3(1.0, 1.0, 0.85), 0.35);
	} else if (element == 6) {
		// aetheric: a ring of rune ticks turning against the filaments
		float ring = smoothstep(0.06, 0.0, abs(r - mix(0.55, 0.72, c)));
		float ticks = ring_ticks(a + t * 0.9, 12.0, 0.12) * smoothstep(0.12, 0.0, abs(r - mix(0.55, 0.72, c) + 0.08));
		shape = core + fil * 0.6 + ring * 0.7 + ticks * 0.9 + halo;
	} else if (element == 7) {
		// entropic: the light gutters; a dim violet core inside a smouldering rim
		float smoke = e_churn(p * 2.5 + vec2(0.0, t * 0.4) + seed, t * 0.3);
		float rim = smoothstep(0.25, 0.65, r) * smoothstep(1.0, 0.7, r) * smoke;
		shape = core * 0.55 + rim * 0.9 + fil * 0.3;
		tint = mix(color, vec3(0.25, 0.05, 0.35), 0.3);
	} else if (element == 8) {
		// pale: soft slow wisps, no hard core
		shape = core * 0.6 + fil * 0.9 + halo * 1.4;
		tint = mix(color, vec3(1.0), 0.3);
	} else if (element <= 2) {
		// physical: grit grinding round the core
		float grit = step(0.9, e_noise(vec2(a * 8.0 + t * 3.0, r * 20.0 - t * 4.0)));
		shape = core * 0.8 + grit * smoothstep(0.95, 0.3, r) + fil * 0.4;
	}

	float heat = clamp(core * 1.2 + fil * 0.3, 0.0, 1.0);
	float edge = smoothstep(1.0, 0.75, r);
	ALBEDO = e_ramp(tint, heat) * intensity * (0.6 + c * 0.8);
	ALPHA = clamp(shape * edge, 0.0, 1.0) * alpha * (0.35 + c * 0.65);
}
