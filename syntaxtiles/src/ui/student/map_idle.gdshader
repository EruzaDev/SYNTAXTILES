shader_type canvas_item;

uniform float time_sec : hint_range(0.0, 10000.0) = 0.0;
uniform float motion_scale : hint_range(0.0, 2.0) = 1.0;

// Water mask: bright cyan/blue streams and waterfalls (excludes green grass, tan stone, brown wood)
float water_mask(vec3 c) {
	float blue_over_red = smoothstep(0.07, 0.20, c.b - c.r);
	float cyan_green = smoothstep(0.02, 0.14, c.g - c.r);
	return blue_over_red * cyan_green;
}

// Tree foliage mask: lush green leaves (excludes tan road, blue water, red roofs)
float tree_leaf_mask(vec3 c) {
	float green_dom = smoothstep(0.05, 0.16, c.g - max(c.r * 0.92, c.b));
	return green_dom;
}

void fragment() {
	vec2 uv = UV;
	float t = time_sec;
	float m = motion_scale;

	vec4 base_col = texture(TEXTURE, uv);
	float is_water = water_mask(base_col.rgb) * smoothstep(0.09, 0.14, uv.y);
	float is_leaf = tree_leaf_mask(base_col.rgb) * smoothstep(0.08, 0.13, uv.y);

	// 1. Subtle water ripple flow (strictly on blue/cyan river & waterfall pixels)
	vec2 water_off = vec2(
		sin(uv.y * 180.0 - t * 2.8) * 0.0012,
		cos(uv.x * 75.0 - t * 2.2) * 0.0006
	) * is_water * m;

	// 2. Very gentle tree crown rustle (keeps cobblestone road, cottages, bridges, castle 100% still)
	vec2 leaf_off = vec2(
		sin(t * 1.2 + uv.x * 16.0 + uv.y * 80.0) * 0.0010,
		cos(t * 1.5 + uv.x * 12.0) * 0.0003
	) * is_leaf * m;

	// Always sample unconditionally so mipmap derivatives stay artifact-free
	vec2 sampled_uv = clamp(uv + water_off + leaf_off, vec2(0.0005), vec2(0.9995));
	vec4 shifted = texture(TEXTURE, sampled_uv);
	float ok = max(water_mask(shifted.rgb) * is_water, tree_leaf_mask(shifted.rgb) * is_leaf);
	vec4 col = mix(base_col, shifted, ok);

	// Sparkling water shimmer traveling along streams & waterfalls
	float sparkle = is_water * pow(max(0.0, sin(uv.y * 240.0 - t * 3.6 + sin(uv.x * 45.0) * 2.0)), 6.0) * 0.22 * m;
	col.rgb += vec3(0.75, 0.95, 1.0) * sparkle;

	// Soft morning golden sunlight glow around the summit castle
	float castle_d = length(vec2(uv.x - 0.52, (uv.y - 0.055) * 6.0));
	float castle_glow = exp(-castle_d * 2.2) * (0.07 + 0.03 * sin(t * 0.85 * m));
	col.rgb += vec3(1.0, 0.94, 0.72) * castle_glow;

	COLOR = col;
}
