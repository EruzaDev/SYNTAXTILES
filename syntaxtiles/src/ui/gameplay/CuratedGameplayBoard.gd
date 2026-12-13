extends Control

## Native Emerald Meadows 2.5D Gameplay Board for Curated Lessons from Lesson Maker.
## Supports Multiple Choice, Identification, Drag & Drop (tap-to-slot), True/False,
## and Tile Arrangement — with custom tile colors, text, justifications, and 1-3 stars.

signal exit_requested
signal restart_requested(level_id: String)

const STYLE := preload("res://src/ui/components/GameStyle.gd")
const DEV_FONTS := preload("res://src/ui/components/DevFontCatalog.gd")
const BUTTON := preload("res://src/ui/components/GameButton.tscn")
const BG_TEX := preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const CURATED := preload("res://src/infrastructure/CuratedLessonStore.gd")

const TILE_PNGS := {
	"blue": "res://assets/tiles_blank/tile_blue.png",
	"#2563eb": "res://assets/tiles_blank/tile_blue.png",
	"gold": "res://assets/tiles_blank/tile_gold.png",
	"#eab308": "res://assets/tiles_blank/tile_gold.png",
	"purple": "res://assets/tiles_blank/tile_purple.png",
	"#9333ea": "res://assets/tiles_blank/tile_purple.png",
	"pink": "res://assets/tiles_blank/tile_pink.png",
	"#db2777": "res://assets/tiles_blank/tile_pink.png",
	"emerald": "res://assets/tiles_blank/tile_emerald.png",
	"#15803d": "res://assets/tiles_blank/tile_emerald.png",
	"teal": "res://assets/tiles_blank/tile_teal.png",
	"#0d9488": "res://assets/tiles_blank/tile_teal.png",
	"#0f766e": "res://assets/tiles_blank/tile_teal.png",
}

const COLOR_MAP := {
	"blue": "#2563EB",
	"gold": "#EAB308",
	"purple": "#9333EA",
	"pink": "#DB2777",
	"emerald": "#15803D",
	"teal": "#0D9488",
	"coral": "#EA580C",
	"slate": "#334155",
}

var _lesson: Dictionary = {}
var _level: Dictionary = {}
var _level_index: int = 0
var _level_id: String = ""
var _questions: Array = []
var _q_idx: int = 0
var _correct_count: int = 0
var _points: int = 0
var _locked: bool = false

var _root_box: VBoxContainer
var _stage_host: VBoxContainer
var _feedback_box: VBoxContainer
var _check_btn: Control
var _next_btn: Control
var _evaluate_fn: Callable = Callable()


func start_curated(lesson: Dictionary, level_index: int) -> Dictionary:
	_lesson = lesson
	var levels: Array = lesson.get("levels", [])
	if level_index < 0 or level_index >= levels.size():
		return {"ok": false, "error": "Curated level not found"}
	_level_index = level_index
	_level = levels[level_index] if levels[level_index] is Dictionary else {}
	_level_id = str(_level.get("id", "curated-lvl-%d" % (level_index + 1)))
	_questions = _level.get("questions", []) if _level.get("questions") is Array else []
	_q_idx = 0
	_correct_count = 0
	_points = 0
	_build_shell()
	_render_question()
	return {"ok": true}


func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in get_children():
		c.queue_free()

	var bg := TextureRect.new()
	bg.texture = BG_TEX
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scrim := ColorRect.new()
	scrim.color = Color(0.08, 0.14, 0.10, 0.42)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	_root_box = VBoxContainer.new()
	_root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_root_box)

	# Top HUD
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", _wood_box_style())
	_root_box.add_child(hud_panel)

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 10)
	hud_panel.add_child(hud)

	var back := BUTTON.instantiate()
	back.label = "Back"
	back.custom_minimum_size = Vector2(74, 38)
	back.pressed.connect(func() -> void: exit_requested.emit())
	hud.add_child(back)

	var title := Label.new()
	title.text = "Level %d • %s" % [_level_index + 1, str(_level.get("title", "Challenge"))]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", STYLE.TITLE_FONT)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("ffe7a0"))
	hud.add_child(title)

	_stage_host = VBoxContainer.new()
	_stage_host.add_theme_constant_override("separation", 12)
	_root_box.add_child(_stage_host)


