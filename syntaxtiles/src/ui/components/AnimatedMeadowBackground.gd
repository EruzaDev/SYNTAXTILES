class_name AnimatedMeadowBackground
extends Control

const BACKGROUND_TEXTURE := preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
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
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = MEADOW_SHADER
	_backdrop.material = _shader_mat
	add_child(_backdrop)

	_atmosphere = Control.new()
	_atmosphere.name = "Atmosphere"
	_atmosphere.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmosphere.draw.connect(_draw_atmosphere)
	add_child(_atmosphere)


func _sync_shader() -> void:
	if _shader_mat == null:
		return
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	var tex_size := BACKGROUND_TEXTURE.get_size()
	var tex_aspect := tex_size.y / maxf(tex_size.x, 1.0)
	_shader_mat.set_shader_parameter("time_sec", _elapsed)
	_shader_mat.set_shader_parameter("motion_scale", 0.0 if reduced else motion_intensity)
	_shader_mat.set_shader_parameter("texture_aspect", tex_aspect)


func _cover_rect(view_size: Vector2) -> Rect2:
	var tex_size := BACKGROUND_TEXTURE.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2(Vector2.ZERO, view_size)
	var scale := maxf(view_size.x / tex_size.x, view_size.y / tex_size.y)
	var drawn := tex_size * scale
	var origin := (view_size - drawn) * 0.5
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

	# 1. Soft drifting clouds in the upper sky (aligned with visible viewport sky)
	for c in _clouds:
		var cx := fmod(float(c.x) + t * float(c.speed), 1.35) - 0.175
		var pos := Vector2(
			cx * sz.x,
			clampf(cover.position.y + float(c.y) * cover.size.y, sz.y * 0.04, sz.y * 0.24) + sin(t * 0.4 + float(c.x) * 6.0) * 3.0 * px_scale
		)
		var col := Color(1.0, 0.99, 0.95, float(c.alpha))
		var w := float(c.w) * px_scale
		var h := float(c.h) * px_scale
		_atmosphere.draw_circle(pos, h * 0.75, col)
		_atmosphere.draw_circle(pos + Vector2(-w * 0.28, h * 0.14), h * 0.56, col)
		_atmosphere.draw_circle(pos + Vector2(w * 0.30, h * 0.12), h * 0.60, col)

	# 2. Sunlit pollen / firefly motes
	for m in _motes:
		var mx := float(m.x) * sz.x + sin(t * float(m.sx) + float(m.phase)) * float(m.ax) * px_scale
		var my := float(m.y) * sz.y + cos(t * float(m.sy) + float(m.phase) * 0.7) * float(m.ay) * px_scale
		var glow := 0.25 + 0.55 * (0.5 + 0.5 * sin(t * float(m.pulse) + float(m.phase)))
		var r := float(m.r) * px_scale
		_atmosphere.draw_circle(Vector2(mx, my), r * 2.4, Color(1.0, 0.95, 0.70, glow * 0.22))
		_atmosphere.draw_circle(Vector2(mx, my), r, Color(1.0, 0.98, 0.84, glow * 0.78))

	# 3. Drifting tumbling leaves from the sunlit canopy
	for leaf in _leaves:
		var loop_p := fmod(float(leaf.phase) + t * 0.042, 1.0)
		var lx := (float(leaf.x0) + loop_p * (0.95 + float(leaf.vx) * 6.0) + sin(t * float(leaf.freq) + float(leaf.phase) * 9.0) * float(leaf.sway)) * sz.x
		var ly := (float(leaf.y0) + loop_p * (0.92 + float(leaf.vy) * 4.0) + cos(t * float(leaf.freq) * 0.8 + float(leaf.phase) * 5.0) * 0.02) * sz.y
		# Fade in softly from canopy and fade out smoothly near exit
		var edge_alpha := smoothstep(0.0, 0.10, loop_p) * (1.0 - smoothstep(0.84, 1.0, loop_p))
		var base_col: Color = leaf.color
		var col := Color(base_col.r, base_col.g, base_col.b, base_col.a * edge_alpha)
		var angle := t * float(leaf.spin) + float(leaf.phase) * 6.28
		var s := float(leaf.size) * px_scale
		var dir := Vector2(cos(angle), sin(angle))
		var perp := Vector2(-dir.y, dir.x)
		var center := Vector2(lx, ly)
		var pts := PackedVector2Array([
			center - dir * s,
			center + perp * (s * 0.48),
			center + dir * s,
			center - perp * (s * 0.48),
		])
		_atmosphere.draw_colored_polygon(pts, col)
		_atmosphere.draw_line(center - dir * (s * 0.75), center + dir * (s * 0.75), Color(0.95, 0.98, 0.78, col.a * 0.55), maxf(1.0, px_scale))

	# 4. Gentle meadow butterflies (mapped onto visible meadow/flower band)
	for b in _butterflies:
		var bt := t * float(b.speed) + float(b.phase)
		var bx := (float(b.cx) + sin(bt) * float(b.rx)) * sz.x
		var by := clampf(cover.position.y + (float(b.cy) + sin(bt * 2.0) * float(b.ry)) * cover.size.y, sz.y * 0.42, sz.y * 0.90)
		var wing_spread := 0.35 + 0.65 * absf(sin(t * float(b.flap) + float(b.phase)))
		var bs := float(b.size) * px_scale
		var bcol: Color = b.color
		var pos := Vector2(bx, by)
		# Left and right flapping wings
		var left_wing := PackedVector2Array([
			pos,
			pos + Vector2(-bs * 1.15 * wing_spread, -bs * 0.75),
			pos + Vector2(-bs * 0.85 * wing_spread, bs * 0.55),
		])
		var right_wing := PackedVector2Array([
			pos,
			pos + Vector2(bs * 1.15 * wing_spread, -bs * 0.75),
			pos + Vector2(bs * 0.85 * wing_spread, bs * 0.55),
		])
		_atmosphere.draw_colored_polygon(left_wing, bcol)
		_atmosphere.draw_colored_polygon(right_wing, bcol)
		_atmosphere.draw_circle(pos, 1.3 * px_scale, Color(0.25, 0.16, 0.08, bcol.a))


func get_elapsed() -> float:
	return _elapsed
