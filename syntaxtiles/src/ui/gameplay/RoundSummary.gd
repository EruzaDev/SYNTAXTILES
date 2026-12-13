extends VBoxContainer

signal action_requested(action: String)
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const STAR = preload("res://assets/rewards/star_yellow1.png")
const STAR_EMPTY = preload("res://assets/rewards/star_wooden_blank3.png")
const GOLD_MEDAL = preload("res://assets/rewards/gold_medal.png")
const SILVER_MEDAL = preload("res://assets/rewards/silver_medal.png")
const BRONZE_MEDAL = preload("res://assets/rewards/bronze_medal.png")
const TROPHY = preload("res://assets/rewards/trophy.png")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const CLAUSE_ART := {
	"independent": "res://assets/clauses/glossy_independent_clause_tile.png",
	"dependent": "res://assets/clauses/glossy_purple_dependent_clause_tile.png",
	"both": "res://assets/clauses/ic_dc_both_tile.png",
}
const STRUCTURE_ART := {
	"simple": "res://assets/structures/glossy_sapphire_simple_syntax_tile.png",
	"compound": "res://assets/structures/compound_trimmed.png",
	"complex": "res://assets/structures/complex_sentence_structure_badge.png",
	"compound_complex": "res://assets/structures/glossy_compound_complex_puzzle_tile.png",
}
const ROLE_COLORS := {
	"S": Color("2563eb"),
	"V": Color("d97706"),
	"O": Color("7c3aed"),
	"C": Color("db2777"),
	"A": Color("0d9488"),
}


func show_review(exercise: Dictionary, attempt: Dictionary, remaining: float, incomplete: bool = false) -> void:
	_clear()
	var content := _panel("LEARNING REVIEW" if incomplete else "FINAL REVIEW")

	# Compact top row: sentence quote + timer pill (strictly constrained to avoid right-edge clipping)
	var top_bar := HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_theme_constant_override("separation", 6)
	content.add_child(top_bar)
	var sentence_lbl := Label.new()
	sentence_lbl.text = "“%s”" % str(exercise.get("sentence", ""))
	sentence_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sentence_lbl.custom_minimum_size.x = 120
	sentence_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sentence_lbl.add_theme_font_override("font", STYLE.body_font())
	sentence_lbl.add_theme_font_size_override("font_size", 13)
	sentence_lbl.add_theme_color_override("font_color", Color("261005"))
	top_bar.add_child(sentence_lbl)
	var displayed_remaining := maxi(0, ceili(remaining))
	top_bar.add_child(_pill("⏱ %02d:%02d" % [displayed_remaining / 60, displayed_remaining % 60], Color("3b1e0a"), Color("ffe7a0")))

	var stages: Array = attempt.get("stages", [])
	var titles := ["1. CLAUSES", "2. PARTS", "3. STRUCTURE"]
	for index in range(3):
		var card := _stage_card(content, titles[index], index < stages.size() and bool(stages[index].correct), index >= stages.size())
		if index >= stages.size():
			_add_muted(card, "Not answered")
			continue
		var stage: Dictionary = stages[index]
		if index == 0 or index == 2:
			_add_tile_figure_row(card, index, stage)
		else:
			if bool(stage.correct):
				_add_component_chips(card, stage.original, exercise, "")
			else:
				_add_component_chips(card, stage.original, exercise, "✗ Yours")
				_add_component_chips(card, stage.correction, exercise, "✓ Right")
		# Compact justification icons + short verified explanation when stage or justification had a mistake
		var reasons: Array = stage.get("justification_attempts", [])
		if not reasons.is_empty():
			var j_row := HBoxContainer.new()
			j_row.add_theme_constant_override("separation", 6)
			card.add_child(j_row)
			var j_lbl := Label.new()
			j_lbl.text = "Why:"
			j_lbl.add_theme_font_override("font", STYLE.TITLE_FONT)
			j_lbl.add_theme_font_size_override("font_size", 11)
			j_lbl.add_theme_color_override("font_color", Color("6e3b12"))
			j_row.add_child(j_lbl)
			var had_wrong_reason := false
			var correct_choice_id := ""
			for r in reasons:
				var ok := bool(r.get("correct", false))
				if not ok:
					had_wrong_reason = true
				else:
					correct_choice_id = str(r.get("choice_id", ""))
				j_row.add_child(_pill("✓" if ok else "✗", Color("15803d") if ok else Color("b91c1c"), Color("ffffff")))
			if (not bool(stage.correct) or had_wrong_reason) and not correct_choice_id.is_empty():
				var why_lbl := Label.new()
				why_lbl.text = _choice_text(exercise, index + 1, correct_choice_id)
				why_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				why_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				why_lbl.add_theme_font_override("font", STYLE.body_font())
				why_lbl.add_theme_font_size_override("font_size", 12)
				why_lbl.add_theme_color_override("font_color", Color("5c3214"))
				card.add_child(why_lbl)

	_add_action("Retry" if incomplete else "Check Answers", "retry" if incomplete else "check")


