shader_type canvas_item;

uniform float time_sec : hint_range(0.0, 10000.0) = 0.0;
uniform float motion_scale : hint_range(0.0, 2.0) = 1.0;
uniform float texture_aspect : hint_range(0.25, 4.0) = 1.7778;
uniform float sharpen_amount : hint_range(0.0, 0.6) = 0.0;

float radial_mask(vec2 uv, vec2 center, float inner_r, float outer_r) {
	float d = length(uv - center);
	return 1.0 - smoothstep(inner_r, outer_r, d);
}

// Leafy green foliage mask (excludes blue sky, white clouds, grey rocks, brown tree trunk)
float foliage_color_mask(vec3 c) {
	float green_over_blue = smoothstep(0.02, 0.14, c.g - c.b);
	float not_bark = smoothstep(-0.08, 0.06, c.g - c.r * 0.85);
	float not_white = 1.0 - smoothstep(0.86, 0.97, min(c.r, min(c.g, c.b)));
	return green_over_blue * not_bark * not_white;
}

// Foreground flower petals & lush leaves mask (excludes neutral grey/tan rocks)
float flora_color_mask(vec3 c) {
	float max_c = max(c.r, max(c.g, c.b));
	float min_c = min(c.r, min(c.g, c.b));
	float sat = (max_c > 0.001) ? (max_c - min_c) / max_c : 0.0;
	// Petals (pink, purple, yellow, white daisy centers) + green leaves
	float vivid = smoothstep(0.20, 0.38, sat);
	float bright_white_petal = smoothstep(0.84, 0.94, min_c) * (1.0 - smoothstep(0.12, 0.22, max_c - min_c));
	float green_leaf = foliage_color_mask(c);
	return clamp(max(max(vivid, green_leaf), bright_white_petal * 0.75), 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	float t = time_sec;
	float m = motion_scale;

	vec4 base_col = texture(TEXTURE, uv);
	float leaf_col = foliage_color_mask(base_col.rgb);
	float flora_col = flora_color_mask(base_col.rgb);

	// Shared natural breeze gust envelope (slowly rises and eases like real wind)
	float gust = 0.65 + 0.35 * sin(t * 0.55);

	// 1. Overhead tree canopy leaves (top-left/top overhang, trunk on far left stays solid)
	float canopy_zone = (1.0 - smoothstep(0.10, 0.27, uv.y))
		* smoothstep(0.06, 0.15, uv.x)
		* (1.0 - smoothstep(0.50, 0.70, uv.x));
	float canopy_mask = canopy_zone * leaf_col;
	float canopy_sway = (sin(t * 1.45 + uv.x * 13.0 + uv.y * 9.0) * 0.65
		+ sin(t * 2.4 - uv.x * 20.0 + uv.y * 12.0) * 0.35) * gust;

	// 2. Right hillside trees (leaves sway while trunks & rocks below stay still)
	float right_tree_zone = smoothstep(0.70, 0.80, uv.x)
		* smoothstep(0.07, 0.13, uv.y)
		* (1.0 - smoothstep(0.25, 0.32, uv.y));
	float right_tree_mask = right_tree_zone * leaf_col;
	float right_sway = (sin(t * 1.25 + uv.x * 15.0 + 1.1) * 0.7
		+ cos(t * 2.1 + uv.y * 18.0) * 0.3) * gust;

	// 3. Mid-ground left pine/bush trees along the far meadow edge
	float mid_tree_zone = smoothstep(0.05, 0.12, uv.x)
		* (1.0 - smoothstep(0.38, 0.48, uv.x))
		* smoothstep(0.18, 0.22, uv.y)
		* (1.0 - smoothstep(0.29, 0.34, uv.y));
	float mid_tree_mask = mid_tree_zone * leaf_col;
	float mid_sway = sin(t * 1.1 + uv.x * 18.0 + 2.0) * gust;

	// 4. Foreground flowers & leaves (bottom-left and bottom-right, rocks stay 100% still)
	float fg_left = (1.0 - smoothstep(0.28, 0.46, uv.x)) * smoothstep(0.64, 0.76, uv.y);
	float fg_right = smoothstep(0.58, 0.74, uv.x) * smoothstep(0.66, 0.78, uv.y);
	// Anchor near the very bottom so stems stay planted while flower heads sway freely
	float stem_flex = 1.0 - smoothstep(0.88, 1.0, uv.y) * 0.60;
	float fg_mask = max(fg_left, fg_right) * flora_col * stem_flex;
	float fg_sway = (sin(t * 1.35 + uv.x * 10.0 - uv.y * 4.0) * 0.70
		+ sin(t * 2.25 + uv.x * 17.0) * 0.30) * gust;

	// 5. Sunlit meadow grass: fine high-frequency grass-blade ruffling (NOT low-freq ground slosh!)
	float meadow_zone = smoothstep(0.31, 0.39, uv.y)
		* (1.0 - smoothstep(0.68, 0.78, uv.y))
		* leaf_col;
	// Travelling wind gust band sweeping gently across the grass
	float gust_band = 0.5 + 0.5 * sin(uv.x * 4.5 - uv.y * 5.0 - t * 1.05 * m);
	float blade_ruffle = sin(uv.y * 65.0 + uv.x * 28.0 - t * 2.6) * 0.6
		+ sin(uv.y * 105.0 - uv.x * 35.0 + t * 3.4) * 0.4;

	vec2 offset = vec2(0.0);
	offset.x += canopy_mask * canopy_sway * 0.0034 * m;
	offset.y += canopy_mask * cos(t * 1.6 + uv.x * 14.0) * 0.0014 * gust * m;

	offset.x += right_tree_mask * right_sway * 0.0026 * m;
	offset.y += right_tree_mask * sin(t * 1.5 + uv.y * 16.0) * 0.0010 * gust * m;

	offset.x += mid_tree_mask * mid_sway * 0.0018 * m;

	offset.x += fg_mask * fg_sway * 0.0038 * m;
	offset.y += fg_mask * cos(t * 1.5 + uv.x * 12.0) * 0.0012 * gust * m;

	// Crisp micro-ruffle on grass blades as wind gusts pass over the meadow
	offset.x += meadow_zone * blade_ruffle * (0.00045 + 0.00075 * gust_band) * m;

	// Always sample unconditionally (no divergent branch around texture()) so mipmap derivatives stay artifact-free
	vec2 sampled_uv = clamp(uv + offset, vec2(0.001), vec2(0.999));
	vec4 shifted = texture(TEXTURE, sampled_uv);
	float has_offset = smoothstep(0.00002, 0.00012, length(offset));
	float shifted_ok = max(foliage_color_mask(shifted.rgb), flora_color_mask(shifted.rgb)) * has_offset;
	vec4 col = mix(base_col, shifted, shifted_ok);
	vec2 final_uv = mix(uv, sampled_uv, shifted_ok);

	// Subtle contrast-adaptive 5-tap sharpening when magnified (uniform branch on uniform sharpen_amount is mip-safe)
	if (sharpen_amount > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec3 n = textureLod(TEXTURE, final_uv + vec2(0.0, -px.y), 0.0).rgb;
		vec3 s = textureLod(TEXTURE, final_uv + vec2(0.0,  px.y), 0.0).rgb;
		vec3 e = textureLod(TEXTURE, final_uv + vec2( px.x, 0.0), 0.0).rgb;
		vec3 w = textureLod(TEXTURE, final_uv + vec2(-px.x, 0.0), 0.0).rgb;
		vec3 hi = col.rgb - (n + s + e + w) * 0.25;
		col.rgb = clamp(col.rgb + hi * sharpen_amount * 1.1, vec3(0.0), vec3(1.0));
	}

	// Subtle sunlit sheen rolling over grass blades as the wind bends them
	float grass_sheen = meadow_zone * pow(gust_band, 2.2) * 0.045 * m;
	col.rgb += vec3(0.88, 1.0, 0.55) * grass_sheen;

	// 6. Warm Sun Glare, Starburst Diffraction Rays & Lens Flare from top-left sun
	vec2 sun_pos = vec2(0.025, 0.030);
	vec2 to_sun = uv - sun_pos;
	// Aspect-corrected vector using actual texture aspect so glare stays circular at any viewport size
	vec2 aspect_vec = vec2(to_sun.x, to_sun.y * texture_aspect);
	float aspect_dist = length(aspect_vec);
	float dist = length(to_sun);
	float angle = atan(aspect_vec.y, aspect_vec.x);

	float sun_pulse = 0.86 + 0.14 * sin(t * 0.85 * m) + 0.06 * sin(t * 1.9 * m);

	// Gentle warm morning sun glare (softened so top-left leaves stay rich and legible)
	float glare_core = exp(-aspect_dist * 10.5) * 0.28 * sun_pulse;
	float glare_bloom = exp(-aspect_dist * 3.8) * 0.13 * sun_pulse;

	// Subtle 6-point starburst glare spikes shimmering slightly as leaves pass the sun
	float star_angle = angle + sin(t * 0.45 * m) * 0.03;
	float spikes = pow(abs(cos(star_angle * 3.0)), 24.0) * exp(-aspect_dist * 4.2) * 0.18 * sun_pulse;
	float fine_spikes = pow(abs(cos(star_angle * 6.0 + 0.5)), 36.0) * exp(-aspect_dist * 5.6) * 0.10 * sun_pulse;

	// Shimmering diagonal morning sunbeams fanning into the meadow
	float beam_angle = atan(to_sun.y, to_sun.x);
	float rays = pow(max(0.0, sin(beam_angle * 10.0 + 0.35)), 5.0) * (0.65 + 0.35 * sin(t * 0.80 * m + beam_angle * 3.0))
		+ pow(max(0.0, sin(beam_angle * 6.0 + 1.75)), 4.0) * (0.65 + 0.35 * cos(t * 0.55 * m - beam_angle * 2.0));
	float ray_fade = (1.0 - smoothstep(0.04, 0.78, dist)) * smoothstep(0.01, 0.08, dist);
	float ray_sector = smoothstep(-0.10, 0.16, beam_angle) * (1.0 - smoothstep(1.08, 1.42, beam_angle));
	float sunbeams = rays * 0.5 * ray_fade * ray_sector * 0.11;

	// Subtle warm lens-flare rings along the diagonal sun axis
	vec2 flare_dir = normalize(vec2(0.55, 0.83));
	vec2 flare1_pos = sun_pos + flare_dir * 0.26;
	vec2 flare2_pos = sun_pos + flare_dir * 0.44;
	float f1_d = length(vec2(uv.x - flare1_pos.x, (uv.y - flare1_pos.y) * texture_aspect));
	float f2_d = length(vec2(uv.x - flare2_pos.x, (uv.y - flare2_pos.y) * texture_aspect));
	float flare1 = exp(-pow((f1_d - 0.055) / 0.018, 2.0)) * 0.05 * sun_pulse;
	float flare2 = exp(-f2_d * 18.0) * 0.045 * sun_pulse;

	// Combine sun glare (hot white-gold core + warm golden rays + subtle lens flare)
	col.rgb += vec3(1.0, 0.98, 0.88) * (glare_core + spikes * 0.85 + fine_spikes);
	col.rgb += vec3(1.0, 0.90, 0.62) * (glare_bloom + sunbeams + flare1);
	col.rgb += vec3(0.95, 1.0, 0.78) * flare2;

	COLOR = col;
}
