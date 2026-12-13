extends Control

@export var socket_id := "socket"
@export var accepts_tiles := true
@export var wooden_frame := false
var highlighted := false
var feedback_state := ""
var _guide_aspect: float = 0.0
var _guide_radius_ratio: float = 0.24
static var _shape_cache := {}


func set_guide_texture(tex: Texture2D) -> void:
	if tex == null:
		_guide_aspect = 0.0
		_guide_radius_ratio = 0.24
		queue_redraw()
		return
	var key := tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_instance_id())
	if _shape_cache.has(key):
		var cached: Dictionary = _shape_cache[key]
		_guide_aspect = float(cached.aspect)
		_guide_radius_ratio = float(cached.radius)
		queue_redraw()
		return
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	var used: Rect2i = img.get_used_rect()
	if used.size.x < 4 or used.size.y < 4:
		return
	var aspect := float(used.size.x) / float(used.size.y)
	# Measure corner roundness from the opaque silhouette's top-left corner
	var sample_y := mini(used.end.y - 1, used.position.y + maxi(1, int(round(float(used.size.y) * 0.04))))
	var dx := 0
	var max_x := mini(used.end.x - 1, used.position.x + int(used.size.x * 0.5))
	for x in range(used.position.x, max_x):
		if img.get_pixel(x, sample_y).a > 0.35:
			dx = x - used.position.x
			break
	var sample_x := mini(used.end.x - 1, used.position.x + maxi(1, int(round(float(used.size.x) * 0.04))))
	var dy := 0
	var max_y := mini(used.end.y - 1, used.position.y + int(used.size.y * 0.5))
	for y in range(used.position.y, max_y):
		if img.get_pixel(sample_x, y).a > 0.35:
			dy = y - used.position.y
			break
	var min_dim := float(mini(used.size.x, used.size.y))
	var radius_px := float(maxi(dx, dy)) * 1.18
	var radius_ratio := clampf(radius_px / maxf(1.0, min_dim), 0.08, 0.5)
	_shape_cache[key] = {"aspect": aspect, "radius": radius_ratio}
	_guide_aspect = aspect
	_guide_radius_ratio = radius_ratio
	queue_redraw()


func tile_content_rect() -> Rect2:
	var inset := 8.0 if wooden_frame else 2.0
	return Rect2(Vector2(inset, inset), (size - Vector2.ONE * inset * 2.0).max(Vector2.ZERO))


func _ready() -> void:
	add_to_group("tile_sockets")


func set_highlight(value: bool) -> void:
	highlighted = value
	queue_redraw()


func set_feedback_state(state: String) -> void:
	feedback_state = state
	queue_redraw()


func _draw() -> void:
	if wooden_frame:
		var wood := StyleBoxFlat.new()
		wood.bg_color = Color("6b3f1d")
		wood.border_color = Color("3b1e0a")
		wood.set_border_width_all(3)
		wood.border_width_bottom = 6
		wood.set_corner_radius_all(16)
		draw_style_box(wood, Rect2(Vector2.ZERO, size))
	var inset := 6.0 if wooden_frame else 0.0
	var inner_rect := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
	var style := StyleBoxFlat.new()
	if feedback_state == "correct" or feedback_state == "locked":
		style.bg_color = Color("14532d", 0.92)
		style.border_color = Color("4ade80")
		style.set_border_width_all(3)
	elif feedback_state == "incorrect":
		style.bg_color = Color("7f1d1d", 0.92)
		style.border_color = Color("f87171")
		style.set_border_width_all(3)
	else:
		style.bg_color = Color("2b190d", 0.88) if wooden_frame else Color("1f2d3d", 0.90)
		if highlighted:
			style.bg_color = Color("432912", 0.94) if wooden_frame else Color("2a3f54", 0.95)
		style.border_color = Color("fbbf24") if highlighted else (Color("d99b38") if wooden_frame else Color("94a3b8"))
		style.set_border_width_all(3 if highlighted else 2)
	style.set_corner_radius_all(12)
	draw_style_box(style, inner_rect)

	# Clear inner dashed drop-guide matching the tile image's dimensions & corner roundness
	if accepts_tiles and feedback_state.is_empty():
		var pad := inset + 7.0
		var bounds := Rect2(Vector2(pad, pad), size - Vector2(pad * 2.0, pad * 2.0))
		if bounds.size.x > 16.0 and bounds.size.y > 12.0:
			var r := _fit_guide_rect(bounds)
			var radius := clampf(minf(r.size.x, r.size.y) * _guide_radius_ratio, 4.0, minf(r.size.x, r.size.y) * 0.5)
			var dash_col := Color("fde68a", 0.95) if highlighted else Color("f6d57a", 0.72)
			var w := 2.6 if highlighted else 2.0
			_draw_dashed_rounded_rect(r, radius, dash_col, w, 6.5, 4.5)


func _fit_guide_rect(bounds: Rect2) -> Rect2:
	if _guide_aspect <= 0.05:
		return bounds
	var bw := bounds.size.x
	var bh := bounds.size.y
	var target_w := bw
	var target_h := bw / _guide_aspect
	if target_h > bh:
		target_h = bh
		target_w = bh * _guide_aspect
	var pos := bounds.position + (bounds.size - Vector2(target_w, target_h)) * 0.5
	return Rect2(pos, Vector2(target_w, target_h))


func _draw_dashed_rounded_rect(r: Rect2, radius: float, col: Color, width: float, dash_len: float, gap_len: float) -> void:
	var rad := clampf(radius, 0.0, minf(r.size.x, r.size.y) * 0.5)
	var pts: Array[Vector2] = []
	var steps := 10
	var corners := [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI * 0.5, 0.0],
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0, PI * 0.5],
		[Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5, PI],
		[Vector2(r.position.x + rad, r.position.y + rad), PI, PI * 1.5],
	]
	for c in corners:
		var center: Vector2 = c[0]
		var a0: float = c[1]
		var a1: float = c[2]
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var ang := lerpf(a0, a1, t)
			pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	if pts.size() < 2:
		return
	pts.append(pts[0])
	var drawing := true
	var rem := dash_len
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if seg < 0.001:
			continue
		var dir := (b - a) / seg
		var cursor := 0.0
		while cursor < seg:
			var step_d := minf(rem, seg - cursor)
			var p0 := a + dir * cursor
			var p1 := a + dir * (cursor + step_d)
			if drawing:
				draw_line(p0, p1, col, width, true)
			cursor += step_d
			rem -= step_d
			if rem <= 0.001:
				drawing = not drawing
				rem = dash_len if drawing else gap_len
