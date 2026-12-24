shader_type spatial;
// UV2 stores bind-space width and height, keeping the trim glued to the skin.
void fragment() {
	float x = abs(UV2.x);
	float y = UV2.y;
	float hip = .766 + .128 * smoothstep(.025,.21,x);
	float cuff = .706 + .022 * smoothstep(.035,.19,x);
	if (y > cuff && y < hip) { discard; }
	float d = cuff - y;
	bool gold = y >= hip ? y < hip+.009 : d < .022 || abs(d-.063)<.002 || abs(d-.11)<.002;
	bool leather = y >= hip || abs(d-.054)<.012 || abs(d-.1)<.011;
	ALBEDO = gold ? vec3(.61,.343,.113) : (leather ? vec3(.013,.012,.022) : vec3(.187,.009,.021));
	METALLIC = gold ? .71 : .14;
	ROUGHNESS = gold ? .31 : (leather ? .53 : .4);
}
