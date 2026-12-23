// Campaign world water surface without waves, the same as WorldData.water_at():
// bilinear over the water map, never under the sea. Include after world_height.gdshaderinc.

uniform sampler2D world_water : filter_nearest, repeat_disable;
uniform vec4 shallow_color : source_color = vec4(0.05, 0.3, 0.33, 0.7);
uniform vec4 deep_color : source_color = vec4(0.012, 0.07, 0.17, 1.0);

float water_level(vec2 xz) {
	vec2 uv = world_pixel(xz);
	vec2 i = floor(uv);
	vec2 t = uv - i;
	ivec2 ii = ivec2(i);
	float a = mix(texelFetch(world_water, world_wrap(ii), 0).r, texelFetch(world_water, world_wrap(ii + ivec2(1, 0)), 0).r, t.x);
	float b = mix(texelFetch(world_water, world_wrap(ii + ivec2(0, 1)), 0).r, texelFetch(world_water, world_wrap(ii + ivec2(1, 1)), 0).r, t.x);
	return max(mix(a, b, t.y), 0.0);
}

// The colour of the water itself by depth.
vec3 water_body(float depth) {
	return mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.8, 11.0, depth));
}
