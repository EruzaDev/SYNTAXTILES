extends VBoxContainer

const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const SOCKET = preload("res://src/ui/components/TileSocket.tscn")
const DRAG = preload("res://src/ui/interaction/DragController.tscn")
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
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color("231910"))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	return label
