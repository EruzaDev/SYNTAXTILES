class_name AnimatedMeadowBackground
extends Control

const BACKGROUND_TEXTURE := preload("res://assets/backgrounds/emerald_meadows_hd.png")
const MEADOW_SHADER := preload("res://src/ui/components/meadow_loop.gdshader")

@export_range(0.0, 1.5, 0.05) var motion_intensity: float = 1.0

var _backdrop: TextureRect
var _shader_mat: ShaderMaterial
var _atmosphere: Control
var _elapsed: float = 0.0
var _leaves: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []


func _ready() -> void:
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_layers()
	_seed_ambient_elements()
	resized.connect(_on_resized)
	_sync_shader()


func _on_resized() -> void:
	_layout_backdrop()
	_sync_shader()
	if is_instance_valid(_atmosphere):
		_atmosphere.queue_redraw()


func _process(delta: float) -> void:
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	var scale := 0.0 if reduced else motion_intensity
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("motion_scale", scale)
	if reduced or motion_intensity <= 0.0:
		return
	_elapsed += delta * motion_intensity
	# Keep time bounded with a long seamless period to avoid float precision drift
	if _elapsed > 6283.185:
		_elapsed = fmod(_elapsed, 6283.185)
	_sync_shader()
	if is_instance_valid(_atmosphere):
		_atmosphere.queue_redraw()


func _build_layers() -> void:
	_backdrop = TextureRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.texture = BACKGROUND_TEXTURE
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = MEADOW_SHADER
	_backdrop.material = _shader_mat
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_layout_backdrop()

	_atmosphere = Control.new()
	_atmosphere.name = "Atmosphere"
	_atmosphere.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmosphere.draw.connect(_draw_atmosphere)
	add_child(_atmosphere)
	move_child(_atmosphere, 1)


func _sync_shader() -> void:
	if _shader_mat == null:
		return
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	var tex_size := BACKGROUND_TEXTURE.get_size()
	var tex_aspect := tex_size.y / maxf(tex_size.x, 1.0)
	var view_size := size if size.x > 1.0 else get_viewport_rect().size
	var zoom := maxf(view_size.x / maxf(tex_size.x, 1.0), view_size.y / maxf(tex_size.y, 1.0))
	# Only sharpen subtly when the viewport magnifies the texture above 1:1
	var sharpen := clampf((zoom - 0.95) * 0.45, 0.0, 0.42)
	_shader_mat.set_shader_parameter("time_sec", _elapsed)
	_shader_mat.set_shader_parameter("motion_scale", 0.0 if reduced else motion_intensity)
	_shader_mat.set_shader_parameter("texture_aspect", tex_aspect)
	_shader_mat.set_shader_parameter("sharpen_amount", sharpen)


func _layout_backdrop() -> void:
	if not is_instance_valid(_backdrop):
		return
	var view_size := size
	if view_size.x <= 1.0 or view_size.y <= 1.0:
		view_size = get_viewport_rect().size
	var cover := _cover_rect(view_size)
	_backdrop.position = cover.position
	_backdrop.size = cover.size


func _cover_rect(view_size: Vector2) -> Rect2:
	var tex_size := BACKGROUND_TEXTURE.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2(Vector2.ZERO, view_size)
	var scale := maxf(view_size.x / tex_size.x, view_size.y / tex_size.y)
	var drawn := tex_size * scale
	# Center horizontally; bias vertically toward the top (0.14) when cropped on wide screens
	# so the sunlit tree canopy, sky, mountains, and meadow stay visible instead of plain grass.
	var origin := Vector2((view_size.x - drawn.x) * 0.5, (view_size.y - drawn.y) * 0.14)
	return Rect2(origin, drawn)