func _render_question() -> void:
	for c in _stage_host.get_children():
		c.queue_free()
	_locked = false

	if _questions.is_empty() or _q_idx >= _questions.size():
		_render_summary()
		return

	var q: Dictionary = _questions[_q_idx] if _questions[_q_idx] is Dictionary else {}
	var q_type := str(q.get("type", "multiple_choice"))

	# Parchment Prompt Card
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _parchment_box_style())
	_stage_host.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var meta := Label.new()
	meta.text = "Question %d of %d  •  %d pts" % [_q_idx + 1, _questions.size(), int(q.get("points", 10))]
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.add_theme_font_override("font", STYLE.TITLE_FONT)
	meta.add_theme_font_size_override("font_size", 14)
	meta.add_theme_color_override("font_color", Color("006030"))
	vbox.add_child(meta)

	var prompt := Label.new()
	prompt.text = str(q.get("prompt", "Solve this tile challenge!"))
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_override("font", DEV_FONTS.current_body_font())
	prompt.add_theme_font_size_override("font_size", 17)
	prompt.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(prompt)

	var sentence := str(q.get("sentence", "")).strip_edges()
	if not sentence.is_empty():
		var sb := PanelContainer.new()
		var sb_style := StyleBoxFlat.new()
		sb_style.bg_color = Color("fffbf0")
		sb_style.border_color = Color("6e4423")
		sb_style.set_border_width_all(3)
		sb_style.set_corner_radius_all(12)
		sb_style.set_content_margin_all(12)
		sb.add_theme_stylebox_override("panel", sb_style)
		vbox.add_child(sb)
		var sl := Label.new()
		sl.text = sentence
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.add_theme_font_override("font", DEV_FONTS.current_body_font())
		sl.add_theme_font_size_override("font_size", 16)
		sl.add_theme_color_override("font_color", Color("1e293b"))
		sb.add_child(sl)

	var interact_host := VBoxContainer.new()
	interact_host.add_theme_constant_override("separation", 10)
	vbox.add_child(interact_host)

	match q_type:
		"multiple_choice":
			_build_mc(interact_host, q)
		"identification":
			_build_identification(interact_host, q)
		"true_false":
			_build_true_false(interact_host, q)
		"drag_drop":
			_build_drag_drop(interact_host, q)
		"tile_order":
			_build_tile_order(interact_host, q)
		_:
			_build_mc(interact_host, q)

	_feedback_box = VBoxContainer.new()
	vbox.add_child(_feedback_box)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	vbox.add_child(actions)

	_check_btn = _tile_button("Check Answer", "emerald")
	_check_btn.custom_minimum_size = Vector2(170, 46)
	_check_btn.pressed.connect(func() -> void: _on_check(q))
	actions.add_child(_check_btn)

	_next_btn = _tile_button("Next Question →" if _q_idx + 1 < _questions.size() else "Finish Level ★", "gold")
	_next_btn.custom_minimum_size = Vector2(170, 46)
	_next_btn.visible = false
	_next_btn.pressed.connect(func() -> void:
		_q_idx += 1
		_render_question()
	)
	actions.add_child(_next_btn)


