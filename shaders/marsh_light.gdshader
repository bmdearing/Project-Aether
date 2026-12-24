shader_type spatial;
// Marsh lights (SwampAir): small cold flames that wander over the pools at night, flare up and
// go out, and draw away from whoever walks toward them. One quad each in a MultiMesh;
// INSTANCE_CUSTOM.x is its own random number.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float amount = 0.0;
uniform vec3 core : source_color = vec3(0.82, 1.0, 0.86);
uniform vec3 cold : source_color = vec3(0.12, 0.75, 0.6);
uniform vec3 pale : source_color = vec3(0.25, 0.5, 1.0);

varying float v_glow;
varying float v_roll;

void vertex() {
	float r = INSTANCE_CUSTOM.x;
	float t = TIME + r * 400.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	at += vec3(sin(t * 0.23) + 0.5 * sin(t * 0.61), 0.35 * sin(t * 0.47), cos(t * 0.19) + 0.5 * cos(t * 0.53)) * vec3(1.6, 0.8, 1.6);
	vec2 away = at.xz - CAMERA_POSITION_WORLD.xz;
	float d = length(away);
	at.xz += away / max(d, 0.1) * 5.0 * (1.0 - smoothstep(4.0, 12.0, d));
	// Alight for a while, then out.
	float life = smoothstep(-0.4, 0.25, sin(t * (0.11 + 0.05 * r)));
	v_glow = amount * life * smoothstep(5.0, 9.0, d) * (0.85 + 0.15 * sin(t * 7.0 + 3.0 * sin(t * 2.3)));
	v_roll = r;
	float size = v_glow > 0.002 ? mix(0.9, 1.7, fract(r * 7.0)) : 0.0;
	vec4 view = VIEW_MATRIX * vec4(at, 1.0);
	view.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	// A drop pulled upward, its tip licking to and fro.
	q.x += 0.12 * sin(TIME * 5.0 + v_roll * 60.0) * smoothstep(0.2, -1.0, q.y);
	float body = length(q * vec2(q.y < 0.0 ? 1.0 - q.y * 1.4 : 1.0, q.y < 0.0 ? 0.75 : 1.0));
	float heart = smoothstep(0.17, 0.05, body);
	float halo = pow(max(1.0 - length(q), 0.0), 3.0) * 0.35;
	vec3 tint = mix(cold, pale, step(0.72, v_roll));
	ALBEDO = (core * heart * 1.6 + tint * (halo + smoothstep(0.3, 0.08, body) * 0.9)) * v_glow;
}