func _seed_ambient_elements() -> void:
	# Deterministic seeds so motion is balanced across the viewport on every launch
	_clouds = [
		{"x": 0.20, "y": 0.10, "w": 120.0, "h": 24.0, "speed": 0.0055, "alpha": 0.12},
		{"x": 0.65, "y": 0.07, "w": 145.0, "h": 28.0, "speed": 0.0040, "alpha": 0.10},
		{"x": 0.92, "y": 0.15, "w": 95.0, "h": 20.0, "speed": 0.0065, "alpha": 0.09},
	]

	_leaves = [
		{"phase": 0.00, "x0": 0.08, "y0": 0.05, "vx": 0.032, "vy": 0.042, "sway": 0.032, "freq": 0.9, "size": 6.5, "spin": 0.85, "color": Color(0.45, 0.76, 0.22, 0.78)},
		{"phase": 0.21, "x0": 0.20, "y0": 0.03, "vx": 0.028, "vy": 0.038, "sway": 0.036, "freq": 0.75, "size": 5.8, "spin": -0.95, "color": Color(0.62, 0.82, 0.25, 0.74)},
		{"phase": 0.43, "x0": 0.34, "y0": 0.05, "vx": 0.025, "vy": 0.045, "sway": 0.028, "freq": 1.0, "size": 5.2, "spin": 1.05, "color": Color(0.36, 0.68, 0.18, 0.72)},
		{"phase": 0.66, "x0": 0.12, "y0": 0.10, "vx": 0.035, "vy": 0.036, "sway": 0.038, "freq": 0.8, "size": 6.8, "spin": -0.75, "color": Color(0.74, 0.85, 0.28, 0.72)},
		{"phase": 0.85, "x0": 0.26, "y0": 0.06, "vx": 0.030, "vy": 0.044, "sway": 0.032, "freq": 0.85, "size": 5.6, "spin": 0.9, "color": Color(0.49, 0.78, 0.24, 0.70)},
	]

	_motes = []
	for i in range(14):
		var fi := float(i)
		_motes.append({
			"x": fmod(0.08 + fi * 0.173, 0.88) + 0.05,
			"y": fmod(0.08 + fi * 0.211, 0.78) + 0.06,
			"r": 1.4 + fmod(fi * 0.6, 1.9),
			"sx": 0.20 + fmod(fi * 0.11, 0.24),
			"sy": 0.24 + fmod(fi * 0.13, 0.26),
			"ax": 6.0 + fmod(fi * 2.5, 8.0),
			"ay": 5.0 + fmod(fi * 2.2, 7.0),
			"phase": fi * 1.37,
			"pulse": 0.55 + fmod(fi * 0.21, 0.65),
		})

	_butterflies = [
		{"cx": 0.25, "cy": 0.72, "rx": 0.10, "ry": 0.045, "speed": 0.24, "phase": 0.4, "flap": 8.5, "color": Color(1.0, 0.88, 0.42, 0.85), "size": 4.8},
		{"cx": 0.74, "cy": 0.68, "rx": 0.09, "ry": 0.040, "speed": -0.21, "phase": 2.3, "flap": 9.5, "color": Color(0.98, 0.72, 0.84, 0.80), "size": 4.3},
	]


