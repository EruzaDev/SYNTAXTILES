extends Control

const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const SOCKET = preload("res://src/ui/components/TileSocket.tscn")
const BOARD = preload("res://src/ui/components/SentenceBoard.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const REASON = preload("res://src/ui/components/ReasoningChoiceTile.tscn")
const BANK = preload("res://src/ui/components/TileBank.tscn")
const ARTWORK := {
	"Independent": "res://assets/clauses/glossy_independent_clause_tile.png",
	"Dependent": "res://assets/clauses/glossy_purple_dependent_clause_tile.png",
	"Both": "res://assets/clauses/ic_dc_both_tile.png",
	"Subject": "res://assets/components/glossy_blue_subject_tile.png",
	"Verb": "res://assets/components/glossy_golden_verb_tile.png",
	"Object": "res://assets/components/glossy_purple_object_tile.png",
	"Complement": "res://assets/components/glossy_pink_complement_tile.png",
	"Adverbial": "res://assets/components/glossy_teal_adverbial_grammar_tile.png",
	"Simple": "res://assets/structures/glossy_sapphire_simple_syntax_tile.png",
	"Compound": "res://assets/structures/glossy_compound_puzzle_tile.png",
	"Complex": "res://assets/structures/complex_sentence_structure_badge.png",
	"Compound-Complex": "res://assets/structures/glossy_compound_complex_puzzle_tile.png",
}

@onready var content: VBoxContainer = %Content
@onready var controller: CanvasLayer = $DragController
var _tiles: Array[Control] = []


func _ready() -> void:
	var heading := Label.new()
	heading.text = "DEVELOPMENT GALLERY"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	content.add_child(heading)
	var board := BOARD.instantiate()
	board.get_node("Margin/Scroll/Sentence").text = "Words remain selectable and readable on a responsive sentence board."
	content.add_child(board)
	var bank := BANK.instantiate()
	content.add_child(bank)
	for title in ARTWORK:
		var tile := TILE.instantiate()
		tile.artwork = ARTWORK[title]
		tile.tile_id = title
		tile.custom_minimum_size = Vector2(100, 80) if title in ["Simple", "Compound", "Complex", "Compound-Complex"] else Vector2(85, 85)
		bank.add_child(tile)
		_tiles.append(tile)
	var socket := SOCKET.instantiate()
	socket.custom_minimum_size = Vector2(130, 100)
	socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(socket)
	var hint := Label.new()
	hint.text = "Drag a tile to the socket, or tap a tile and then the socket."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	var choices := REASON.instantiate()
	choices.choice_text = "An authored reason remains editable text."
	content.add_child(choices)
	var button := BUTTON.instantiate()
	button.label = "Game Button"
	content.add_child(button)
	var states := OptionButton.new()
	for state in ["resting", "pressed", "lifted", "dragging", "hovering", "snapped", "correct", "incorrect", "disabled", "locked"]:
		states.add_item(state)
	states.item_selected.connect(func(index: int) -> void:
		for tile in _tiles: tile.set_visual_state(states.get_item_text(index))
	)
	content.add_child(states)
	controller.drop_requested.connect(func(tile: Control, target: Control) -> void:
		hint.text = "Placement intent: %s → %s" % [tile.tile_id, target.socket_id]
	)
