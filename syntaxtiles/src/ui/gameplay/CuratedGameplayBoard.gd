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
const ANIMATED_BG := preload("res://src/ui/components/AnimatedMeadowBackground.tscn")
const ICON := preload("res://src/ui/components/IconButton.tscn")
const BOARD := preload("res://src/ui/components/SentenceBoard.tscn")
const SOCKET := preload("res://src/ui/components/TileSocket.tscn")
const STAR_TEX := preload("res://assets/rewards/star_yellow1.png")
const MENU_FONT := preload("res://assets/fonts/MatchaBlock.otf")
const CURATED := preload("res://src/infrastructure/CuratedLessonStore.gd")

const BLANK_TILE_PNGS := {
	"blue": "res://assets/tiles_blank/tile_blue.png",
	"gold": "res://assets/tiles_blank/tile_gold.png",
	"purple": "res://assets/tiles_blank/tile_purple.png",
	"pink": "res://assets/tiles_blank/tile_pink.png",
	"emerald": "res://assets/tiles_blank/tile_emerald.png",
	"teal": "res://assets/tiles_blank/tile_teal.png",
}

const OFFICIAL_TILE_PNGS := {
	"official_ic": "res://assets/clauses/glossy_independent_clause_tile.png",
	"official_dc": "res://assets/clauses/glossy_purple_dependent_clause_tile.png",
	"official_ic_dc": "res://assets/clauses/ic_dc_both_tile.png",
	"official_subject": "res://assets/components/glossy_blue_subject_tile.png",
	"official_verb": "res://assets/components/glossy_golden_verb_tile.png",
	"official_object": "res://assets/components/glossy_purple_object_tile.png",
	"official_complement": "res://assets/components/glossy_pink_complement_tile.png",
	"official_adverbial": "res://assets/components/glossy_teal_adverbial_grammar_tile.png",
	"official_simple": "res://assets/structures/glossy_sapphire_simple_syntax_tile.png",
	"official_compound": "res://assets/structures/glossy_compound_puzzle_tile.png",
	"official_complex": "res://assets/structures/complex_sentence_structure_badge.png",
	"official_compound_complex": "res://assets/structures/glossy_compound_complex_puzzle_tile.png",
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
var _score_lbl: Label
var _round_lbl: Label
var _check_btn: Button
var _next_btn: Button
var _evaluate_fn: Callable = Callable()
var _svg_tex_cache := {}
var _drag_active: bool = false
var _drag_moved: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_source: Control = null
var _drag_ghost: Control = null
var _drag_targets: Array = []
var _drag_on_drop: Callable = Callable()
var _drag_on_tap: Callable = Callable()
var _drag_payload: Variant = null
var _active_socket: Control = null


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

	# Official Animated Emerald Meadows backdrop (butterflies & sunlight, identical to GameplayBoard.gd)
	var background = ANIMATED_BG.instantiate()
	background.name = "AnimatedBackground"
	background.motion_intensity = 0.75
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	_root_box = VBoxContainer.new()
	_root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_root_box)

	# 1. Official Wooden Top HUD Bar (identical to GameplayBoard.gd)
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 6, 5))
	_root_box.add_child(hud_panel)

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 6)
	hud_panel.add_child(hud)

	var back = ICON.instantiate()
	back.label = "‹"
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


func _clear_drag() -> void:
	if is_instance_valid(_drag_ghost):
		_drag_ghost.queue_free()
	_drag_ghost = null
	if is_instance_valid(_drag_source):
		_drag_source.modulate.a = 1.0
	for t in _drag_targets:
		if is_instance_valid(t) and t.has_method("set_highlight"):
			t.set_highlight(false)
		elif is_instance_valid(t):
			t.modulate = Color.WHITE
	_drag_active = false
	_drag_moved = false
	_drag_source = null
	_drag_targets = []
	_drag_on_drop = Callable()
	_drag_on_tap = Callable()
	_drag_payload = null