func _tile_button(text: String, tex_val: Variant, selected: bool = false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(116, 62)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key := str(tex_val).strip_edges().to_lower()
	var png_path: String = str(TILE_PNGS.get(key, "res://assets/tiles_blank/tile_blue.png"))
	var tex: Variant = load(png_path) if ResourceLoader.exists(png_path) else null
	if tex is Texture2D:
		var normal := StyleBoxTexture.new()
		normal.texture = tex
		normal.texture_margin_left = 26
		normal.texture_margin_right = 26
		normal.texture_margin_top = 20
		normal.texture_margin_bottom = 26
		normal.content_margin_left = 14
		normal.content_margin_right = 14
		normal.content_margin_top = 10
		normal.content_margin_bottom = 14
		normal.modulate_color = Color(1.08, 1.04, 0.85, 1.0) if selected else Color.WHITE
		var hover := normal.duplicate()
		hover.modulate_color = Color(1.06, 1.06, 1.02, 1.0)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", normal)
	else:
		var col := _resolve_color(str(tex_val))
		var fallback := StyleBoxFlat.new()
		fallback.bg_color = Color("fffbf0")
		fallback.border_color = Color("f59e0b") if selected else col
		fallback.border_width_left = 4
		fallback.border_width_right = 4
		fallback.border_width_top = 4
		fallback.border_width_bottom = 8
		fallback.set_corner_radius_all(14)
		fallback.set_content_margin_all(10)
		btn.add_theme_stylebox_override("normal", fallback)
		btn.add_theme_stylebox_override("hover", fallback)
		btn.add_theme_stylebox_override("pressed", fallback)
	btn.add_theme_font_override("font", STYLE.TITLE_FONT)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color("1e293b"))
	btn.add_theme_color_override("font_hover_color", Color("0f172a"))
	btn.add_theme_color_override("font_pressed_color", Color("0f172a"))
	return btn


func _resolve_color(raw: String) -> Color:
	var key := raw.strip_edges().to_lower()
	if COLOR_MAP.has(key):
		return Color(COLOR_MAP[key])
	if key.begins_with("#") and key.length() == 7:
		return Color(key)
	return Color("2563EB")


func _build_mc(host: VBoxContainer, q: Dictionary) -> void:
	var options: Array = q.get("options", [])
	var state := {"selected": -1}
	var buttons: Array[Button] = []

	var redraw := func() -> void:
		for i in range(buttons.size()):
			var is_sel: bool = state["selected"] == i
			var sb: StyleBox = buttons[i].get_theme_stylebox("normal").duplicate()
			if sb is StyleBoxTexture:
				sb.modulate_color = Color(1.12, 1.05, 0.78, 1.0) if is_sel else Color.WHITE
			elif sb is StyleBoxFlat:
				var opt: Dictionary = options[i]
				sb.border_color = Color("f59e0b") if is_sel else _resolve_color(str(opt.get("texture", "blue")))
				sb.bg_color = Color("fef3c7") if is_sel else Color("fffbf0")
			buttons[i].add_theme_stylebox_override("normal", sb)
			buttons[i].add_theme_stylebox_override("hover", sb)

	for i in range(options.size()):
		var opt: Dictionary = options[i]
		var btn := _tile_button(str(opt.get("text", "Option")), opt.get("texture", "blue"))
		var idx := i
		btn.pressed.connect(func() -> void:
			if _locked: return
			state["selected"] = idx
			redraw.call()
		)
		host.add_child(btn)
		buttons.append(btn)

	_evaluate_fn = func() -> Dictionary:
		var sel: int = state["selected"]
		if sel < 0:
			return {"incomplete": true, "msg": "Tap a tile to choose your answer!"}
		var chosen: Dictionary = options[sel]
		var correct_text := ""
		for o in options:
			if bool(o.get("isCorrect", false)):
				correct_text = str(o.get("text", ""))
		if bool(chosen.get("isCorrect", false)):
			return {"ok": true, "msg": "Correct! \"%s\" is the right tile." % str(chosen.get("text", ""))}
		return {"ok": false, "msg": "Not quite — the correct tile is \"%s\"." % correct_text}


