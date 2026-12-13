extends Control

## Authentic SYNTAXTILES Gameplay Board for Curated Lessons.
## Follows the exact Emerald Meadows layout of GameplayBoard.tscn:
## - Bright sunlit Emerald Meadows backdrop (no dark muddy scrim)
## - Wooden Top HUD + Wooden Stage Pill + Recessed Slate Progress Tray
## - Real carved wooden Sentence Board (board.png with leaves & stones)
## - Open meadow Drop Slots / Answer Area
## - Reusable Glossy 3D SVG Ceramic Tiles at the bottom
## - Official Green Oval Wooden Buttons (STYLE.svg_button) for Check / Next / Replay

signal exit_requested
signal restart_requested(level_id: String)

const STYLE := preload("res://src/ui/components/GameStyle.gd")
const DEV_FONTS := preload("res://src/ui/components/DevFontCatalog.gd")
const SFX := preload("res://src/ui/components/SfxPlayer.gd")
const BG_TEX := preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const BOARD_TEX := preload("res://assets/boards/board.png")
const STAR_TEX := preload("res://assets/rewards/star_yellow1.png")
const MENU_FONT := preload("res://assets/fonts/MatchaBlock.otf")
const CURATED := preload("res://src/infrastructure/CuratedLessonStore.gd")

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
var _score_lbl: Label
var _round_lbl: Label
var _check_btn: Button
var _next_btn: Button
var _evaluate_fn: Callable = Callable()
var _svg_tex_cache := {}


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

	# Bright sunlit Emerald Meadows backdrop (matching original GameplayBoard.tscn)
	var bg := TextureRect.new()
	bg.texture = BG_TEX
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	_root_box = VBoxContainer.new()
	_root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_root_box)

	# 1. Authentic Wooden Top HUD Bar (Back square + Level/Round + ★ Score)
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 10, 6))
	_root_box.add_child(hud_panel)

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 10)
	hud_panel.add_child(hud)

	var back := _oval_button("<", "parchment", true)
	back.custom_minimum_size = Vector2(44, 42)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: exit_requested.emit())
	hud.add_child(back)

	_round_lbl = Label.new()
	_round_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_round_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_round_lbl.add_theme_font_override("font", MENU_FONT)
	_round_lbl.add_theme_font_size_override("font_size", 13)
	_round_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	_round_lbl.add_theme_constant_override("outline_size", 4)
	_round_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	hud.add_child(_round_lbl)

	_score_lbl = Label.new()
	_score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_score_lbl.add_theme_font_override("font", MENU_FONT)
	_score_lbl.add_theme_font_size_override("font_size", 15)
	_score_lbl.add_theme_color_override("font_color", Color("ffe88a"))
	_score_lbl.add_theme_constant_override("outline_size", 4)
	_score_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	hud.add_child(_score_lbl)

	_stage_host = VBoxContainer.new()
	_stage_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_host.add_theme_constant_override("separation", 12)
	_root_box.add_child(_stage_host)


func _update_hud() -> void:
	var q_num := mini(_q_idx + 1, maxi(1, _questions.size()))
	_round_lbl.text = "LEVEL %d\nROUND %d / %d" % [_level_index + 1, q_num, maxi(1, _questions.size())]
	_score_lbl.text = "★ %d" % _points