func _stage_card(parent: Control, heading: String, ok: bool, skipped: bool) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fffaf0", 0.92)
	sb.border_color = Color("94a3b8") if skipped else (Color("22c55e") if ok else Color("f59e0b"))
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var hdr := HBoxContainer.new()
	box.add_child(hdr)
	var lbl := Label.new()
	lbl.text = heading
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", STYLE.TITLE_FONT)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("3b1d0b"))
	hdr.add_child(lbl)
	var badge_text := "—" if skipped else ("✓" if ok else "!")
	var badge_bg := Color("64748b") if skipped else (Color("15803d") if ok else Color("d97706"))
	hdr.add_child(_pill(badge_text, badge_bg, Color("ffffff")))
	return box


func _add_tile_figure_row(parent: Control, stage_idx: int, stage: Dictionary) -> void:
	var art_map := CLAUSE_ART if stage_idx == 0 else STRUCTURE_ART
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	parent.add_child(row)
	var orig_id := str(stage.original)
	var corr_id := str(stage.correction)
	if bool(stage.correct):
		if art_map.has(orig_id):
			row.add_child(_mini_tile(art_map[orig_id]))
		row.add_child(_pill("✓ " + orig_id.replace("_", " ").capitalize(), Color("15803d"), Color("ffffff")))
	else:
		if art_map.has(orig_id):
			row.add_child(_mini_tile(art_map[orig_id]))
		row.add_child(_pill("✗ " + orig_id.replace("_", " ").capitalize(), Color("b91c1c"), Color("ffffff")))
		var arrow := Label.new()
		arrow.text = "→"
		arrow.add_theme_font_override("font", STYLE.TITLE_FONT)
		arrow.add_theme_font_size_override("font_size", 14)
		arrow.add_theme_color_override("font_color", Color("3b1d0b"))
		row.add_child(arrow)
		if art_map.has(corr_id):
			row.add_child(_mini_tile(art_map[corr_id]))
		row.add_child(_pill("✓ " + corr_id.replace("_", " ").capitalize(), Color("15803d"), Color("ffffff")))


