shader_type canvas_item;

uniform float time_sec : hint_range(0.0, 10000.0) = 0.0;
uniform float motion_scale : hint_range(0.0, 2.0) = 1.0;

// Bright green logo leaves mask (excludes cyan/teal/blue tiles, gold text, wood, and grey stones)
float logo_leaf_mask(vec3 c) {
	float green_over_blue = smoothstep(0.14, 0.30, c.g - c.b);
	float green_over_red = smoothstep(-0.04, 0.10, c.g - c.r * 0.92);
	float not_dark_wood = smoothstep(0.24, 0.42, c.g);
	return green_over_blue * green_over_red * not_dark_wood;
}

void fragment() {
	vec2 uv = UV;
	float t = time_sec;
	float m = motion_scale;

	vec4 base_col = texture(TEXTURE, uv);
	float is_leaf = logo_leaf_mask(base_col.rgb);

	// Exclude the mossy stones at bottom-left/right so only leaves move
	float not_stones = 1.0 - (
		smoothstep(0.74, 0.84, uv.y) * (
			smoothstep(0.09, 0.13, uv.x) * (1.0 - smoothstep(0.22, 0.26, uv.x)) +
			smoothstep(0.75, 0.79, uv.x) * (1.0 - smoothstep(0.87, 0.91, uv.x))
		)
	);
	float leaf_mask = is_leaf * not_stones;

	// 1. Gentle leaf sway (top-left, top-right, side, and bottom-center leaves)
	float leaf_wave = sin(t * 1.6 + uv.x * 10.0 + uv.y * 6.0) * 0.7
		+ sin(t * 2.5 - uv.x * 14.0) * 0.3;

	// 2. Top 5 puzzle blocks (above the wooden SYNTAXTILES banner) gently hovering like breathing
	// Keep the SYNTAXTILES lettering (y > 0.38) completely crisp and unwarped!
	float top_blocks_y = (1.0 - smoothstep(0.30, 0.39, uv.y));
	float top_blocks_x = smoothstep(0.20, 0.24, uv.x) * (1.0 - smoothstep(0.76, 0.80, uv.x));
	float top_blocks_mask = top_blocks_y * top_blocks_x * (1.0 - leaf_mask);
	// Slow staggered breathing wave across the 5 blocks (blue -> purple -> gold -> pink -> teal)
	float block_phase = uv.x * 7.5;
	float block_hover = sin(t * 1.35 + block_phase) * 0.0085;

	// 3. Bottom-center puzzle block gently hovering in sync
	float bottom_block_mask = smoothstep(0.41, 0.44, uv.x)
		* (1.0 - smoothstep(0.55, 0.58, uv.x))
		* smoothstep(0.68, 0.73, uv.y)
		* (1.0 - leaf_mask);
	float bottom_hover = sin(t * 1.35 + 3.6) * 0.0065;

	vec2 offset = vec2(0.0);
	// Leaves sway delicately
	offset.x += leaf_mask * leaf_wave * 0.0042 * m;
	offset.y += leaf_mask * cos(t * 1.8 + uv.x * 11.0) * 0.0028 * m;
	// Blocks hover vertically just a tiny bit (breathing feel)
	offset.y += (top_blocks_mask * block_hover + bottom_block_mask * bottom_hover) * m;

	vec2 sampled_uv = clamp(uv + offset, vec2(0.001), vec2(0.999));
	vec4 col = texture(TEXTURE, sampled_uv);

	// Subtle sunlit gloss shimmer breathing across the top blocks
	float gloss = (top_blocks_mask + bottom_block_mask) * (0.5 + 0.5 * sin(t * 1.35 + uv.x * 5.0)) * 0.045 * m * col.a;
	col.rgb += vec3(1.0, 0.97, 0.85) * gloss;

	COLOR = col;
}
