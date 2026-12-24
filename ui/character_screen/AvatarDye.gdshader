shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/viewmodel.gdshaderinc"

// Facet hero atlases share a mirrored half-face tile in the top left.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 complexion : source_color;
uniform vec4 hair : source_color;
uniform vec4 iris : source_color;
uniform vec4 cloth : source_color;
uniform bool body;
uniform bool locks;
// Recolours a worn piece, keeping its painted shading. Alpha is the strength.
uniform vec4 repaint : source_color = vec4(1.0, 1.0, 1.0, 0.0);

// Compatibility samples in sRGB, while Forward+ samples in linear space.
float shade(float factor) {
	return OUTPUT_IS_SRGB ? sqrt(factor) : factor;
}

void vertex() {
	viewmodel_projection(PROJECTION_MATRIX);   // does nothing outside the first-person arms
}

void fragment() {
	vec3 paint = texture(atlas, UV).rgb;
	float light = max(paint.r, max(paint.g, paint.b));
	if (OUTPUT_IS_SRGB) {
		light = pow(light, 2.2);
	}
	// Lit runes and Aether crystals: strongly blue or violet paint gives off its own light.
	vec3 raw = OUTPUT_IS_SRGB ? pow(paint, vec3(2.2)) : paint;
	float lit = body || locks ? 0.0 : smoothstep(0.35, 0.6, raw.b) * step(raw.r, raw.b * 0.4);
	EMISSION = paint * lit * 0.65;
	vec2 pixel = UV * 512.0;
	if (body && pixel.x < 256.0 && pixel.y < 259.0) {
		float eye = length((pixel - vec2(70.0, 105.0)) / vec2(7.0, 4.0));
		if (eye < 1.0) {
			paint = iris.rgb * shade(min(1.2, light * 4.0 + 0.08));
		} else if (abs(pixel.y - 169.0) > 8.0 || pixel.x > 53.0) {
			paint = complexion.rgb * shade(light * 1.7);
		}
	} else if (locks) {
		paint = hair.rgb * shade(0.18 + light * 4.0);
	} else if (paint.g > paint.r * 1.15 && paint.g > paint.b * 1.15) {
		paint = cloth.rgb * shade(0.09 + light * 10.0);
	}
	ALBEDO = mix(paint, repaint.rgb * shade(min(1.2, 0.18 + light * 4.0)), repaint.a);
	ALBEDO *= 1.0 - 0.75 * lit;
	ROUGHNESS = 0.73;
}