func _draw_atmosphere() -> void:
	if _atmosphere == null:
		return
	var sz := _atmosphere.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	var t := _elapsed
	var cover := _cover_rect(sz)
	var px_scale := clampf(minf(sz.x, sz.y) / 390.0, 0.72, 2.2)

	# 1. Soft sunlit cumulus clouds in the upper sky (only drawn where the painted sky is visible)
	for c in _clouds:
		var sky_y := cover.position.y + float(c.y) * cover.size.y
		if sky_y < -40.0 or sky_y > sz.y * 0.34:
			continue
		var cx := fmod(float(c.x) + t * float(c.speed), 1.35) - 0.175
		var pos := Vector2(
			cx * sz.x,
			sky_y + sin(t * 0.4 + float(c.x) * 6.0) * 3.0 * px_scale
		)
		var a := float(c.alpha)
		var w := float(c.w) * px_scale
		var h := float(c.h) * px_scale
		# Soft cool-lavender shaded cloud base
		var shade_col := Color(0.82, 0.90, 0.98, a * 0.72)
		_atmosphere.draw_circle(pos + Vector2(0.0, h * 0.22), h * 0.68, shade_col)
		_atmosphere.draw_circle(pos + Vector2(-w * 0.26, h * 0.26), h * 0.50, shade_col)
		_atmosphere.draw_circle(pos + Vector2(w * 0.28, h * 0.24), h * 0.54, shade_col)
		# Warm sunlit cream-white upper puffs
		var lit_col := Color(1.0, 0.99, 0.94, a)
		_atmosphere.draw_circle(pos + Vector2(-w * 0.06, -h * 0.04), h * 0.72, lit_col)
		_atmosphere.draw_circle(pos + Vector2(-w * 0.30, h * 0.10), h * 0.54, lit_col)
		_atmosphere.draw_circle(pos + Vector2(w * 0.24, h * 0.06), h * 0.60, lit_col)
		_atmosphere.draw_circle(pos + Vector2(w * 0.42, h * 0.16), h * 0.40, lit_col)

	# 2. Warm sunlit pollen / dandelion motes with soft multi-ring bloom
	for m in _motes:
		var mx := float(m.x) * sz.x + sin(t * float(m.sx) + float(m.phase)) * float(m.ax) * px_scale
		var my := float(m.y) * sz.y + cos(t * float(m.sy) + float(m.phase) * 0.7) * float(m.ay) * px_scale
		var glow := 0.25 + 0.55 * (0.5 + 0.5 * sin(t * float(m.pulse) + float(m.phase)))
		var r := float(m.r) * px_scale
		var mp := Vector2(mx, my)
		_atmosphere.draw_circle(mp, r * 3.0, Color(1.0, 0.93, 0.62, glow * 0.12))
		_atmosphere.draw_circle(mp, r * 1.7, Color(1.0, 0.96, 0.76, glow * 0.32))
		_atmosphere.draw_circle(mp, r * 0.85, Color(1.0, 0.99, 0.92, glow * 0.85))

	# 3. Realistic two-tone organic veined leaves drifting from the canopy
	for leaf in _leaves:
		var loop_p := fmod(float(leaf.phase) + t * 0.042, 1.0)
		var lx := (float(leaf.x0) + loop_p * (0.95 + float(leaf.vx) * 6.0) + sin(t * float(leaf.freq) + float(leaf.phase) * 9.0) * float(leaf.sway)) * sz.x
		var ly := (float(leaf.y0) + loop_p * (0.92 + float(leaf.vy) * 4.0) + cos(t * float(leaf.freq) * 0.8 + float(leaf.phase) * 5.0) * 0.02) * sz.y
		var edge_alpha := smoothstep(0.0, 0.10, loop_p) * (1.0 - smoothstep(0.84, 1.0, loop_p))
		var base_col: Color = leaf.color
		var alpha := base_col.a * edge_alpha
		var lit_leaf := Color(minf(base_col.r * 1.18, 1.0), minf(base_col.g * 1.12, 1.0), base_col.b * 0.95, alpha)
		var dark_leaf := Color(base_col.r * 0.72, base_col.g * 0.78, base_col.b * 0.65, alpha)
		var angle := t * float(leaf.spin) + float(leaf.phase) * 6.28
		# Subtle 3D tumble foreshortening as the leaf turns in the air
		var flip_scale := 0.55 + 0.45 * absf(cos(t * float(leaf.freq) * 1.1 + float(leaf.phase) * 4.0))
		var s := float(leaf.size) * px_scale * 1.15
		var dir := Vector2(cos(angle), sin(angle))
		var perp := Vector2(-dir.y, dir.x) * flip_scale
		var center := Vector2(lx, ly)
		# Soft sunlit upper half of organic curved leaf
		var top_half := PackedVector2Array([
			center - dir * s,
			center - dir * (s * 0.45) + perp * (s * 0.46),
			center + dir * (s * 0.15) + perp * (s * 0.52),
			center + dir * (s * 0.68) + perp * (s * 0.28),
			center + dir * s,
		])
		# Shaded lower half for realistic 3D leaf fold
		var bot_half := PackedVector2Array([
			center - dir * s,
			center + dir * s,
			center + dir * (s * 0.68) - perp * (s * 0.28),
			center + dir * (s * 0.15) - perp * (s * 0.52),
			center - dir * (s * 0.45) - perp * (s * 0.46),
		])
		_atmosphere.draw_colored_polygon(top_half, lit_leaf)
		_atmosphere.draw_colored_polygon(bot_half, dark_leaf)
		# Delicate stem, central midrib, and two side veins
		var vein_col := Color(0.92, 0.98, 0.72, alpha * 0.65)
		var lw := maxf(1.0, px_scale * 0.9)
		_atmosphere.draw_line(center - dir * (s * 1.25), center + dir * (s * 0.85), vein_col, lw)
		_atmosphere.draw_line(center - dir * (s * 0.2), center + dir * (s * 0.15) + perp * (s * 0.34), vein_col, lw * 0.75)
		_atmosphere.draw_line(center - dir * (s * 0.2), center + dir * (s * 0.15) - perp * (s * 0.34), vein_col, lw * 0.75)

	# 4. Realistic 4-wing meadow butterflies with wing-edge accents, body & antennae
	for b in _butterflies:
		var bt := t * float(b.speed) + float(b.phase)
		var bx := (float(b.cx) + sin(bt) * float(b.rx)) * sz.x
		var by := clampf(cover.position.y + (float(b.cy) + sin(bt * 2.0) * float(b.ry)) * cover.size.y, sz.y * 0.42, sz.y * 0.90)
		var wing_spread := 0.28 + 0.72 * absf(sin(t * float(b.flap) + float(b.phase)))
		var bs := float(b.size) * px_scale * 1.25
		var bcol: Color = b.color
		var rim_col := Color(bcol.r * 0.45, bcol.g * 0.35, bcol.b * 0.25, bcol.a * 0.9)
		var spot_col := Color(1.0, 0.99, 0.92, bcol.a * 0.75)
		var pos := Vector2(bx, by)
		var heading := atan2(cos(bt * 2.0) * 0.35, cos(bt) * float(b.speed)) * 0.18
		var fwd := Vector2(sin(heading), -cos(heading))
		var right := Vector2(fwd.y, -fwd.x)
		# Draw left (-1) and right (+1) forewing + hindwing
		for side in [-1.0, 1.0]:
			var sx: Vector2 = right * (side * wing_spread)
			var fore := PackedVector2Array([
				pos + fwd * (bs * 0.15),
				pos + fwd * (bs * 0.95) + sx * (bs * 0.85),
				pos + fwd * (bs * 0.40) + sx * (bs * 1.35),
				pos - fwd * (bs * 0.15) + sx * (bs * 0.95),
			])
			var hind := PackedVector2Array([
				pos - fwd * (bs * 0.05),
				pos - fwd * (bs * 0.20) + sx * (bs * 0.90),
				pos - fwd * (bs * 0.80) + sx * (bs * 0.72),
				pos - fwd * (bs * 0.70) + sx * (bs * 0.18),
			])
			_atmosphere.draw_colored_polygon(hind, rim_col)
			_atmosphere.draw_colored_polygon(fore, rim_col)
			# Inner colorful wing fill slightly inset
			var fore_in := PackedVector2Array([
				pos + fwd * (bs * 0.15),
				pos + fwd * (bs * 0.80) + sx * (bs * 0.72),
				pos + fwd * (bs * 0.36) + sx * (bs * 1.12),
				pos - fwd * (bs * 0.10) + sx * (bs * 0.80),
			])
			var hind_in := PackedVector2Array([
				pos - fwd * (bs * 0.08),
				pos - fwd * (bs * 0.22) + sx * (bs * 0.74),
				pos - fwd * (bs * 0.68) + sx * (bs * 0.58),
				pos - fwd * (bs * 0.60) + sx * (bs * 0.16),
			])
			_atmosphere.draw_colored_polygon(hind_in, bcol)
			_atmosphere.draw_colored_polygon(fore_in, bcol)
			_atmosphere.draw_circle(pos + fwd * (bs * 0.38) + sx * (bs * 0.65), bs * 0.16, spot_col)
		# Slender body + delicate antennae
		var body_col := Color(0.22, 0.14, 0.07, bcol.a)
		_atmosphere.draw_line(pos - fwd * (bs * 0.55), pos + fwd * (bs * 0.45), body_col, maxf(1.4, px_scale * 1.4))
		_atmosphere.draw_line(pos + fwd * (bs * 0.45), pos + fwd * (bs * 0.85) - right * (bs * 0.24), body_col, maxf(0.8, px_scale * 0.7))
		_atmosphere.draw_line(pos + fwd * (bs * 0.45), pos + fwd * (bs * 0.85) + right * (bs * 0.24), body_col, maxf(0.8, px_scale * 0.7))


func get_elapsed() -> float:
	return _elapsed
