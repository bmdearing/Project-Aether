shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Roads and sea lanes on the World Map: ribbons a fixed number of pixels wide.
// NORMAL = direction along the ribbon, UV = (side -1..1, distance in map units),
// UV2.x = the road's own middle x, COLOR = line colour, COLOR.a 0 = dashed sea lane.

uniform float map_width = 4000.0;
uniform float line_px = 2.0;
uniform float edge_px = 1.0;
uniform float dash = 6.0;

varying float side_px;

void vertex() {
	// The copy of the road nearest the camera, across the east-west seam.
	float shift = round((CAMERA_POSITION_WORLD.x - UV2.x) / map_width) * map_width;
	vec3 p = VERTEX + vec3(shift, 0.0, 0.0);
	vec4 a = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	vec4 b = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + NORMAL, 1.0);
	vec2 d = (b.xy / b.w - a.xy / a.w) * VIEWPORT_SIZE;
	d = length(d) > 0.00001 ? normalize(d) : vec2(1.0, 0.0);
	float reach = line_px * 0.5 + edge_px + 1.0;
	a.xy += vec2(-d.y, d.x) * UV.x * reach / VIEWPORT_SIZE * 2.0 * a.w;
	side_px = UV.x * reach;
	POSITION = a;
}

void fragment() {
	float off = abs(side_px);
	float core = 1.0 - smoothstep(line_px * 0.5 - 0.5, line_px * 0.5 + 0.5, off);
	float rim = 1.0 - smoothstep(line_px * 0.5 + edge_px - 0.5, line_px * 0.5 + edge_px + 0.5, off);
	if (COLOR.a < 0.5) {
		core *= step(fract(UV.y / dash), 0.55);
	}
	ALBEDO = mix(vec3(0.02, 0.015, 0.01), COLOR.rgb, core);
	ALPHA = mix(rim * 0.55, 0.9, core);
}