func _input(event: InputEvent) -> void:
	if not _drag_active:
		return
	var pos := Vector2.ZERO
	var is_move := false
	var is_release := false
	if event is InputEventMouseMotion:
		pos = event.position
		is_move = true
	elif event is InputEventScreenDrag:
		pos = event.position
		is_move = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		pos = event.position
		is_release = true
	elif event is InputEventScreenTouch and not event.pressed:
		pos = event.position
		is_release = true
	else:
		return

	if is_move:
		if not _drag_moved and pos.distance_to(_drag_start) > 8.0:
			_drag_moved = true
			if is_instance_valid(_drag_source):
				_drag_source.modulate.a = 0.35
				var ghost := _drag_source.duplicate() as Control
				if ghost != null:
					ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
					ghost.z_index = 95
					ghost.modulate.a = 0.96
					ghost.scale = Vector2(1.08, 1.08)
					ghost.size = _drag_source.size
					ghost.pivot_offset = ghost.size * 0.5
					add_child(ghost)
					_drag_ghost = ghost
		if _drag_moved and is_instance_valid(_drag_ghost):
			_drag_ghost.global_position = pos - _drag_ghost.size * 0.5
			for t in _drag_targets:
				if not is_instance_valid(t):
					continue
				var r: Rect2 = t.get_global_rect().grow(18.0)
				var over := r.has_point(pos)
				if t.has_method("set_highlight"):
					t.set_highlight(over)
				else:
					t.modulate = Color(1.16, 1.12, 0.86, 1.0) if over else Color.WHITE
	elif is_release:
		var moved := _drag_moved
		var payload = _drag_payload
		var on_drop := _drag_on_drop
		var on_tap := _drag_on_tap
		var hit_idx := -1
		if moved:
			for i in range(_drag_targets.size()):
				var t = _drag_targets[i]
				if is_instance_valid(t) and t.get_global_rect().grow(22.0).has_point(pos):
					hit_idx = i
					break
		_clear_drag()
		if _locked:
			return
		if moved:
			if hit_idx >= 0 and on_drop.is_valid():
				SFX.play(self, "click", 0.06)
				on_drop.call(hit_idx, payload)
		elif on_tap.is_valid():
			SFX.play(self, "click", 0.06)
			on_tap.call()


func _attach_drag(btn: Button, payload: Variant, targets: Array, on_drop: Callable, on_tap: Callable) -> void:
	btn.gui_input.connect(func(ev: InputEvent) -> void:
		if _locked:
			return
		var pressed := false
		var p := Vector2.ZERO
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			pressed = true
			p = ev.global_position
		elif ev is InputEventScreenTouch and ev.pressed:
			pressed = true
			p = ev.position
		if pressed:
			_clear_drag()
			_drag_active = true
			_drag_moved = false
			_drag_start = p
			_drag_source = btn
			_drag_targets = targets
			_drag_on_drop = on_drop
			_drag_on_tap = on_tap
			_drag_payload = payload
			btn.accept_event()
	)