func _build_identification(host: VBoxContainer, q: Dictionary) -> void:
	var input := LineEdit.new()
	input.placeholder_text = "Type your answer here..."
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.custom_minimum_size = Vector2(0, 48)
	input.add_theme_font_size_override("font_size", 17)
	host.add_child(input)

	var hint := str(q.get("hint", "")).strip_edges()
	if not hint.is_empty():
		var hl := Label.new()
		hl.text = "Hint: " + hint
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.add_theme_color_override("font_color", Color("5b4b3a"))
		host.add_child(hl)

	_evaluate_fn = func() -> Dictionary:
		var guess := input.text.strip_edges()
		if guess.is_empty():
			return {"incomplete": true, "msg": "Type your answer before checking!"}
		var case_sens := bool(q.get("caseSensitive", false))
		var accepted: Array = q.get("correctAnswers", [])
		for ans in accepted:
			var a := str(ans).strip_edges()
			if (case_sens and guess == a) or (not case_sens and guess.to_lower() == a.to_lower()):
				return {"ok": true, "msg": "Spot on! \"%s\" is correct." % guess}
		return {"ok": false, "msg": "Expected: " + ", ".join(PackedStringArray(accepted.map(func(x): return str(x))))}


func _build_true_false(host: VBoxContainer, q: Dictionary) -> void:
	var state := {"choice": -1} # 1 = true, 0 = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	host.add_child(row)

	var t_tile: Dictionary = q.get("trueTile", {"text": "TRUE", "texture": "emerald"})
	var f_tile: Dictionary = q.get("falseTile", {"text": "FALSE", "texture": "pink"})
	var btn_t := _tile_button(str(t_tile.get("text", "TRUE")), t_tile.get("texture", "emerald"))
	var btn_f := _tile_button(str(f_tile.get("text", "FALSE")), f_tile.get("texture", "pink"))
	row.add_child(btn_t)
	row.add_child(btn_f)

	var redraw := func() -> void:
		var sbt: StyleBox = btn_t.get_theme_stylebox("normal").duplicate()
		if sbt is StyleBoxTexture: sbt.modulate_color = Color(1.12, 1.08, 0.80, 1.0) if state["choice"] == 1 else Color.WHITE
		elif sbt is StyleBoxFlat: sbt.bg_color = Color("dcfce7") if state["choice"] == 1 else Color("fffbf0")
		btn_t.add_theme_stylebox_override("normal", sbt)
		var sbf: StyleBox = btn_f.get_theme_stylebox("normal").duplicate()
		if sbf is StyleBoxTexture: sbf.modulate_color = Color(1.12, 1.08, 0.80, 1.0) if state["choice"] == 0 else Color.WHITE
		elif sbf is StyleBoxFlat: sbf.bg_color = Color("fce7f3") if state["choice"] == 0 else Color("fffbf0")
		btn_f.add_theme_stylebox_override("normal", sbf)

	btn_t.pressed.connect(func() -> void:
		if _locked: return
		state["choice"] = 1
		redraw.call()
	)
	btn_f.pressed.connect(func() -> void:
		if _locked: return
		state["choice"] = 0
		redraw.call()
	)

	_evaluate_fn = func() -> Dictionary:
		if state["choice"] < 0:
			return {"incomplete": true, "msg": "Choose TRUE or FALSE first!"}
		var expected: bool = bool(q.get("correctBool", true))
		var ok: bool = (int(state["choice"]) == 1) == expected
		if ok:
			return {"ok": true, "msg": "Correct! The statement is %s." % ("TRUE" if expected else "FALSE")}
		return {"ok": false, "msg": "Actually, the statement is %s." % ("TRUE" if expected else "FALSE")}


