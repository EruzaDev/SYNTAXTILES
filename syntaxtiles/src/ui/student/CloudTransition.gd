class_name CloudTransition
extends CanvasLayer

const SFX := preload("res://src/ui/components/SfxPlayer.gd")

signal covered
signal finished

var _canvas: Control
var _progress: float = 0.0 # 0.0 = open, 1.0 = fully covered by clouds
var _phase: String = "idle" # "cover", "hold", "reveal"
var _phase_t: float = 0.0
var _on_covered: Callable = Callable()
var _clouds: Array[Dictionary] = []


func _ready() -> void:
	layer = 145
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_clouds)
	add_child(_canvas)
	_init_clouds()


func _init_clouds() -> void:
	# 16 layered cumulus clouds sweeping in from all sides to blanket the viewport
	_clouds = [
		# Outer perimeter clouds (start outside viewport, sweep inward)
		{"start": Vector2(-0.35, 0.12), "end": Vector2(0.18, 0.14), "r": 0.30, "tint": 0},
		{"start": Vector2(1.35, 0.10),  "end": Vector2(0.82, 0.13), "r": 0.31, "tint": 1},
		{"start": Vector2(-0.38, 0.42), "end": Vector2(0.16, 0.42), "r": 0.34, "tint": 1},
		{"start": Vector2(1.38, 0.40),  "end": Vector2(0.84, 0.42), "r": 0.35, "tint": 0},
		{"start": Vector2(-0.36, 0.72), "end": Vector2(0.18, 0.72), "r": 0.34, "tint": 0},
		{"start": Vector2(1.36, 0.74),  "end": Vector2(0.82, 0.74), "r": 0.34, "tint": 1},
		{"start": Vector2(-0.32, 0.96), "end": Vector2(0.22, 0.94), "r": 0.32, "tint": 1},
		{"start": Vector2(1.32, 0.96),  "end": Vector2(0.78, 0.94), "r": 0.32, "tint": 0},
		# Top & bottom clouds
		{"start": Vector2(0.48, -0.35), "end": Vector2(0.50, 0.08), "r": 0.34, "tint": 0},
		{"start": Vector2(0.52, 1.35),  "end": Vector2(0.50, 0.92), "r": 0.34, "tint": 0},
		# Center billowing hero clouds
		{"start": Vector2(-0.25, 0.28), "end": Vector2(0.42, 0.30), "r": 0.32, "tint": 2},
		{"start": Vector2(1.25, 0.30),  "end": Vector2(0.58, 0.32), "r": 0.32, "tint": 2},
		{"start": Vector2(-0.25, 0.58), "end": Vector2(0.40, 0.56), "r": 0.35, "tint": 2},
		{"start": Vector2(1.25, 0.60),  "end": Vector2(0.60, 0.58), "r": 0.35, "tint": 2},
		{"start": Vector2(0.50, -0.25), "end": Vector2(0.50, 0.46), "r": 0.36, "tint": 2},
		{"start": Vector2(0.50, 1.25),  "end": Vector2(0.50, 0.78), "r": 0.34, "tint": 2},
	]


func play(on_covered_cb: Callable = Callable()) -> void:
	_on_covered = on_covered_cb
	if DisplayServer.get_name() == "headless":
		if _on_covered.is_valid():
			_on_covered.call()
		covered.emit()
		finished.emit()
		queue_free()
		return
	_phase = "cover"
	_phase_t = 0.0
	_progress = 0.0
	SFX.play(self, "cloud_whoosh")
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


func _process(delta: float) -> void:
	if _phase == "idle":
		return
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	var cover_dur := 0.22 if reduced else 0.52
	var hold_dur := 0.06 if reduced else 0.14
	var reveal_dur := 0.22 if reduced else 0.55

	_phase_t += delta
	if _phase == "cover":
		var u := clampf(_phase_t / cover_dur, 0.0, 1.0)
		_progress = u * u * (3.0 - 2.0 * u)
		if u >= 1.0:
			_progress = 1.0
			_phase = "hold"
			_phase_t = 0.0
			if _on_covered.is_valid():
				_on_covered.call()
			covered.emit()
	elif _phase == "hold":
		_progress = 1.0
		if _phase_t >= hold_dur:
			_phase = "reveal"
			_phase_t = 0.0
	elif _phase == "reveal":
		var u := clampf(_phase_t / reveal_dur, 0.0, 1.0)
		var eased := u * u * (3.0 - 2.0 * u)
		_progress = 1.0 - eased
		if u >= 1.0:
			_progress = 0.0
			_phase = "idle"
			finished.emit()
			queue_free()
			return
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


func _draw_clouds() -> void:
	if _canvas == null or _progress <= 0.001:
		return
	var sz := _canvas.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		sz = get_viewport().get_visible_rect().size
	var diag := maxf(sz.x, sz.y)

	# Soft sky-cream mist wash as clouds close in so no gaps peek through at peak cover
	var wash_alpha := clampf((_progress - 0.52) / 0.42, 0.0, 1.0) * 0.96
	if wash_alpha > 0.001:
		_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.95, 0.97, 1.0, wash_alpha))

	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	if reduced:
		_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.97, 0.98, 1.0, _progress))
		return

	# Draw layered fluffy cumulus clusters
	for c in _clouds:
		var start_p: Vector2 = c.start
		var end_p: Vector2 = c.end
		var pos_n := start_p.lerp(end_p, _progress)
		var center := Vector2(pos_n.x * sz.x, pos_n.y * sz.y)
		var rad := float(c.r) * diag * (0.72 + 0.36 * _progress)
		var alpha := clampf(_progress * 1.45, 0.0, 0.98)
		var shadow_col := Color(0.76, 0.86, 0.96, alpha * 0.85)
		var body_col := Color(0.97, 0.98, 1.0, alpha) if int(c.tint) != 1 else Color(0.94, 0.97, 1.0, alpha)
		var rim_col := Color(1.0, 0.99, 0.94, alpha)

		# Under-shadow puffs
		_canvas.draw_circle(center + Vector2(0.0, rad * 0.14), rad * 0.72, shadow_col)
		_canvas.draw_circle(center + Vector2(-rad * 0.45, rad * 0.18), rad * 0.52, shadow_col)
		_canvas.draw_circle(center + Vector2(rad * 0.46, rad * 0.16), rad * 0.54, shadow_col)

		# Main billowy cloud body
		_canvas.draw_circle(center, rad * 0.70, body_col)
		_canvas.draw_circle(center + Vector2(-rad * 0.44, rad * 0.06), rad * 0.52, body_col)
		_canvas.draw_circle(center + Vector2(rad * 0.46, rad * 0.05), rad * 0.54, body_col)
		_canvas.draw_circle(center + Vector2(-rad * 0.18, -rad * 0.24), rad * 0.50, rim_col)
		_canvas.draw_circle(center + Vector2(rad * 0.22, -rad * 0.20), rad * 0.46, rim_col)