func _render_question() -> void:
	_clear_drag()
	_active_socket = null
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
	# 2. Official Wooden Stage Banner (STYLE.svg_plaque_header, identical to GameplayBoard.gd)
	var stage_pill := PanelContainer.new()
	stage_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage_pill.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(18, 7))
	_stage_host.add_child(stage_pill)
	var stage_lbl := Label.new()
	stage_lbl.text = "QUESTION %d • %s" % [_q_idx + 1, str(type_names.get(q_type, "CHALLENGE"))]
	stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_lbl.add_theme_font_override("font", STYLE.TITLE_FONT)
	stage_lbl.add_theme_font_size_override("font_size", 14)
	stage_lbl.add_theme_color_override("font_color", Color("ffe7a0"))
	stage_lbl.add_theme_constant_override("outline_size", 4)
	stage_lbl.add_theme_color_override("font_outline_color", Color("2b1207"))
	stage_pill.add_child(stage_lbl)

	# 3. Official Wooden Frame + Recessed Dark-Slate Progress Tray (STYLE.wood(4))
	var tray_wood := PanelContainer.new()
	tray_wood.add_theme_stylebox_override("panel", STYLE.wood(4))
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

	# 4. Official SentenceBoard.tscn (exact carved wooden board with leaves & stones!)
	var board = BOARD.instantiate()
	board.custom_minimum_size.y = 180
	var sentence_margin: Control = board.get_node("Margin")
	sentence_margin.offset_left = 54
	sentence_margin.offset_right = -54
	sentence_margin.offset_top = 50
	sentence_margin.offset_bottom = -42
	_stage_host.add_child(board)

	var sentence_lbl: Label = board.get_node("Margin/Scroll/Sentence")
	sentence_lbl.add_theme_font_override("font", STYLE.body_font())
	var prompt_str := str(q.get("prompt", "Solve this tile challenge!"))
	var sentence := str(q.get("sentence", "")).strip_edges()
	sentence_lbl.text = prompt_str if sentence.is_empty() else ("%s\n\n\"%s\"" % [prompt_str, sentence])

	var q_img_url := str(q.get("imageUrl", "")).strip_edges()
	if q_img_url.begins_with("data:image/"):
		var q_tex := _decode_data_url_texture(q_img_url)
		if q_tex != null:
			var pic := TextureRect.new()
			pic.texture = q_tex
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(0, 110)
			pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_stage_host.add_child(pic)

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
	var dark := "#" + col.darkened(0.32).to_html(false)
	var deep := "#" + col.darkened(0.54).to_html(false)
	var mid := "#" + col.lightened(0.18).to_html(false)
	var glow := "#" + col.lightened(0.46).to_html(false)
	var neon := "#" + col.lightened(0.72).to_html(false)
	var svg := """<svg viewBox="0 0 220 232" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="skirt" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="{deep}" />
      <stop offset="18%" stop-color="{dark}" />
      <stop offset="50%" stop-color="{base}" />
      <stop offset="82%" stop-color="{dark}" />
      <stop offset="100%" stop-color="{deep}" />
    </linearGradient>
    <linearGradient id="face" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="{glow}" />
      <stop offset="32%" stop-color="{mid}" />
      <stop offset="76%" stop-color="{base}" />
      <stop offset="100%" stop-color="{dark}" />
    </linearGradient>
    <radialGradient id="core" cx="50%" cy="38%" r="58%">
      <stop offset="0%" stop-color="{neon}" stop-opacity="0.48" />
      <stop offset="65%" stop-color="{base}" stop-opacity="0.0" />
      <stop offset="100%" stop-color="{deep}" stop-opacity="0.34" />
    </radialGradient>
    <linearGradient id="rim" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.95" />
      <stop offset="48%" stop-color="{neon}" stop-opacity="0.78" />
      <stop offset="100%" stop-color="#FFFFFF" stop-opacity="0.88" />
    </linearGradient>
    <linearGradient id="topglass" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.62" />
      <stop offset="100%" stop-color="#FFFFFF" stop-opacity="0.0" />
    </linearGradient>
  </defs>
  <rect x="6" y="34" width="208" height="190" rx="50" fill="url(#skirt)" stroke="{deep}" stroke-width="5" />
  <rect x="6" y="6" width="208" height="192" rx="48" fill="url(#face)" stroke="{deep}" stroke-width="5" />
  <rect x="11" y="11" width="198" height="182" rx="44" fill="url(#core)" />
  <rect x="16" y="16" width="188" height="172" rx="39" fill="none" stroke="url(#rim)" stroke-width="5" />
  <path d="M 24 88 C 24 34, 46 20, 110 20 C 174 20, 196 34, 196 88 C 166 72, 138 66, 110 66 C 82 66, 54 72, 24 88 Z" fill="url(#topglass)" />
  <path d="M 33 66 C 35 38, 52 28, 76 28 C 82 28, 84 35, 76 41 C 59 50, 48 61, 43 74 C 39 81, 32 76, 33 66 Z" fill="#FFFFFF" opacity="0.94" />
  <ellipse cx="33" cy="91" rx="6" ry="9" transform="rotate(14 33 91)" fill="#FFFFFF" opacity="0.88" />
  <path d="M 34 156 C 42 174, 60 182, 88 184" fill="none" stroke="#FFFFFF" stroke-width="4.5" stroke-linecap="round" opacity="0.72" />
  <path d="M 186 156 C 178 174, 160 182, 132 184" fill="none" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" opacity="0.58" />
</svg>""".format({"base": base, "dark": dark, "deep": deep, "mid": mid, "glow": glow, "neon": neon})
	var img := Image.new()
	if img.load_svg_from_string(svg, 1.0) == OK:
		var tex := ImageTexture.create_from_image(img)
		_svg_tex_cache[key] = tex
		return tex
	return null