func _mini_tile(path: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(34, 34)
	return tr


func _add_component_chips(parent: Control, assignments: Variant, exercise: Dictionary, prefix: String = "") -> void:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.custom_minimum_size.x = 0
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	parent.add_child(flow)
	if not prefix.is_empty():
		var is_ok := prefix.begins_with("✓")
		flow.add_child(_pill(prefix, Color("15803d") if is_ok else Color("b91c1c"), Color("ffffff")))
	if not assignments is Array or assignments.is_empty():
		_add_muted(flow, "None")
		return
	var seen := {}
	for item in assignments:
		var role := str(item.get("role", "?"))
		var words: Array[String] = []
		for segment in item.get("ranges", []):
			for i in range(int(segment[0]), int(segment[1])):
				if i >= 0 and i < exercise.tokens.size():
					words.append(str(exercise.tokens[i].text))
		var phrase := " ".join(words)
		if phrase.is_empty():
			continue
		var key := role + ":" + phrase
		if seen.has(key):
			continue
		seen[key] = true
		var col: Color = ROLE_COLORS.get(role, Color("6e3b12"))
		# Truncate very long phrases inside compact chips so they never widen the board past the screen
		var display_phrase := phrase if phrase.length() <= 24 else (phrase.substr(0, 21).strip_edges() + "…")
		flow.add_child(_pill("%s • %s" % [role, display_phrase], col, Color("ffffff")))


func _choice_text(exercise: Dictionary, stage: int, id: String) -> String:
	for question in exercise.get("justifications", []):
		if int(question.stage) == stage:
			for choice in question.choices:
				if choice.id == id:
					return str(choice.text)
	return id


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", STYLE.body_font())
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", fg)
	p.add_child(l)
	return p


func _add_muted(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", STYLE.body_font())
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("7a6856"))
	parent.add_child(l)


func show_results(outcome: Dictionary, can_next: bool, message: String = "", new_badges: Array = []) -> void:
	_clear()
	var content := _panel("ROUND COMPLETE")
	var earned_stars := int(outcome.stars)

	# Visual centerpiece medal/trophy figure based on earned stars
	var hero_center := CenterContainer.new()
	content.add_child(hero_center)
	var medal := TextureRect.new()
	medal.texture = GOLD_MEDAL if earned_stars >= 3 else (SILVER_MEDAL if earned_stars == 2 else (BRONZE_MEDAL if earned_stars == 1 else TROPHY))
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal.custom_minimum_size = Vector2(58, 58)
	if earned_stars == 0:
		medal.modulate = Color(0.72, 0.70, 0.68, 0.85)
	hero_center.add_child(medal)

	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 8)
	content.add_child(stars)
	for i in range(3):
		var star := TextureRect.new()
		star.texture = STAR if i < earned_stars else STAR_EMPTY
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(44, 44)
		stars.add_child(star)
		if i < earned_stars and not Engine.get_meta("syntaxtiles_reduced_motion", false):
			star.pivot_offset = Vector2(22, 22)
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

	# Visual stat pills (Points, Accuracy, Time)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 8)
	content.add_child(stats)
	stats.add_child(_pill("★ %d pts" % int(outcome.points), Color("d97706"), Color("ffffff")))
	stats.add_child(_pill("%d%%" % roundi(outcome.accuracy * 100), Color("15803d"), Color("ffffff")))
	stats.add_child(_pill("⏱ %.1fs" % outcome.elapsed_seconds, Color("3b1e0a"), Color("ffe7a0")))
	if not message.is_empty():
		var msg_center := CenterContainer.new()
		content.add_child(msg_center)
		msg_center.add_child(_pill(message, Color("7c3aed"), Color("ffffff")))
	if not new_badges.is_empty():
		var badge_row := HBoxContainer.new()
		badge_row.name = "NewBadges"
		badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
		badge_row.add_theme_constant_override("separation", 5)
		content.add_child(badge_row)
		var badge_label := Label.new()
		badge_label.text = "NEW BADGES!"
		badge_label.add_theme_font_override("font", STYLE.TITLE_FONT)
		badge_label.add_theme_font_size_override("font_size", 11)
		badge_label.add_theme_color_override("font_color", Color("6e3b12"))
		badge_row.add_child(badge_label)
		for badge in new_badges:
			var icon := TextureRect.new()
			icon.texture = load(str(badge.icon)) as Texture2D
			icon.custom_minimum_size = Vector2(30, 30)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.tooltip_text = str(badge.title) + ": " + str(badge.description)
			badge_row.add_child(icon)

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
	# Generous top/side padding so content never clips behind wooden corner nails
	board.add_theme_stylebox_override("panel", STYLE.svg_plaque(22 if compact else 28, 22 if compact else 26))
	board.custom_minimum_size = Vector2(0, (160 if compact else 220) if title != "ROUND COMPLETE" else (165 if compact else 220))
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL if title != "ROUND COMPLETE" else Control.SIZE_SHRINK_CENTER
	board.clip_contents = true
	wrap.add_child(board)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.clip_contents = true
	board.add_child(scroll)
	var content := VBoxContainer.new()
	content.set_meta("is_results", title == "ROUND COMPLETE")
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size.x = 0
	content.add_theme_constant_override("separation", 8 if title == "ROUND COMPLETE" else 7)
	scroll.add_child(content)
	return content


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
