// Memory glass: the Nexus's crystal and lamp glass. Deep blue facets with
// slow wisps of light drifting inside and a bright rim. Vertex colour tints
// it (white = the Nexus blue; a colour takes the light over).
shader_type spatial;

#include "res://shaders/nexus_noise3.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.02, 0.1, 0.2);
uniform vec3 glow : source_color = vec3(0.12, 0.48, 0.85);
uniform vec3 bright : source_color = vec3(0.6, 0.92, 1.0);
uniform float energy = 1.0;
uniform float scale = 1.6;
// 0 stops the wisps and dulls the glass (the Reality Engine while it is broken).
uniform float flow = 1.0;

varying vec3 lp;
varying vec3 view_local;

void vertex() {
	lp = VERTEX;
	view_local = normalize(VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	// Two depths sampled along the view ray, so the light sits inside.
	vec3 v = normalize(view_local);
	vec3 drift = vec3(0.0, -TIME * 0.09, TIME * 0.03) * flow;
	float a = nx3_fbm((lp + v * 0.18) * scale + drift);
	float b = nx3_fbm((lp + v * 0.5) * scale * 1.7 - drift * 1.4 + 7.0);
	float wisp = smoothstep(0.48, 0.78, a) * 0.8 + smoothstep(0.52, 0.8, b) * 0.6;
	float vein = nx3_veins((lp + v * 0.1) * scale * 1.3, 0.03);
	float facet = 0.5 + 0.5 * dot(NORMAL, normalize(vec3(0.3, 0.8, 0.5)));
	float top = max(max(COLOR.r, COLOR.g), max(COLOR.b, 0.001));
	float own = smoothstep(0.1, 0.4, 1.0 - min(min(COLOR.r, COLOR.g), COLOR.b) / top);
	vec3 body = mix(glow * COLOR.rgb, COLOR.rgb * 0.75, own);
	vec3 light = mix(bright * COLOR.rgb, mix(COLOR.rgb, vec3(1.0), 0.45), own);
	ALBEDO = mix(deep * COLOR.rgb, body, 0.35 * facet) * mix(0.25, 1.0, flow);
	EMISSION = (body * (0.16 + 0.3 * facet + wisp * 0.9) + light * (vein * 0.35 + rim * 0.55 + wisp * wisp * 0.4)) * energy;
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
}