func _nearest_blank_tile_key(col: Color) -> String:
	var best_key := "blue"
	var best_dist := 999.0
	for k in BLANK_TILE_PNGS:
		var c := Color(COLOR_MAP[k])
		var dr := col.r - c.r
		var dg := col.g - c.g
		var db := col.b - c.b
		var dist := dr * dr + dg * dg + db * db
		if dist < best_dist:
			best_dist = dist
			best_key = k
	return best_key


func _tile_texture_for(tex_val: Variant) -> Texture2D:
	var raw_tex := str(tex_val).strip_edges().to_lower()
	if OFFICIAL_TILE_PNGS.has(raw_tex):
		var path: String = OFFICIAL_TILE_PNGS[raw_tex]
		if ResourceLoader.exists(path):
			return load(path)
	var col := _resolve_color(raw_tex)
	var key := raw_tex if BLANK_TILE_PNGS.has(raw_tex) else _nearest_blank_tile_key(col)
	var bpath: String = BLANK_TILE_PNGS.get(key, BLANK_TILE_PNGS["blue"])
	if ResourceLoader.exists(bpath):
		return load(bpath)
	return null


func _tile_button(text: String, tex_val: Variant, selected: bool = false, compact: bool = false, icon_val: Variant = "none") -> Button:
	var btn := Button.new()
	var raw_tex := str(tex_val).strip_edges().to_lower()
	var is_official := OFFICIAL_TILE_PNGS.has(raw_tex)
	btn.text = "" if is_official else text
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(104, 104) if not compact else Vector2(96, 96)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var col := _resolve_color(raw_tex)
	var tex: Texture2D = null
	if is_official:
		var path: String = OFFICIAL_TILE_PNGS[raw_tex]
		if ResourceLoader.exists(path):
			tex = load(path)
	else:
		var key := raw_tex if BLANK_TILE_PNGS.has(raw_tex) else _nearest_blank_tile_key(col)
		var bpath: String = BLANK_TILE_PNGS.get(key, BLANK_TILE_PNGS["blue"])
		if ResourceLoader.exists(bpath):
			tex = load(bpath)
	if tex != null:
		var normal := StyleBoxTexture.new()
		normal.texture = tex
		normal.content_margin_left = 10
		normal.content_margin_right = 10
		normal.content_margin_top = 8
		normal.content_margin_bottom = 18
		normal.modulate_color = Color(1.14, 1.10, 0.82, 1.0) if selected else Color.WHITE
		var hover := normal.duplicate()
		hover.modulate_color = Color(1.06, 1.06, 1.04, 1.0)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", normal)
	var ink_col := col.darkened(0.38)
	btn.add_theme_font_override("font", MENU_FONT)
	btn.add_theme_font_size_override("font_size", 12 if text.length() > 14 else 14)
	btn.add_theme_color_override("font_color", ink_col)
	btn.add_theme_color_override("font_hover_color", ink_col.darkened(0.15))
	btn.add_theme_color_override("font_pressed_color", ink_col)
	btn.add_theme_constant_override("outline_size", 0)
	var icon_str := str(icon_val).strip_edges()
	if icon_str.begins_with("data:image/"):
		var itex := _decode_data_url_texture(icon_str)
		if itex != null:
			var badge := TextureRect.new()
			badge.texture = itex
			badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.custom_minimum_size = Vector2(24, 24)
			badge.size = Vector2(24, 24)
			badge.position = Vector2(btn.custom_minimum_size.x * 0.5 - 12.0, -8.0)
			btn.add_child(badge)
	return btn


