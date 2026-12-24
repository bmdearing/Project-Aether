shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/viewmodel.gdshaderinc"

uniform vec4 skin : source_color;
uniform vec4 sleeve : source_color;
uniform vec4 cuff : source_color;
uniform float metal;
uniform int glove;
uniform int coat;

void vertex() {
	viewmodel_projection(PROJECTION_MATRIX);
}

void fragment() {
	float x = UV.x;
	bool plate = (glove & 1) != 0;
	bool wraps = (glove & 4) != 0;
	float band = min(x - 0.537, 0.697 - x);
	float rim = step(band, 0.011);
	float seam = abs(fract(x * (wraps ? 58.0 : 21.0)) - 0.5);
	float panel = smoothstep(0.02, 0.065, seam);
	vec3 trim = cuff.rgb * mix(0.38, 1.0, panel);
	trim = mix(trim, cuff.rgb * 0.48, rim);
	vec3 palm = skin.rgb;
	if (glove != 0) {
		float knuckle = smoothstep(1.473, 1.484, UV.y) * smoothstep(0.717, 0.74, x);
		palm = mix(palm, cuff.rgb, knuckle * (plate ? 0.92 : 0.35));
		if (wraps) { palm *= mix(0.58, 1.0, panel); }
	}
	ALBEDO = COLOR.r * palm + COLOR.g * sleeve.rgb + COLOR.b * trim;
	METALLIC = metal * COLOR.b + ((coat & 1) != 0 ? 0.4 : 0.0) * COLOR.g;
	ROUGHNESS = 0.86 - 0.48 * METALLIC;
}
