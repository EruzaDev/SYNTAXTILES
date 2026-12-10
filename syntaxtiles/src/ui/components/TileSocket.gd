extends Control

@export var socket_id := "socket"
@export var accepts_tiles := true
var highlighted := false


func _ready() -> void:
	add_to_group("tile_sockets")


func set_highlight(value: bool) -> void:
	highlighted = value
	queue_redraw()


func _draw() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1f2d3d")
	style.border_color = Color("f59e0b") if highlighted else Color("7b8fa6")
	style.set_border_width_all(3 if highlighted else 2)
	style.set_corner_radius_all(14)
	style.content_margin_bottom = 4
	draw_style_box(style, Rect2(Vector2.ZERO, size))
