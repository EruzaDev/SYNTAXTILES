extends CanvasLayer

signal choice_submitted(choice_id: String)

const CHOICE = preload("res://src/ui/components/ReasoningChoiceTile.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const BOARD_TEXTURE = preload("res://assets/boards/board.png")
const RIBBON = preload("res://assets/boards/ribbon.png")

var _question: Dictionary = {}
var _selected := ""
var _busy := false
var _choices: VBoxContainer
var _hint: Label
var _heading: Label
var _submit: TextureButton
var _choice_nodes := {}


func _ready() -> void:
	layer = 110
	visible = false
	_build()


func present(question: Dictionary, initially_correct: bool) -> void:
	_question = question.duplicate(true)
	_selected = ""
	_busy = false
	visible = true
	_heading.text = "Correct! Now explain why." if initially_correct else "Let's understand the correct answer."
	_hint.text = ""
	for child in _choices.get_children(): child.queue_free()
	_choice_nodes.clear()
	var prompt := Label.new()
	prompt.text = question.get("question", "")
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_color", Color("231910"))
	prompt.add_theme_font_size_override("font_size", 17)
	_choices.add_child(prompt)
	var group := ButtonGroup.new()
	for entry in question.get("choices", []):
		var tile = CHOICE.instantiate()
		var chars_per_line := maxi(12, int((get_viewport().get_visible_rect().size.x - 150.0) / 8.0))
		var estimated_lines := ceili(float(str(entry.text).length()) / chars_per_line)
		tile.custom_minimum_size = Vector2(0, maxi(86, estimated_lines * 20 + 22))
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.choice_text = entry.text
		tile.get_node("Label").add_theme_font_size_override("font_size", 14)
		tile.button_group = group
		tile.toggled.connect(_on_selected.bind(entry.id))
		_choices.add_child(tile)
		_choice_nodes[entry.id] = tile
	_submit.disabled = true


func _on_selected(pressed: bool, choice_id: String) -> void:
	if pressed and not _busy:
		_selected = choice_id
		if _choice_nodes.has(choice_id): _choice_nodes[choice_id].modulate = Color.WHITE
		_submit.disabled = false


func _submit_choice() -> void:
	if _busy or _selected.is_empty(): return
	_busy = true
	_submit.disabled = true
	choice_submitted.emit(_selected)


func show_feedback(correct: bool, hint: String) -> void:
	if _choice_nodes.has(_selected):
		_choice_nodes[_selected].modulate = Color(0.55, 1.0, 0.65) if correct else Color(1.0, 0.55, 0.55)
	_hint.text = "Reason verified!" if correct else hint
	_hint.add_theme_color_override("font_color", Color("15803d") if correct else Color("b91c1c"))
	if not correct:
		_busy = false
		_selected = ""
		for node in _choice_nodes.values(): node.set_pressed_no_signal(false)
		for node in _choice_nodes.values(): node._on_toggled(false)


func _build() -> void:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.05, 0.06, 0.75)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(scrim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right"]: margin.add_theme_constant_override(key, 20)
	for key in ["margin_top", "margin_bottom"]: margin.add_theme_constant_override(key, 30)
	overlay.add_child(margin)
	var panel := NinePatchRect.new()
	panel.texture = BOARD_TEXTURE
	panel.patch_margin_left = 35
	panel.patch_margin_right = 35
	panel.patch_margin_top = 35
	panel.patch_margin_bottom = 35
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(panel)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right"]: inset.add_theme_constant_override(key, 32)
	for key in ["margin_top", "margin_bottom"]: inset.add_theme_constant_override(key, 35)
	panel.add_child(inset)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	inset.add_child(stack)
	var banner := TextureRect.new()
	banner.texture = RIBBON
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.custom_minimum_size.y = 32
	stack.add_child(banner)
	var title := Label.new()
	title.text = "JUSTIFY YOUR ANSWER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("006030"))
	title.add_theme_font_size_override("font_size", 18)
	stack.add_child(title)
	_heading = Label.new()
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_color_override("font_color", Color("231910"))
	_heading.add_theme_font_size_override("font_size", 14)
	stack.add_child(_heading)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	_choices = VBoxContainer.new()
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices.add_theme_constant_override("separation", 8)
	scroll.add_child(_choices)
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_hint)
	_submit = BUTTON.instantiate()
	_submit.label = "Submit Justification"
	_submit.custom_minimum_size = Vector2(0, 58)
	_submit.pressed.connect(_submit_choice)
	stack.add_child(_submit)