func _render_question() -> void:
	for c in _stage_host.get_children():
		c.queue_free()
	_locked = false
	_update_hud()

	if _questions.is_empty() or _q_idx >= _questions.size():
		_render_summary()
		return

	var q: Dictionary = _questions[_q_idx] if _questions[_q_idx] is Dictionary else {}
	var q_type := str(q.get("type", "multiple_choice"))

	# 2. Wooden Stage Header Pill (matching "STAGE 1 • IDENTIFY THE CLAUSES")
	var type_names := {
		"multiple_choice": "CHOOSE THE TILE",
		"identification": "IDENTIFY THE ANSWER",
		"drag_drop": "MATCH THE TILES",
		"true_false": "TRUE OR FALSE",
		"tile_order": "BUILD THE SENTENCE",
	}
	var stage_pill := PanelContainer.new()
	stage_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage_pill.add_theme_stylebox_override("panel", STYLE.svg_button("wood", "normal"))
	_stage_host.add_child(stage_pill)
	var stage_lbl := Label.new()
	stage_lbl.text = "  QUESTION %d • %s  " % [_q_idx + 1, str(type_names.get(q_type, "CHALLENGE"))]
	stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_lbl.add_theme_font_override("font", MENU_FONT)
	stage_lbl.add_theme_font_size_override("font_size", 13)
	stage_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	stage_lbl.add_theme_constant_override("outline_size", 4)
	stage_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	stage_pill.add_child(stage_lbl)

	# 3. Recessed Dark-Slate Progress Tray (matching 1. CLAUSES / 2. PARTS / 3. STRUCTURE)
	var tray_wood := PanelContainer.new()
	var tw_sb := StyleBoxFlat.new()
	tw_sb.bg_color = Color("6e4423")
	tw_sb.border_color = Color("4a2b13")
	tw_sb.set_border_width_all(2)
	tw_sb.border_width_bottom = 5
	tw_sb.set_corner_radius_all(16)
	tw_sb.set_content_margin_all(8)
	tray_wood.add_theme_stylebox_override("panel", tw_sb)
	_stage_host.add_child(tray_wood)

	var tray_row := HBoxContainer.new()
	tray_row.add_theme_constant_override("separation", 6)
	tray_wood.add_child(tray_row)
	for qi in range(mini(_questions.size(), 5)):
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ssb := StyleBoxFlat.new()
		var is_cur := qi == _q_idx
		var is_done := qi < _q_idx
		ssb.bg_color = Color("14532d") if is_done else (Color("141f2b") if is_cur else Color("1f2d3d"))
		ssb.border_color = Color("22c55e") if is_done else (Color("f59e0b") if is_cur else Color("7b8fa6"))
		ssb.set_border_width_all(2)
		ssb.set_corner_radius_all(12)
		ssb.set_content_margin_all(6)
		slot.add_theme_stylebox_override("panel", ssb)
		var slbl := Label.new()
		slbl.text = "%d. Q%d\n%s" % [qi + 1, qi + 1, "DONE" if is_done else ("ACTIVE" if is_cur else "LOCKED")]
		slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slbl.add_theme_font_override("font", MENU_FONT)
		slbl.add_theme_font_size_override("font_size", 11)
		slbl.add_theme_color_override("font_color", Color("dcfce7") if is_done else (Color("ffe88a") if is_cur else Color("cbd5e1")))
		slot.add_child(slbl)
		tray_row.add_child(slot)

	# 4. Authentic Carved Wooden Sentence Board (board.png with leaves & stones!)
	var board_panel := PanelContainer.new()
	board_panel.custom_minimum_size = Vector2(0, 128)
	var board_sb := StyleBoxTexture.new()
	board_sb.texture = BOARD_TEX
	board_sb.texture_margin_left = 42
	board_sb.texture_margin_right = 42
	board_sb.texture_margin_top = 34
	board_sb.texture_margin_bottom = 36
	board_sb.content_margin_left = 26
	board_sb.content_margin_right = 26
	board_sb.content_margin_top = 20
	board_sb.content_margin_bottom = 22
	board_panel.add_theme_stylebox_override("panel", board_sb)
	_stage_host.add_child(board_panel)

	var board_vbox := VBoxContainer.new()
	board_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	board_vbox.add_theme_constant_override("separation", 6)
	board_panel.add_child(board_vbox)

	var prompt := Label.new()
	prompt.text = str(q.get("prompt", "Solve this tile challenge!"))
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_override("font", DEV_FONTS.current_body_font())
	prompt.add_theme_font_size_override("font_size", 15)
	prompt.add_theme_color_override("font_color", Color("3b1d0b"))
	board_vbox.add_child(prompt)

	var sentence := str(q.get("sentence", "")).strip_edges()
	if not sentence.is_empty():
		var sl := Label.new()
		sl.text = "\"%s\"" % sentence
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.add_theme_font_override("font", DEV_FONTS.current_body_font())
		sl.add_theme_font_size_override("font_size", 17)
		sl.add_theme_color_override("font_color", Color("1e293b"))
		board_vbox.add_child(sl)

	# 5. Open Meadow Interactive Area (Drop slots / Tile bank)
	var interact_host := VBoxContainer.new()
	interact_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	interact_host.add_theme_constant_override("separation", 12)
	_stage_host.add_child(interact_host)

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
	_stage_host.add_child(_feedback_box)

	# 6. Authentic Green / Gold Oval Wooden Action Buttons (matching Image 4!)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_stage_host.add_child(actions)

	_check_btn = _oval_button("Check Answer", "emerald")
	_check_btn.custom_minimum_size = Vector2(240, 50)
	_check_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_check_btn.pressed.connect(func() -> void: _on_check(q))
	actions.add_child(_check_btn)

	_next_btn = _oval_button("Next Question" if _q_idx + 1 < _questions.size() else "Finish Level", "gold")
	_next_btn.custom_minimum_size = Vector2(240, 50)
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next_btn.visible = false
	_next_btn.pressed.connect(func() -> void:
		_q_idx += 1
		_render_question()
	)
	actions.add_child(_next_btn)


