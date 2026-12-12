extends VBoxContainer

const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const SOCKET = preload("res://src/ui/components/TileSocket.tscn")
const DRAG = preload("res://src/ui/interaction/DragController.tscn")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")
var _socket: Control
var _feedback: Label
var _drag: CanvasLayer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_add_text("Master sentences in 3 stages: Clauses, Parts, and Structure!")
	_add_section("TRY IT!", "Drag the tile upward into the dashed box (or tap the tile, then tap the box).")
	_socket = SOCKET.instantiate()
	_socket.wooden_frame = true
	_socket.custom_minimum_size = Vector2(104, 104)
	_socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_socket)
	var tile = TILE.instantiate()
	tile.tile_id = "tutorial"
	tile.artwork = "res://assets/clauses/glossy_independent_clause_tile.png"
	tile.custom_minimum_size = Vector2(88, 88)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(tile)
	_feedback = _add_text("Drag the tile into the box above!")

	_add_section("STAGE 1 • CLAUSES", "Read the sentence and drag Independent, Dependent, or Both into the drop box.")
	_add_section(
		"STAGE 2 • SENTENCE PARTS",
		"• Single word: Tap one word, then drag a tile onto it.\n• Whole phrase (like an Adverbial clause): Tap the first word, then tap the last word to highlight the whole phrase, then drag the tile!\n• Multiple clauses: Use the Scope picker at the top to label each clause, or tap Add part for split phrases."
	)
	_add_color_legend()
	_add_section("STAGE 3 • STRUCTURE", "Choose Simple, Compound, Complex, or Compound-Complex and drop it in the box.")
	_add_section("JUSTIFY & EARN STARS", "After each stage, pick why your answer fits. Finish before time runs out to earn Bronze (1★), Silver (2★), or Gold (3★) podiums on the Adventure Map!")

	_drag = DRAG.instantiate()
	add_child(_drag)
	_drag.drop_requested.connect(_dropped)


func _dropped(tile: Control, target: Control) -> void:
	if tile.tile_id != "tutorial" or target != _socket: return
	SFX.play(self, "correct")
	_socket.set_feedback_state("correct")
	tile.set_visual_state("correct")
	_feedback.text = "Nice! The tile snapped right into the box!"
	var display = TILE.instantiate()
	display.artwork = tile.artwork
	display.interaction_enabled = false
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.offset_left = 10
	display.offset_top = 10
	display.offset_right = -10
	display.offset_bottom = -10
	_socket.add_child(display)
	_drag.set_interaction_enabled(false)


func _add_section(heading: String, body_text: String) -> void:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fffaf0", 0.92)
	sb.border_color = Color("d4a359")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_child(card)
	add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var h := Label.new()
	h.text = heading
	h.add_theme_font_override("font", STYLE.TITLE_FONT)
	h.add_theme_font_size_override("font_size", 13)
	h.add_theme_color_override("font_color", Color("6e3b12"))
	box.add_child(h)
	var b := Label.new()
	b.text = body_text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_override("font", STYLE.body_font())
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_constant_override("line_spacing", 3)
	b.add_theme_color_override("font_color", Color("261005"))
	box.add_child(b)


func _add_color_legend() -> void:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_child(flow)
	add_child(m)
	for entry in [
		["S • Subject", Color("2563eb")],
		["V • Verb", Color("d97706")],
		["O • Object", Color("7c3aed")],
		["C • Complement", Color("db2777")],
		["A • Adverbial", Color("0d9488")],
	]:
		var pill := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = entry[1]
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		pill.add_theme_stylebox_override("panel", sb)
		var l := Label.new()
		l.text = entry[0]
		l.add_theme_font_override("font", STYLE.body_font())
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color("ffffff"))
		pill.add_child(l)
		flow.add_child(pill)


func _add_text(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", STYLE.body_font())
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_constant_override("line_spacing", 4)
	label.add_theme_color_override("font_color", Color("261005"))
	var padding := StyleBoxEmpty.new()
	padding.content_margin_left = 24
	padding.content_margin_right = 24
	padding.content_margin_top = 4
	padding.content_margin_bottom = 4
	label.add_theme_stylebox_override("normal", padding)
	add_child(label)
	return label


func _draw() -> void:
	draw_style_box(STYLE.svg_plaque(24, 18), Rect2(Vector2.ZERO, size))
