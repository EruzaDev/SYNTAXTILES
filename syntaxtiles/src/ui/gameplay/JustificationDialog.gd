extends CanvasLayer

signal choice_submitted(choice_id: String)

const CHOICE = preload("res://src/ui/components/ReasoningChoiceTile.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")
const LETTERS := ["A", "B", "C", "D"]

var _question: Dictionary = {}
var _panel: PanelContainer
var _selected := ""
var _busy := false
var _choices: VBoxContainer
var _hint: Label
var _heading: Label
var _summary: Label
var _stage_pill_label: Label
var _stage_dots: Array[Panel] = []
var _summary_card: PanelContainer
var _submit: TextureButton
var _choice_nodes := {}
var _rng := RandomNumberGenerator.new()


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
		_panel.custom_minimum_size = Vector2(minf(410.0, maxf(268.0, vp.x - 32.0)), minf(620.0, vp.y - 68.0))

	var stage := int(context.get("stage", 0))
	var stage_names := {1: "Stage 1 — Clauses", 2: "Stage 2 — Components", 3: "Stage 3 — Structure"}
	if is_instance_valid(_stage_pill_label):
		_stage_pill_label.text = stage_names.get(stage, "Justification")
	for i in range(_stage_dots.size()):
		var dot_sb := StyleBoxFlat.new()
		var active_dot := (i + 1) == stage
		var done_dot := (i + 1) < stage
		dot_sb.bg_color = Color("f59e0b") if active_dot else (Color("15803d") if done_dot else Color("d6ccb4"))
		dot_sb.border_color = Color("b45309") if active_dot else (Color("166534") if done_dot else Color("b8ad94"))
		dot_sb.set_border_width_all(1)
		dot_sb.set_corner_radius_all(8)
		_stage_dots[i].add_theme_stylebox_override("panel", dot_sb)

	if is_instance_valid(_summary_card):
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color("fffbf0")
		card_sb.border_color = Color("15803d", 0.55) if initially_correct else Color("dc2626", 0.55)
		card_sb.set_border_width_all(2)
		card_sb.border_width_bottom = 4
		card_sb.set_corner_radius_all(12)
		card_sb.content_margin_left = 12
		card_sb.content_margin_right = 12
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		_summary_card.add_theme_stylebox_override("panel", card_sb)

	_heading.text = "✓ Correct! Now explain why." if initially_correct else "Let's understand the correct answer."
	_heading.add_theme_color_override("font_color", Color("15803d") if initially_correct else Color("b91c1c"))
	var original: Variant = context.get("original", "")
	var correction: Variant = context.get("correction", "")
	var answer := "Components submitted" if original is Array else str(original).replace("_", " ").capitalize()
	var fixed := "Corrected labels are shown" if correction is Array else str(correction).replace("_", " ").capitalize()
	_summary.text = ("Your answer: " + answer if initially_correct else "Your answer: " + answer + "  •  Correct: " + fixed)
	_summary.visible = not context.is_empty()
	_hint.text = ""

	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_choice_nodes.clear()

	# Question prompt
	var prompt := Label.new()
	prompt.text = question.get("question", "")
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prompt.add_theme_font_override("font", STYLE.body_font())
	prompt.add_theme_color_override("font_color", Color("231910"))
	prompt.add_theme_font_size_override("font_size", 15)
	var p_pad := StyleBoxEmpty.new()
	p_pad.content_margin_top = 4
	p_pad.content_margin_bottom = 2
	prompt.add_theme_stylebox_override("normal", p_pad)
	_choices.add_child(prompt)

	# Inset ivory sentence panel (Stitch layout)
	if not str(context.get("sentence", "")).is_empty():
		var sent_box := PanelContainer.new()
		var sent_sb := StyleBoxFlat.new()
		sent_sb.bg_color = Color("fffbf0")
		sent_sb.border_color = Color("d6ccb4")
		sent_sb.set_border_width_all(1)
		sent_sb.set_corner_radius_all(10)
		sent_sb.content_margin_left = 10
		sent_sb.content_margin_right = 10
		sent_sb.content_margin_top = 6
		sent_sb.content_margin_bottom = 6
		sent_box.add_theme_stylebox_override("panel", sent_sb)
		_choices.add_child(sent_box)
		var sentence := Label.new()
		sentence.text = "“" + str(context.sentence) + "”"
		sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sentence.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sentence.add_theme_font_override("font", STYLE.body_font())
		sentence.add_theme_color_override("font_color", Color("33190b"))
		sentence.add_theme_font_size_override("font_size", 13)
		sent_box.add_child(sentence)

	# A / B / C Ceramic Multiple-Choice Tiles
	var group := ButtonGroup.new()
	var choices_arr: Array = _question.get("choices", []).duplicate(true)
	# Shuffle the presentation, never the authored IDs or correct answer key.
	for i in range(choices_arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var item = choices_arr[i]
		choices_arr[i] = choices_arr[j]
		choices_arr[j] = item
	for idx in range(choices_arr.size()):
		var entry: Dictionary = choices_arr[idx]
		var tile = CHOICE.instantiate()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.choice_letter = LETTERS[idx] if idx < LETTERS.size() else str(idx + 1)
		tile.choice_text = entry.text
		var choice_label: Label = tile.get_node("Label")
		choice_label.add_theme_font_override("font", STYLE.body_font())
		choice_label.add_theme_font_size_override("font_size", 14)
		tile.button_group = group
		tile.toggled.connect(_on_selected.bind(entry.id))
		_choices.add_child(tile)
		var text_width := maxf(64.0, get_viewport().get_visible_rect().size.x - 165.0)
		var font: Font = choice_label.get_theme_font("font")
		var text_size: Vector2 = font.get_multiline_string_size(str(entry.text), HORIZONTAL_ALIGNMENT_LEFT, text_width, 14, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)
		tile.custom_minimum_size = Vector2(0, maxi(64, ceili(text_size.y) + 28))
		choice_label.resized.connect(_fit_choice.bind(tile))
		_fit_choice.call_deferred(tile)
		_choice_nodes[entry.id] = tile
	_submit.disabled = true


func _fit_choice(tile: Control) -> void:
	if not is_instance_valid(tile): return
	var label: Label = tile.get_node("Label")
	if tile.size.x < 140 or label.size.x < 90: return
	var needed := maxi(64, ceili(label.get_combined_minimum_size().y) + 22)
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
		_choice_nodes[_selected].modulate = Color(0.62, 1.0, 0.70) if correct else Color(1.0, 0.62, 0.62)
	_hint.text = "✓ Reason verified!" if correct else hint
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
	scrim.color = Color(0.06, 0.11, 0.16, 0.74)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	# Stitch overlapping Blue & Gold Title Banner + Polished Wooden Outer Frame
	var modal_wrap := VBoxContainer.new()
	modal_wrap.add_theme_constant_override("separation", -16)
	center.add_child(modal_wrap)

	var banner_center := CenterContainer.new()
	banner_center.z_index = 2
	modal_wrap.add_child(banner_center)
	var banner := PanelContainer.new()
	var banner_sb := StyleBoxFlat.new()
	banner_sb.bg_color = Color("2563eb")
	banner_sb.border_color = Color("f59e0b")
	banner_sb.set_border_width_all(2)
	banner_sb.border_width_bottom = 5
	banner_sb.set_corner_radius_all(14)
	banner_sb.content_margin_left = 18
	banner_sb.content_margin_right = 18
	banner_sb.content_margin_top = 7
	banner_sb.content_margin_bottom = 7
	banner_sb.shadow_color = Color(0, 0, 0, 0.35)
	banner_sb.shadow_size = 6
	banner.add_theme_stylebox_override("panel", banner_sb)
	banner_center.add_child(banner)

	var banner_row := HBoxContainer.new()
	banner_row.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_row.add_theme_constant_override("separation", 8)
	banner.add_child(banner_row)
	for side in range(2):
		if side == 1:
			var title := Label.new()
			title.text = "JUSTIFY YOUR ANSWER"
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			title.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title.add_theme_font_override("font", STYLE.TITLE_FONT)
			title.add_theme_color_override("font_color", Color("ffffff"))
			title.add_theme_color_override("font_outline_color", Color("1e3a8a"))
			title.add_theme_constant_override("outline_size", 4)
			title.add_theme_font_size_override("font_size", 15)
			banner_row.add_child(title)
		var gdot := Panel.new()
		gdot.custom_minimum_size = Vector2(8, 8)
		gdot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var gdot_sb := StyleBoxFlat.new()
		gdot_sb.bg_color = Color("f59e0b")
		gdot_sb.set_corner_radius_all(4)
		gdot.add_theme_stylebox_override("panel", gdot_sb)
		banner_row.add_child(gdot)

	# Polished Wooden Outer Frame (crisp infinite-res vector StyleBoxFlat matching Stitch)
	var panel := PanelContainer.new()
	_panel = panel
	panel.add_theme_stylebox_override("panel", STYLE.wood(8))
	var viewport := get_viewport().get_visible_rect().size
	panel.custom_minimum_size = Vector2(minf(410.0, maxf(268.0, viewport.x - 32.0)), minf(620.0, viewport.y - 68.0))
	modal_wrap.add_child(panel)

	# Warm Parchment Inner Card
	var inner := PanelContainer.new()
	var inner_sb := STYLE.parchment(12)
	inner_sb.content_margin_top = 22
	inner.add_theme_stylebox_override("panel", inner_sb)
	panel.add_child(inner)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	inner.add_child(stack)

	# Stage Indicator Pill + 3-Stage Progress Dots
	var stage_row := HBoxContainer.new()
	stage_row.add_theme_constant_override("separation", 6)
	stack.add_child(stage_row)
	var stage_pill := PanelContainer.new()
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color("6e4423")
	sp_sb.border_color = Color("4a2b13")
	sp_sb.border_width_bottom = 2
	sp_sb.set_corner_radius_all(12)
	sp_sb.content_margin_left = 10
	sp_sb.content_margin_right = 10
	sp_sb.content_margin_top = 3
	sp_sb.content_margin_bottom = 3
	stage_pill.add_theme_stylebox_override("panel", sp_sb)
	stage_row.add_child(stage_pill)
	_stage_pill_label = Label.new()
	_stage_pill_label.text = "Stage 1 — Clauses"
	_stage_pill_label.add_theme_font_override("font", STYLE.body_font())
	_stage_pill_label.add_theme_font_size_override("font_size", 11)
	_stage_pill_label.add_theme_color_override("font_color", Color("faf3e0"))
	stage_pill.add_child(_stage_pill_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_row.add_child(spacer)
	_stage_dots.clear()
	for i in range(3):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stage_row.add_child(dot)
		_stage_dots.append(dot)

	# Answer Summary Ivory Card
	_summary_card = PanelContainer.new()
	stack.add_child(_summary_card)
	var sum_box := VBoxContainer.new()
	sum_box.add_theme_constant_override("separation", 2)
	_summary_card.add_child(sum_box)
	_heading = Label.new()
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.add_theme_font_override("font", STYLE.TITLE_FONT)
	_heading.add_theme_font_size_override("font_size", 14)
	sum_box.add_child(_heading)
	_summary = Label.new()
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.add_theme_font_override("font", STYLE.body_font())
	_summary.add_theme_color_override("font_color", Color("5c3214"))
	_summary.add_theme_font_size_override("font_size", 12)
	sum_box.add_child(_summary)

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
	_hint.add_theme_font_size_override("font_size", 13)
	stack.add_child(_hint)

	_submit = BUTTON.instantiate()
	_submit.label = "SUBMIT JUSTIFICATION"
	_submit.custom_minimum_size = Vector2(0, 50)
	STYLE.style_texture_button(_submit, "emerald")
	_submit.pressed.connect(_submit_choice)
	stack.add_child(_submit)