func _build_drag_drop(host: VBoxContainer, q: Dictionary) -> void:
	var slots: Array = q.get("slots", [])
	var tiles: Array = q.get("tiles", [])
	var placements := {} # slot_idx -> tile_idx
	var picked := {"tile": -1}

	var slots_box := VBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 8)
	host.add_child(slots_box)

	var bank_lbl := Label.new()
	bank_lbl.text = "Tap a tile below, then tap a slot above:"
	bank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bank_lbl.add_theme_color_override("font_color", Color("5b4b3a"))
	host.add_child(bank_lbl)

	var bank_box := HFlowContainer.new()
	bank_box.add_theme_constant_override("h_separation", 8)
	bank_box.add_theme_constant_override("v_separation", 8)
	host.add_child(bank_box)

	var rebuild_ref: Array[Callable] = []
	var rebuild := func() -> void:
		for c in slots_box.get_children(): c.queue_free()
		for c in bank_box.get_children(): c.queue_free()
		var used := {}
		for k in placements: used[placements[k]] = true

		for s_idx in range(slots.size()):
			var sl: Dictionary = slots[s_idx]
			var assigned_txt := "Tap to place tile"
			if placements.has(s_idx):
				assigned_txt = "[ %s ] (tap to clear)" % str(tiles[placements[s_idx]].get("text", "Tile"))
			var sbtn := Button.new()
			sbtn.text = "%s  ->  %s" % [str(sl.get("label", "Slot")), assigned_txt]
			sbtn.custom_minimum_size = Vector2(0, 46)
			var idx := s_idx
			sbtn.pressed.connect(func() -> void:
				if _locked: return
				if picked["tile"] >= 0:
					placements[idx] = picked["tile"]
					picked["tile"] = -1
				elif placements.has(idx):
					placements.erase(idx)
				rebuild_ref[0].call()
			)
			slots_box.add_child(sbtn)

		for t_idx in range(tiles.size()):
			if used.has(t_idx): continue
			var t: Dictionary = tiles[t_idx]
			var tbtn := _tile_button(str(t.get("text", "Tile")), t.get("texture", "blue"), picked["tile"] == t_idx)
			tbtn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var ti := t_idx
			tbtn.pressed.connect(func() -> void:
				if _locked: return
				picked["tile"] = -1 if picked["tile"] == ti else ti
				rebuild_ref[0].call()
			)
			bank_box.add_child(tbtn)

	rebuild_ref.append(rebuild)
	rebuild.call()

	_evaluate_fn = func() -> Dictionary:
		if placements.size() < slots.size():
			return {"incomplete": true, "msg": "Place a tile into every slot before checking!"}
		for s_idx in range(slots.size()):
			var expected := str(slots[s_idx].get("expectedTileText", "")).strip_edges().to_lower()
			var got := str(tiles[placements[s_idx]].get("text", "")).strip_edges().to_lower()
			if got != expected:
				return {"ok": false, "msg": "Some tiles didn't match their slots. Review the explanation below!"}
		return {"ok": true, "msg": "Awesome! Every tile matched the exact right slot."}


func _build_tile_order(host: VBoxContainer, q: Dictionary) -> void:
	var tiles: Array = q.get("tiles", [])
	var shuffled: Array[int] = []
	for i in range(tiles.size()): shuffled.append(i)
	shuffled.shuffle()
	var chosen: Array[int] = []

	var tray_lbl := Label.new()
	tray_lbl.text = "Your Arranged Tiles (tap to remove):"
	tray_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.add_child(tray_lbl)

	var tray := HFlowContainer.new()
	tray.add_theme_constant_override("h_separation", 8)
	tray.add_theme_constant_override("v_separation", 8)
	host.add_child(tray)

	var bank := HFlowContainer.new()
	bank.add_theme_constant_override("h_separation", 8)
	bank.add_theme_constant_override("v_separation", 8)
	host.add_child(bank)

	var rebuild_ref: Array[Callable] = []
	var rebuild := func() -> void:
		for c in tray.get_children(): c.queue_free()
		for c in bank.get_children(): c.queue_free()
		for pos in range(chosen.size()):
			var t: Dictionary = tiles[chosen[pos]]
			var b := _tile_button(str(t.get("text", "")), t.get("texture", "blue"))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var p := pos
			b.pressed.connect(func() -> void:
				if _locked: return
				chosen.remove_at(p)
				rebuild_ref[0].call()
			)
			tray.add_child(b)
		for idx in shuffled:
			if chosen.has(idx): continue
			var t: Dictionary = tiles[idx]
			var b := _tile_button(str(t.get("text", "")), t.get("texture", "gold"))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var ti := idx
			b.pressed.connect(func() -> void:
				if _locked: return
				chosen.append(ti)
				rebuild_ref[0].call()
			)
			bank.add_child(b)

	rebuild_ref.append(rebuild)
	rebuild.call()

	_evaluate_fn = func() -> Dictionary:
		if chosen.size() < tiles.size():
			return {"incomplete": true, "msg": "Place all tiles in order before checking!"}
		var got_parts := PackedStringArray()
		var exp_parts := PackedStringArray()
		for i in range(tiles.size()):
			got_parts.append(str(tiles[chosen[i]].get("text", "")).strip_edges())
			exp_parts.append(str(tiles[i].get("text", "")).strip_edges())
		var got_s := " ".join(got_parts)
		var exp_s := " ".join(exp_parts)
		if got_s == exp_s:
			return {"ok": true, "msg": "Perfect order: \"%s\"" % exp_s}
		return {"ok": false, "msg": "Expected order: \"%s\"" % exp_s}


