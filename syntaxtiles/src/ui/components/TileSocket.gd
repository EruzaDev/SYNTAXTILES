extends Control

@export var socket_id := "socket"
@export var accepts_tiles := true
@export var wooden_frame := false
var highlighted := false


func _ready() -> void:
	add_to_group("tile_sockets")


func set_highlight(value: bool) -> void:
	highlighted = value
	queue_redraw()


func _draw() -> void:
	if wooden_frame:
		var wood := StyleBoxFlat.new()
		wood.bg_color = Color("6e4423")
		wood.border_color = Color("4a2b13")
		wood.set_border_width_all(3)
		wood.border_width_bottom = 6
		wood.set_corner_radius_all(14)
		draw_style_box(wood, Rect2(Vector2.ZERO, size))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1f2d3d")
	style.border_color = Color("f59e0b") if highlighted or wooden_frame else Color("7b8fa6")
	style.set_border_width_all(3 if highlighted else 2)
	style.set_corner_radius_all(14)
	style.content_margin_bottom = 4
	var inset := 6.0 if wooden_frame else 0.0
	draw_style_box(style, Rect2(Vector2(inset, inset), size - Vector2(inset * 2, inset * 2)))