func _oval_button(label: String, variant: String = "emerald", dark_ink: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 48)
	btn.add_theme_font_override("font", MENU_FONT)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_stylebox_override("normal", STYLE.svg_button(variant, "normal"))
	btn.add_theme_stylebox_override("hover", STYLE.svg_button(variant, "hover"))
	btn.add_theme_stylebox_override("pressed", STYLE.svg_button(variant, "pressed"))
	if dark_ink:
		btn.add_theme_color_override("font_color", Color("261005"))
		btn.add_theme_color_override("font_hover_color", Color("140702"))
		btn.add_theme_constant_override("outline_size", 0)
	else:
		btn.add_theme_color_override("font_color", Color("fff6dc"))
		btn.add_theme_color_override("font_hover_color", Color("ffffff"))
		btn.add_theme_constant_override("outline_size", 4)
		btn.add_theme_color_override("font_outline_color", Color("1f0b03"))
	btn.pressed.connect(func() -> void: SFX.play(self, "click", 0.06))
	return btn


func _build_svg_tile_texture(col: Color) -> Texture2D:
	var key := col.to_html(false)
	if _svg_tex_cache.has(key):
		return _svg_tex_cache[key]
	var base := "#" + key
	var dark := "#" + col.darkened(0.36).to_html(false)
	var deep := "#" + col.darkened(0.50).to_html(false)
	var light := "#" + col.lightened(0.36).to_html(false)
	var bright := "#" + col.lightened(0.58).to_html(false)
	var svg := """<svg viewBox="0 0 220 224" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="skirt" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="{dark}" />
      <stop offset="16%" stop-color="{light}" />
      <stop offset="35%" stop-color="{base}" />
      <stop offset="82%" stop-color="{dark}" />
      <stop offset="100%" stop-color="{deep}" />
    </linearGradient>
    <linearGradient id="rim" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="{bright}" />
      <stop offset="35%" stop-color="{base}" />
      <stop offset="100%" stop-color="{dark}" />
    </linearGradient>
    <linearGradient id="ivory" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FFFDF8" />
      <stop offset="55%" stop-color="#FBF3E4" />
      <stop offset="88%" stop-color="#F2E4CC" />
      <stop offset="100%" stop-color="#DFCEB0" />
    </linearGradient>
    <linearGradient id="gloss" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.92" />
      <stop offset="65%" stop-color="#FFFFFF" stop-opacity="0.22" />
      <stop offset="100%" stop-color="#FFFFFF" stop-opacity="0" />
    </linearGradient>
  </defs>
  <rect x="6" y="34" width="208" height="182" rx="46" fill="url(#skirt)" stroke="{deep}" stroke-width="2" />
  <path d="M 14 156 Q 16 196 52 204" fill="none" stroke="{bright}" stroke-width="4" stroke-linecap="round" opacity="0.55" />
  <rect x="6" y="6" width="208" height="182" rx="44" fill="url(#rim)" />
  <rect x="15" y="13" width="190" height="166" rx="36" fill="url(#ivory)" stroke="#FFFFFF" stroke-opacity="0.7" stroke-width="2" />
  <rect x="20" y="18" width="180" height="154" rx="31" fill="none" stroke="#CBB692" stroke-opacity="0.45" stroke-width="3" />
  <path d="M 30 62 C 30 34, 46 24, 84 23 C 62 32, 46 46, 36 74 C 31 74, 30 68, 30 62 Z" fill="url(#gloss)" />
  <rect x="46" y="17" width="128" height="7" rx="3.5" fill="#FFFFFF" opacity="0.55" />
</svg>""".format({"base": base, "dark": dark, "deep": deep, "light": light, "bright": bright})
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.0) == OK:
		var tex := ImageTexture.create_from_image(img)
		_svg_tex_cache[key] = tex
		return tex
	return null


