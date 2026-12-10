extends Control

var accepts_tiles := true
var token_id := ""
var highlighted := false


func _ready() -> void:
	add_to_group("tile_sockets")
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_highlight(value: bool) -> void:
	highlighted = value
	queue_redraw()


func _draw() -> void:
	if highlighted:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.65, 0.1, 0.35), true)
