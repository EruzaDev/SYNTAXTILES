extends VBoxContainer

const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const SOCKET = preload("res://src/ui/components/TileSocket.tscn")
const DRAG = preload("res://src/ui/interaction/DragController.tscn")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
var _socket: Control
var _feedback: Label
var _drag: CanvasLayer

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_add_text("Three stages: clauses, components and sentence structure.")
	_add_text("Try lifting the tile into the slot. You can also tap the tile, then tap the slot.")
	_socket = SOCKET.instantiate()
	_socket.custom_minimum_size = Vector2(90, 90)
	_socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_socket)
	var tile = TILE.instantiate()
	tile.tile_id = "tutorial"
	tile.artwork = "res://assets/clauses/glossy_independent_clause_tile.png"
	tile.custom_minimum_size = Vector2(90, 90)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(tile)
	_feedback = _add_text("Drag the tile upward.")
	_add_text("Select a word or phrase before placing a component tile. Each stage needs a justification; review corrections and try again.")
	_drag = DRAG.instantiate()
	add_child(_drag)
	_drag.drop_requested.connect(_dropped)


func _dropped(tile: Control, target: Control) -> void:
	if tile.tile_id != "tutorial" or target != _socket: return
	tile.set_visual_state("correct")
	_feedback.text = "Nice! The tile snapped into the slot."
	var display = TILE.instantiate()
	display.artwork = tile.artwork
	display.interaction_enabled = false
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_socket.add_child(display)
	_drag.set_interaction_enabled(false)


func _add_text(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", STYLE.body_font())
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_constant_override("line_spacing", 4)
	label.add_theme_color_override("font_color", Color("261005"))
	var padding := StyleBoxEmpty.new()
	padding.content_margin_left = 26
	padding.content_margin_right = 26
	padding.content_margin_top = 8
	padding.content_margin_bottom = 8
	label.add_theme_stylebox_override("normal", padding)
	add_child(label)
	return label


func _draw() -> void:
	draw_style_box(STYLE.svg_plaque(24, 18), Rect2(Vector2.ZERO, size))