func _tile_button(text: String, tex_val: Variant, selected: bool = false, compact: bool = false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(146, 74) if compact else Vector2(140, 72)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not compact else Control.SIZE_SHRINK_CENTER
	var col := _resolve_color(str(tex_val))
	var tex: Texture2D = _build_svg_tile_texture(col)
	if tex != null:
		var normal := StyleBoxTexture.new()
		normal.texture = tex
		normal.texture_margin_left = 24
		normal.texture_margin_right = 24
		normal.texture_margin_top = 18
		normal.texture_margin_bottom = 26
		normal.content_margin_left = 16
		normal.content_margin_right = 16
		normal.content_margin_top = 10
		normal.content_margin_bottom = 16
		normal.modulate_color = Color(1.12, 1.06, 0.78, 1.0) if selected else Color.WHITE
		var hover := normal.duplicate()
		hover.modulate_color = Color(1.06, 1.06, 1.02, 1.0)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_font_override("font", DEV_FONTS.current_body_font())
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color("1e293b"))
	btn.add_theme_color_override("font_hover_color", Color("0f172a"))
	btn.add_theme_color_override("font_pressed_color", Color("0f172a"))
	btn.pressed.connect(func() -> void: SFX.play(self, "click", 0.06))
	return btn


func _drop_box_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.24, 0.15, 0.07, 0.90)
	sb.border_color = Color("f2d07b")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(12)
	return sb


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
			buttons[i].add_theme_stylebox_override("normal", sb)
			buttons[i].add_theme_stylebox_override("hover", sb)

	var hint_lbl := Label.new()
	hint_lbl.text = "Tap a ceramic tile to choose your answer:"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", DEV_FONTS.current_body_font())
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	hint_lbl.add_theme_constant_override("outline_size", 4)
	hint_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	host.add_child(hint_lbl)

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
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _drop_box_style())
	host.add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)

	var input := LineEdit.new()
	input.placeholder_text = "Type your answer here..."
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.custom_minimum_size = Vector2(0, 48)
	input.add_theme_font_size_override("font_size", 17)
	v.add_child(input)

	var hint := str(q.get("hint", "")).strip_edges()
	if not hint.is_empty():
		var hl := Label.new()
		hl.text = "Hint: " + hint
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.add_theme_color_override("font_color", Color("ffe88a"))
		v.add_child(hl)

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
	var state := {"choice": -1}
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
		btn_t.add_theme_stylebox_override("normal", sbt)
		var sbf: StyleBox = btn_f.get_theme_stylebox("normal").duplicate()
		if sbf is StyleBoxTexture: sbf.modulate_color = Color(1.12, 1.08, 0.80, 1.0) if state["choice"] == 0 else Color.WHITE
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
	var placements := {}
	var picked := {"tile": -1}

	var slots_box := VBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 8)
	host.add_child(slots_box)

	var bank_lbl := Label.new()
	bank_lbl.text = "Tap a tile below, then tap a slot above:"
	bank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bank_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	bank_lbl.add_theme_constant_override("outline_size", 4)
	bank_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	host.add_child(bank_lbl)

	var bank_box := GridContainer.new()
	bank_box.columns = 2
	bank_box.add_theme_constant_override("h_separation", 10)
	bank_box.add_theme_constant_override("v_separation", 10)
	host.add_child(bank_box)

	var rebuild_ref: Array[Callable] = []
	var rebuild := func() -> void:
		for c in slots_box.get_children(): c.queue_free()
		for c in bank_box.get_children(): c.queue_free()
		var used := {}
		for k in placements: used[placements[k]] = true

		for s_idx in range(slots.size()):
			var sl: Dictionary = slots[s_idx]
			var assigned_txt := "DROP TILE"
			if placements.has(s_idx):
				assigned_txt = "[ %s ]" % str(tiles[placements[s_idx]].get("text", "Tile"))
			var sbtn := Button.new()
			sbtn.text = "%s  →  %s" % [str(sl.get("label", "Slot")), assigned_txt]
			sbtn.custom_minimum_size = Vector2(0, 48)
			sbtn.add_theme_stylebox_override("normal", _drop_box_style())
			sbtn.add_theme_stylebox_override("hover", _drop_box_style())
			sbtn.add_theme_color_override("font_color", Color("ffe88a"))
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

	var drop_panel := PanelContainer.new()
	drop_panel.add_theme_stylebox_override("panel", _drop_box_style())
	host.add_child(drop_panel)

	var drop_v := VBoxContainer.new()
	drop_v.add_theme_constant_override("separation", 8)
	drop_panel.add_child(drop_v)

	var tray_lbl := Label.new()
	tray_lbl.text = "DROP TILES IN ORDER (TAP TO REMOVE)"
	tray_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tray_lbl.add_theme_font_override("font", MENU_FONT)
	tray_lbl.add_theme_font_size_override("font_size", 12)
	tray_lbl.add_theme_color_override("font_color", Color("ffe88a"))
	drop_v.add_child(tray_lbl)

	var tray := GridContainer.new()
	tray.columns = 2
	tray.add_theme_constant_override("h_separation", 8)
	tray.add_theme_constant_override("v_separation", 8)
	drop_v.add_child(tray)

	var bank := GridContainer.new()
	bank.columns = 2
	bank.add_theme_constant_override("h_separation", 10)
	bank.add_theme_constant_override("v_separation", 10)
	host.add_child(bank)

	var rebuild_ref: Array[Callable] = []
	var rebuild := func() -> void:
		for c in tray.get_children(): c.queue_free()
		for c in bank.get_children(): c.queue_free()
		for pos in range(chosen.size()):
			var t: Dictionary = tiles[chosen[pos]]
			var b := _tile_button(str(t.get("text", "")), t.get("texture", "blue"))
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
	sb.bg_color = Color("faf3e0")
	sb.border_color = Color("15803d") if is_ok else Color("dc2626")
	sb.set_border_width_all(3)
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	_feedback_box.add_child(panel)

	var txt := str(res.get("msg", ""))
	if not bool(res.get("incomplete", false)):
		_locked = true
		if is_ok:
			_correct_count += 1
			_points += int(q.get("points", 10))
			_update_hud()
		var explain := str(q.get("explanation", "")).strip_edges()
		if not explain.is_empty():
			txt += "\nWhy: " + explain
		_check_btn.visible = false
		_next_btn.visible = true

	var lbl := Label.new()
	lbl.text = txt
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", DEV_FONTS.current_body_font())
	lbl.add_theme_color_override("font_color", Color("14532d") if is_ok else Color("7f1d1d"))
	panel.add_child(lbl)


