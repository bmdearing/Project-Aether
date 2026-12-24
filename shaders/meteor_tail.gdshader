shader_type spatial;
// The burning trail of a falling meteor: a quad along local Y (its head at
// the lower end, UV.y = 1) that turns round that axis to face the camera.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/spell_energy.gdshaderinc"

uniform vec3 head : source_color = vec3(1.0, 0.86, 0.6);
uniform vec3 flame : source_color = vec3(1.0, 0.38, 0.08);
uniform vec3 far : source_color = vec3(0.25, 0.3, 1.0);
uniform float energy = 3.0;

void vertex() {
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 to_camera = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(axis, to_camera));
	vec3 at = MODEL_MATRIX[3].xyz + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + MODEL_MATRIX[1].xyz * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float n = e_noise(vec2(UV.x * 5.0, up * 9.0 - TIME * 7.0)) * 0.6 + e_noise(vec2(UV.x * 11.0, up * 24.0 - TIME * 13.0)) * 0.4;
	float width = mix(0.55, 0.08, sqrt(up)) * (0.7 + 0.6 * n);
	float core = 1.0 - smoothstep(0.0, width * 0.45, x);
	float glow = 1.0 - smoothstep(width * 0.2, width + 0.35 * (1.0 - up), x);
	float fade = pow(1.0 - up, 1.6) * smoothstep(0.0, 0.03, up);
	vec3 col = mix(flame, far, smoothstep(0.25, 0.8, up));
	ALBEDO = (mix(col, head, core) * (core * 1.4 + glow * (0.35 + 0.5 * n))) * energy;
	ALPHA = clamp(fade * (core + glow), 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, x));
}
