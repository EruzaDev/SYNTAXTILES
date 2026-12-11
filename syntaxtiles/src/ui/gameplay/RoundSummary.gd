extends VBoxContainer

signal action_requested(action: String)
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const PANEL = preload("res://assets/boards/board.png")
const STAR = preload("res://assets/rewards/star_yellow1.png")
const STYLE = preload("res://src/ui/components/GameStyle.gd")

func show_review(exercise: Dictionary, attempt: Dictionary, remaining: float, incomplete: bool = false) -> void:
	_clear()
	var content := _panel("LEARNING REVIEW" if incomplete else "FINAL REVIEW")
	_add_text(content, exercise.get("sentence", ""))
	_add_text(content, "Time remaining: %02d:%02d" % [int(remaining) / 60, int(remaining) % 60])
	var stages: Array = attempt.get("stages", [])
	for index in range(3):
		if index >= stages.size():
			_add_text(content, ["Clauses", "Components", "Structure"][index] + ": Not answered")
			continue
		var stage: Dictionary = stages[index]
		var name: String = ["Clauses", "Components", "Structure"][index]
		_add_text(content, "%s: %s" % [name, "Correct" if stage.correct else "Needs review"])
		_add_text(content, "Your answer: " + _answer_text(stage.original, exercise))
		if not stage.correct: _add_text(content, "Correction: " + _answer_text(stage.correction, exercise))
		var reasons: Array = stage.justification_attempts
		if reasons.is_empty(): _add_text(content, "Justification: not answered")
		else:
			for reason in reasons:
				_add_text(content, "Reason: %s (%s)" % [_choice_text(exercise, index + 1, reason.choice_id), "correct" if reason.correct else "incorrect"])
	_add_action("Retry" if incomplete else "Check Answers", "retry" if incomplete else "check")


func show_results(outcome: Dictionary, can_next: bool, message: String = "") -> void:
	_clear()
	var content := _panel("ROUND COMPLETE")
	_add_text(content, "LEVEL COMPLETE!")
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(stars)
	for i in range(3):
		var star := TextureRect.new()
		star.texture = STAR
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(40, 40)
		star.modulate = Color.WHITE if i < int(outcome.stars) else Color(0.4, 0.4, 0.4, 0.6)
		stars.add_child(star)
		if i < int(outcome.stars) and not Engine.get_meta("syntaxtiles_reduced_motion", false):
			star.pivot_offset = Vector2(20, 20)
			star.scale = Vector2(0.6, 0.6)
			var tween := create_tween()
			tween.tween_interval(i * 0.12)
			tween.tween_property(star, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if int(outcome.stars) > 0 and not Engine.get_meta("syntaxtiles_reduced_motion", false):
		var particles := CPUParticles2D.new()
		particles.texture = STAR
		particles.position = Vector2(90, 15)
		particles.amount = 8
		particles.one_shot = true
		particles.lifetime = 0.8
		particles.direction = Vector2.UP
		particles.spread = 75
		particles.gravity = Vector2(0, 60)
		particles.initial_velocity_min = 20
		particles.initial_velocity_max = 45
		particles.scale_amount_min = 0.01
		particles.scale_amount_max = 0.025
		stars.add_child(particles)
		particles.emitting = true
	_add_text(content, "%d points   •   %d stars" % [outcome.points, outcome.stars])
	_add_text(content, "Accuracy: %d%%  •  %.1f sec" % [roundi(outcome.accuracy * 100), outcome.elapsed_seconds])
	_add_text(content, "Rewards: %d earned star%s" % [outcome.stars, "" if outcome.stars == 1 else "s"])
	if not message.is_empty(): _add_text(content, message)
	var bottom_space := Control.new()
	bottom_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(bottom_space)
	_add_action("Retry", "retry")
	if can_next: _add_action("Next Level", "next")


func _panel(title: String) -> VBoxContainer:
	if title == "ROUND COMPLETE":
		var top_space := Control.new()
		top_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_child(top_space)
	var compact := get_viewport_rect().size.y < 700.0
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", -10 if compact else -14)
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL if title != "ROUND COMPLETE" else Control.SIZE_SHRINK_CENTER
	add_child(wrap)
	var head_center := CenterContainer.new()
	head_center.z_index = 2
	wrap.add_child(head_center)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(18 if compact else 22, 4 if compact else 7))
	head_center.add_child(head)
	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", STYLE.TITLE_FONT)
	title_lbl.add_theme_font_size_override("font_size", 12 if compact else 14)
	title_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	title_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	title_lbl.add_theme_constant_override("outline_size", 4)
	head.add_child(title_lbl)
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", STYLE.svg_plaque(20 if compact else 28, 14 if compact else 20))
	board.custom_minimum_size.y = (160 if compact else 220) if title != "ROUND COMPLETE" else (165 if compact else 240)
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL if title != "ROUND COMPLETE" else Control.SIZE_SHRINK_CENTER
	wrap.add_child(board)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	var content := VBoxContainer.new()
	content.set_meta("is_results", title == "ROUND COMPLETE")
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 5 if title == "ROUND COMPLETE" else 8)
	scroll.add_child(content)
	return content


func _add_text(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", STYLE.body_font())
	label.add_theme_font_size_override("font_size", 13 if _stage_is_results(parent) else 15)
	label.add_theme_constant_override("line_spacing", 3)
	label.add_theme_color_override("font_color", Color("261005"))
	parent.add_child(label)


func _stage_is_results(parent: Control) -> bool:
	return parent.get_meta("is_results", false)


func _add_action(text: String, action: String) -> void:
	var button = BUTTON.instantiate()
	button.label = text
	button.custom_minimum_size.y = 50
	var variant := "emerald" if (action == "check" or action == "next") else "gold"
	STYLE.style_texture_button(button, variant)
	button.pressed.connect(func() -> void: action_requested.emit(action))
	add_child(button)


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _answer_text(value: Variant, exercise: Dictionary) -> String:
	if not value is Array: return str(value).replace("_", " ").capitalize()
	var parts: Array[String] = []
	for item in value:
		var words: Array[String] = []
		for segment in item.get("ranges", []):
			for i in range(int(segment[0]), int(segment[1])):
				if i >= 0 and i < exercise.tokens.size(): words.append(exercise.tokens[i].text)
		parts.append("%s: %s [%s]" % [item.get("role", "?"), " ".join(words), item.get("scope_id", "")])
	return "; ".join(parts) if not parts.is_empty() else "None"


func _choice_text(exercise: Dictionary, stage: int, id: String) -> String:
	for question in exercise.get("justifications", []):
		if int(question.stage) == stage:
			for choice in question.choices:
				if choice.id == id: return choice.text
	return id
