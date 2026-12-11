extends Control

var accepts_tiles := true
var token_id := ""
var highlighted := false
var has_role := false


func _ready() -> void:
	add_to_group("tile_sockets")
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_highlight(value: bool) -> void:
	highlighted = value
	queue_redraw()


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	if highlighted:
		var glow := StyleBoxFlat.new()
		glow.bg_color = Color(1.0, 0.78, 0.20, 0.32)
		glow.border_color = Color("f59e0b")
		glow.set_border_width_all(3)
		glow.set_corner_radius_all(8)
		draw_style_box(glow, Rect2(Vector2.ZERO, size))
	elif accepts_tiles and not has_role:
		# Subtle dashed drop-guide border so students see words accept dropped tiles
		var r := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
		var dash_col := Color("b47b38", 0.50)
		draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), dash_col, 1.5, 5.0)
		draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, dash_col, 1.5, 5.0)
		draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), dash_col, 1.5, 5.0)
		draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, dash_col, 1.5, 5.0)
