extends CanvasLayer

signal choice_submitted(choice_id: String)

const CHOICE = preload("res://src/ui/components/ReasoningChoiceTile.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const BOARD_TEXTURE = preload("res://assets/boards/board.png")
const RIBBON = preload("res://assets/boards/ribbon.png")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")

var _question: Dictionary = {}
var _panel: PanelContainer
var _selected := ""
var _busy := false
var _choices: VBoxContainer
var _hint: Label
var _heading: Label
var _summary: Label
var _submit: TextureButton
var _choice_nodes := {}


func _ready() -> void:
	layer = 110
	visible = false
	_build()


func present(question: Dictionary, initially_correct: bool, context: Dictionary = {}) -> void:
	_question = question.duplicate(true)
	_selected = ""
	_busy = false
	visible = true
	if is_instance_valid(_panel):
		var vp := get_viewport().get_visible_rect().size
		_panel.custom_minimum_size = Vector2(minf(420.0, maxf(260.0, vp.x - 36.0)), minf(640.0, vp.y - 56.0))
	_heading.text = "Correct! Now explain why." if initially_correct else "Let's understand the correct answer."
	var stage := int(context.get("stage", 0))
	var original: Variant = context.get("original", "")
	var correction: Variant = context.get("correction", "")
	var answer := "Components submitted" if original is Array else str(original).replace("_", " ").capitalize()
	var fixed := "Corrected labels are shown" if correction is Array else str(correction).replace("_", " ").capitalize()
	_summary.text = ("Stage %d • " % stage if stage > 0 else "") + ("Your answer: " + answer if initially_correct else "Your answer: " + answer + "  •  Correction: " + fixed)
	_summary.visible = not context.is_empty()
	_hint.text = ""
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_choice_nodes.clear()
	var prompt := Label.new()
	prompt.text = question.get("question", "")
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_override("font", STYLE.body_font())
	prompt.add_theme_color_override("font_color", Color("261005"))
	prompt.add_theme_font_size_override("font_size", 16)
	var p_pad := StyleBoxEmpty.new()
	p_pad.content_margin_top = 8
	p_pad.content_margin_bottom = 4
	prompt.add_theme_stylebox_override("normal", p_pad)
	_choices.add_child(prompt)
	if not str(context.get("sentence", "")).is_empty():
		var sentence := Label.new()
		sentence.text = "“" + str(context.sentence) + "”"
		sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sentence.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sentence.add_theme_font_override("font", STYLE.body_font())
		sentence.add_theme_color_override("font_color", Color("33190b"))
		sentence.add_theme_font_size_override("font_size", 14)
		_choices.add_child(sentence)
	var group := ButtonGroup.new()
	for entry in question.get("choices", []):
		var tile = CHOICE.instantiate()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.choice_text = entry.text
		var choice_label: Label = tile.get_node("Label")
		choice_label.add_theme_font_override("font", STYLE.body_font())
		choice_label.add_theme_font_size_override("font_size", 14)
		tile.button_group = group
		tile.toggled.connect(_on_selected.bind(entry.id))
		_choices.add_child(tile)
		# Measure wrapping with the actual font. Character counts underestimate
		# wide glyphs and cause long teacher-authored choices to overlap.
		var text_width := maxf(64.0, get_viewport().get_visible_rect().size.x - 140.0)
		var font: Font = choice_label.get_theme_font("font")
		var text_size: Vector2 = font.get_multiline_string_size(str(entry.text), HORIZONTAL_ALIGNMENT_CENTER, text_width, 14, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)
		tile.custom_minimum_size = Vector2(0, maxi(72, ceili(text_size.y) + 36))
		choice_label.resized.connect(_fit_choice.bind(tile))
		_fit_choice.call_deferred(tile)
		_choice_nodes[entry.id] = tile
	_submit.disabled = true


func _fit_choice(tile: Control) -> void:
	if not is_instance_valid(tile): return
	var label: Label = tile.get_node("Label")
	if tile.size.x < 150 or label.size.x < 100: return
	var needed := maxi(72, ceili(label.get_combined_minimum_size().y) + 20)
	if not is_equal_approx(float(needed), tile.custom_minimum_size.y): tile.custom_minimum_size.y = needed


func _on_selected(pressed: bool, choice_id: String) -> void:
	if pressed and not _busy:
		_selected = choice_id
		SFX.play(self, "click", 0.06)
		for node in _choice_nodes.values():
			node.modulate = Color.WHITE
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
	overlay.theme = STYLE.app_theme()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.05, 0.06, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	_panel = panel
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(24, 18))
	var viewport := get_viewport().get_visible_rect().size
	panel.custom_minimum_size = Vector2(minf(420.0, maxf(260.0, viewport.x - 36.0)), minf(640.0, viewport.y - 56.0))
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	var banner_center := CenterContainer.new()
	stack.add_child(banner_center)
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(20, 7))
	banner_center.add_child(banner)
	var title := Label.new()
	title.text = "JUSTIFY YOUR ANSWER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_color_override("font_color", Color("fff6dc"))
	title.add_theme_color_override("font_outline_color", Color("1f0b03"))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_font_size_override("font_size", 14)
	banner.add_child(title)
	_summary = Label.new()
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_font_override("font", STYLE.body_font())
	_summary.add_theme_color_override("font_color", Color("6e3b12"))
	_summary.add_theme_font_size_override("font_size", 13)
	stack.add_child(_summary)
	_heading = Label.new()
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_font_override("font", STYLE.body_font())
	_heading.add_theme_color_override("font_color", Color("261005"))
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
	_hint.add_theme_font_override("font", STYLE.body_font())
	stack.add_child(_hint)
	_submit = BUTTON.instantiate()
	_submit.label = "Submit Justification"
	_submit.custom_minimum_size = Vector2(0, 52)
	STYLE.style_texture_button(_submit, "emerald")
	_submit.pressed.connect(_submit_choice)
	stack.add_child(_submit)