func _drop_box_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.24, 0.15, 0.07, 0.90)
	sb.border_color = Color("f2d07b")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(12)
	return sb


func _decode_data_url_texture(data_url: String) -> Texture2D:
	var comma := data_url.find(",")
	if comma < 0:
		return null
	var header := data_url.substr(0, comma).to_lower()
	var b64 := data_url.substr(comma + 1)
	var bytes := Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		return null
	var img := Image.new()
	var err := ERR_INVALID_DATA
	if "image/png" in header:
		err = img.load_png_from_buffer(bytes)
	elif "image/jpeg" in header or "image/jpg" in header:
		err = img.load_jpg_from_buffer(bytes)
	elif "image/webp" in header:
		err = img.load_webp_from_buffer(bytes)
	if err == OK:
		return ImageTexture.create_from_image(img)
	return null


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

	# Official square wooden dashed DROP TILE socket right below the sentence board (drag OR tap!)
	var socket = SOCKET.instantiate()
	socket.wooden_frame = true
	socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	socket.custom_minimum_size = Vector2(110, 110)
	if not options.is_empty():
		socket.set_guide_texture(_tile_texture_for(options[0].get("texture", "blue")))
	host.add_child(socket)
	_active_socket = socket

	var slot_lbl := Label.new()
	slot_lbl.text = "DROP\nTILE"
	slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot_lbl.offset_left = 8
	slot_lbl.offset_right = -8
	slot_lbl.add_theme_font_override("font", MENU_FONT)
	slot_lbl.add_theme_font_size_override("font_size", 13)
	slot_lbl.add_theme_color_override("font_color", Color("ffe88a"))
	socket.add_child(slot_lbl)

	var snapped_holder := CenterContainer.new()
	snapped_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	socket.add_child(snapped_holder)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.add_child(spacer)

	var bank := HFlowContainer.new()
	bank.alignment = FlowContainer.ALIGNMENT_CENTER
	bank.add_theme_constant_override("h_separation", 10)
	bank.add_theme_constant_override("v_separation", 10)
	host.add_child(bank)

	var redraw_ref: Array[Callable] = []
	var redraw := func() -> void:
		for c in snapped_holder.get_children():
			c.queue_free()
		for i in range(buttons.size()):
			buttons[i].visible = state["selected"] != i
		if state["selected"] >= 0:
			var sel_opt: Dictionary = options[state["selected"]]
			slot_lbl.visible = false
			var placed := _tile_button(str(sel_opt.get("text", "")), sel_opt.get("texture", "blue"), false, true, sel_opt.get("icon", "none"))
			placed.pressed.connect(func() -> void:
				if _locked: return
				SFX.play(self, "click", 0.06)
				state["selected"] = -1
				redraw_ref[0].call()
			)
			snapped_holder.add_child(placed)
			socket.set_highlight(true)
		else:
			slot_lbl.visible = true
			socket.set_highlight(false)
	redraw_ref.append(redraw)

	for i in range(options.size()):
		var opt: Dictionary = options[i]
		var btn := _tile_button(str(opt.get("text", "Option")), opt.get("texture", "blue"), false, false, opt.get("icon", "none"))
		var idx := i
		var choose_fn := func() -> void:
			if _locked: return
			state["selected"] = idx
			redraw_ref[0].call()
		_attach_drag(btn, idx, [socket], func(_t_idx: int, _p: Variant) -> void: choose_fn.call(), choose_fn)
		bank.add_child(btn)
		buttons.append(btn)

	_evaluate_fn = func() -> Dictionary:
		var sel: int = state["selected"]
		if sel < 0:
			return {"incomplete": true, "msg": "Drag or tap a tile into DROP TILE first!"}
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
	input.text_submitted.connect(func(_txt: String) -> void:
		if not _locked:
			_on_check(q)
	)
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

	var socket = SOCKET.instantiate()
	socket.wooden_frame = true
	socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	socket.custom_minimum_size = Vector2(110, 110)
	host.add_child(socket)
	_active_socket = socket

	var slot_lbl := Label.new()
	slot_lbl.text = "DROP\nTILE"
	slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot_lbl.offset_left = 8
	slot_lbl.offset_right = -8
	slot_lbl.add_theme_font_override("font", MENU_FONT)
	slot_lbl.add_theme_font_size_override("font_size", 13)
	slot_lbl.add_theme_color_override("font_color", Color("ffe88a"))
	socket.add_child(slot_lbl)

	var snapped_holder := CenterContainer.new()
	snapped_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	socket.add_child(snapped_holder)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.add_child(spacer)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	host.add_child(row)

	var t_tile: Dictionary = q.get("trueTile", {"text": "TRUE", "texture": "emerald"})
	var f_tile: Dictionary = q.get("falseTile", {"text": "FALSE", "texture": "pink"})
	socket.set_guide_texture(_tile_texture_for(t_tile.get("texture", "emerald")))
	var t_text := str(t_tile.get("text", "TRUE"))
	var f_text := str(f_tile.get("text", "FALSE"))
	var btn_t := _tile_button(t_text, t_tile.get("texture", "emerald"), false, false, t_tile.get("icon", "none"))
	var btn_f := _tile_button(f_text, f_tile.get("texture", "pink"), false, false, f_tile.get("icon", "none"))
	row.add_child(btn_t)
	row.add_child(btn_f)

	var redraw_ref: Array[Callable] = []
	var redraw := func() -> void:
		for c in snapped_holder.get_children():
			c.queue_free()
		btn_t.visible = state["choice"] != 1
		btn_f.visible = state["choice"] != 0
		if state["choice"] >= 0:
			var sel_tile: Dictionary = t_tile if state["choice"] == 1 else f_tile
			var sel_txt := t_text if state["choice"] == 1 else f_text
			slot_lbl.visible = false
			var placed := _tile_button(sel_txt, sel_tile.get("texture", "emerald"), false, true, sel_tile.get("icon", "none"))
			placed.pressed.connect(func() -> void:
				if _locked: return
				SFX.play(self, "click", 0.06)
				state["choice"] = -1
				redraw_ref[0].call()
			)
			snapped_holder.add_child(placed)
			socket.set_highlight(true)
		else:
			slot_lbl.visible = true
			socket.set_highlight(false)
	redraw_ref.append(redraw)

	var pick_t := func() -> void:
		if _locked: return
		state["choice"] = 1
		redraw_ref[0].call()
	var pick_f := func() -> void:
		if _locked: return
		state["choice"] = 0
		redraw_ref[0].call()
	_attach_drag(btn_t, 1, [socket], func(_t_idx: int, _p: Variant) -> void: pick_t.call(), pick_t)
	_attach_drag(btn_f, 0, [socket], func(_t_idx: int, _p: Variant) -> void: pick_f.call(), pick_f)

	_evaluate_fn = func() -> Dictionary:
		if state["choice"] < 0:
			return {"incomplete": true, "msg": "Drag or tap TRUE or FALSE into DROP TILE first!"}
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
	bank_lbl.text = "Drag a tile into a slot above (or tap tile then slot):"
	bank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bank_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	bank_lbl.add_theme_constant_override("outline_size", 4)
	bank_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	host.add_child(bank_lbl)

	var bank_box := HFlowContainer.new()
	bank_box.alignment = FlowContainer.ALIGNMENT_CENTER
	bank_box.add_theme_constant_override("h_separation", 10)
	bank_box.add_theme_constant_override("v_separation", 10)
	host.add_child(bank_box)

	var rebuild_ref: Array[Callable] = []
	var rebuild := func() -> void:
		for c in slots_box.get_children(): c.queue_free()
		for c in bank_box.get_children(): c.queue_free()
		var used := {}
		for k in placements: used[placements[k]] = true
		var slot_targets: Array = []

		for s_idx in range(slots.size()):
			var sl: Dictionary = slots[s_idx]
			var assigned_txt := "DROP TILE"
			if placements.has(s_idx):
				assigned_txt = "[ %s ]" % str(tiles[placements[s_idx]].get("text", "Tile"))
			var sbtn := Button.new()
			sbtn.text = "%s  →  %s" % [str(sl.get("label", "Slot")), assigned_txt]
			sbtn.custom_minimum_size = Vector2(0, 50)
			sbtn.add_theme_stylebox_override("normal", _drop_box_style())
			sbtn.add_theme_stylebox_override("hover", _drop_box_style())
			sbtn.add_theme_color_override("font_color", Color("ffe88a"))
			var idx := s_idx
			sbtn.pressed.connect(func() -> void:
				if _locked: return
				if picked["tile"] >= 0:
					SFX.play(self, "click", 0.06)
					placements[idx] = picked["tile"]
					picked["tile"] = -1
				elif placements.has(idx):
					SFX.play(self, "click", 0.06)
					placements.erase(idx)
				rebuild_ref[0].call()
			)
			slots_box.add_child(sbtn)
			slot_targets.append(sbtn)

		for t_idx in range(tiles.size()):
			if used.has(t_idx): continue
			var t: Dictionary = tiles[t_idx]
			var tbtn := _tile_button(str(t.get("text", "Tile")), t.get("texture", "blue"), picked["tile"] == t_idx, true, t.get("icon", "none"))
			var ti := t_idx
			_attach_drag(
				tbtn,
				ti,
				slot_targets,
				func(hit_slot: int, tile_i: Variant) -> void:
					placements[hit_slot] = int(tile_i)
					picked["tile"] = -1
					rebuild_ref[0].call(),
				func() -> void:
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

	var tray := HFlowContainer.new()
	tray.alignment = FlowContainer.ALIGNMENT_CENTER
	tray.add_theme_constant_override("h_separation", 8)
	tray.add_theme_constant_override("v_separation", 8)
	drop_v.add_child(tray)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.add_child(spacer)

	var bank := HFlowContainer.new()
	bank.alignment = FlowContainer.ALIGNMENT_CENTER
	bank.add_theme_constant_override("h_separation", 10)
	bank.add_theme_constant_override("v_separation", 10)
	host.add_child(bank)

	var rebuild_ref: Array[Callable] = []
	var rebuild := func() -> void:
		for c in tray.get_children(): c.queue_free()
		for c in bank.get_children(): c.queue_free()
		for pos in range(chosen.size()):
			var t: Dictionary = tiles[chosen[pos]]
			var b := _tile_button(str(t.get("text", "")), t.get("texture", "blue"), false, true, t.get("icon", "none"))
			var p := pos
			b.pressed.connect(func() -> void:
				if _locked: return
				SFX.play(self, "click", 0.06)
				chosen.remove_at(p)
				rebuild_ref[0].call()
			)
			tray.add_child(b)
		for idx in shuffled:
			if chosen.has(idx): continue
			var t: Dictionary = tiles[idx]
			var b := _tile_button(str(t.get("text", "")), t.get("texture", "gold"), false, true, t.get("icon", "none"))
			var ti := idx
			var add_fn := func() -> void:
				if _locked: return
				chosen.append(ti)
				rebuild_ref[0].call()
			_attach_drag(b, ti, [drop_panel], func(_t_idx: int, _p: Variant) -> void: add_fn.call(), add_fn)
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
		_clear_drag()
		_locked = true
		if is_instance_valid(_active_socket) and _active_socket.has_method("set_feedback_state"):
			_active_socket.set_feedback_state("correct" if is_ok else "incorrect")
		if is_ok:
			SFX.play(self, "correct", 0.05)
			_correct_count += 1
			_points += int(q.get("points", 10))
			_update_hud()
		else:
			SFX.play(self, "wrong", 0.05)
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
	SFX.play(self, "game_finish", 0.0)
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