func _on_check(q: Dictionary) -> void:
	if not _evaluate_fn.is_valid():
		return
	var res: Dictionary = _evaluate_fn.call()
	for c in _feedback_box.get_children(): c.queue_free()

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	var is_ok := bool(res.get("ok", false))
	sb.bg_color = Color("dcfce7") if is_ok else Color("fee2e2")
	sb.border_color = Color("15803d") if is_ok else Color("dc2626")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	_feedback_box.add_child(panel)

	var txt := str(res.get("msg", ""))
	if not bool(res.get("incomplete", false)):
		_locked = true
		if is_ok:
			_correct_count += 1
			_points += int(q.get("points", 10))
		var explain := str(q.get("explanation", "")).strip_edges()
		if not explain.is_empty():
			txt += "\nWhy: " + explain
		_check_btn.visible = false
		_next_btn.visible = true

	var lbl := Label.new()
	lbl.text = txt
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", Color("14532d") if is_ok else Color("7f1d1d"))
	panel.add_child(lbl)


func _render_summary() -> void:
	var total := maxi(1, _questions.size())
	var ratio := float(_correct_count) / float(total)
	var stars := 3 if ratio >= 0.9 else (2 if ratio >= 0.6 else 1)
	CURATED.save_level_result(str(_lesson.get("lesson_id", "")), _level_index, stars, _points)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _parchment_box_style())
	_stage_host.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var h := Label.new()
	h.text = "LEVEL %d COMPLETE!" % (_level_index + 1)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_override("font", STYLE.TITLE_FONT)
	h.add_theme_font_size_override("font_size", 24)
	h.add_theme_color_override("font_color", Color("006030"))
	vbox.add_child(h)

	var s_lbl := Label.new()
	s_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.add_theme_font_size_override("font_size", 34)
	s_lbl.add_theme_color_override("font_color", Color("f59e0b"))
	vbox.add_child(s_lbl)

	var info := Label.new()
	info.text = "%d / %d correct  •  %d points" % [_correct_count, total, _points]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(info)

	var replay := _tile_button("Replay Level", "gold")
	replay.custom_minimum_size = Vector2(0, 48)
	replay.pressed.connect(func() -> void: restart_requested.emit(_level_id))
	vbox.add_child(replay)

	var done_btn := _tile_button("Back to Adventure Map", "emerald")
	done_btn.custom_minimum_size = Vector2(0, 48)
	done_btn.pressed.connect(func() -> void: exit_requested.emit())
	vbox.add_child(done_btn)


func _wood_box_style() -> StyleBox:
	return STYLE.svg_frame("top", 10, 6)


func _parchment_box_style() -> StyleBox:
	return STYLE.svg_plaque(24, 18)
