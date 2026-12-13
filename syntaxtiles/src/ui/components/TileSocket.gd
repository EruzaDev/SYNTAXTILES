extends Control

@export var socket_id := "socket"
@export var accepts_tiles := true
@export var wooden_frame := false
var highlighted := false
var feedback_state := ""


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

	# Clear inner dashed drop-guide rectangle when empty/accepting tiles
	if accepts_tiles and feedback_state.is_empty():
		var pad := inset + 7.0
		var r := Rect2(Vector2(pad, pad), size - Vector2(pad * 2.0, pad * 2.0))
		if r.size.x > 16.0 and r.size.y > 12.0:
			var dash_col := Color("fde68a", 0.95) if highlighted else Color("f6d57a", 0.65)
			var w := 2.5 if highlighted else 2.0
			draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), dash_col, w, 7.0)
			draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, dash_col, w, 7.0)
			draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), dash_col, w, 7.0)
			draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, dash_col, w, 7.0)