func _render_summary() -> void:
	var total := maxi(1, _questions.size())
	var ratio := float(_correct_count) / float(total)
	var stars := 3 if ratio >= 0.9 else (2 if ratio >= 0.6 else 1)
	CURATED.save_level_result(str(_lesson.get("lesson_id", "")), _level_index, stars, _points)

	# Authentic Old Results Screen (matching Image 4!)
	var banner := Label.new()
	banner.text = "Round complete!"
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_override("font", MENU_FONT)
	banner.add_theme_font_size_override("font_size", 20)
	banner.add_theme_color_override("font_color", Color("fff6dc"))
	banner.add_theme_constant_override("outline_size", 5)
	banner.add_theme_color_override("font_outline_color", Color("1f0b03"))
	_stage_host.add_child(banner)

	var card := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("faf3e0")
	csb.border_color = Color("6e4423")
	csb.set_border_width_all(4)
	csb.border_width_bottom = 7
	csb.set_corner_radius_all(18)
	csb.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", csb)
	_stage_host.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var h := Label.new()
	h.text = "LEVEL %d COMPLETE!" % (_level_index + 1)
	h.add_theme_font_override("font", DEV_FONTS.current_body_font())
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(h)

	var stars_row := HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 10)
	vbox.add_child(stars_row)
	for i in range(stars):
		var st := TextureRect.new()
		st.texture = STAR_TEX
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.custom_minimum_size = Vector2(44, 44)
		stars_row.add_child(st)

	var info := Label.new()
	info.text = "%d points  •  %d stars\nAccuracy: %d%%  (%d / %d correct)\nRewards: %d earned stars" % [
		_points, stars, int(round(ratio * 100.0)), _correct_count, total, stars
	]
	info.add_theme_font_override("font", DEV_FONTS.current_body_font())
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(info)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_host.add_child(spacer)

	var replay := _oval_button("Retry", "emerald")
	replay.custom_minimum_size = Vector2(0, 52)
	replay.pressed.connect(func() -> void: restart_requested.emit(_level_id))
	_stage_host.add_child(replay)

	var done_btn := _oval_button("Next Level", "emerald")
	done_btn.custom_minimum_size = Vector2(0, 52)
	done_btn.pressed.connect(func() -> void: exit_requested.emit())
	_stage_host.add_child(done_btn)
