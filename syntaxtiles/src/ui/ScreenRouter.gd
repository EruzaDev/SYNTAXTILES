class_name ScreenRouter
extends Control

signal route_requested(route: int)
signal development_preview_requested
signal development_student_requested
signal play_requested(level_id: String)

const NAV = preload("res://src/core/navigation/NavigationState.gd")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const MAP = preload("res://src/ui/student/AdventureMap.tscn")
const TUTORIAL = preload("res://src/ui/student/Tutorial.tscn")
const PAGE = preload("res://src/ui/student/StudentPage.tscn")
const SPLASH = preload("res://src/ui/student/Splash.tscn")
const LOADING = preload("res://src/ui/student/LoadingScreen.tscn")
const ANIMATED_BG = preload("res://src/ui/components/AnimatedMeadowBackground.tscn")
const IDLE_MOTION = preload("res://src/ui/components/IdleMotion.gd")
const MENU_FONT = preload("res://assets/fonts/MatchaBlock.otf")
const DEV_FONTS = preload("res://src/ui/components/DevFontCatalog.gd")
const BACKGROUND = preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const LOGO = preload("res://assets/branding/glossy_syntaxtiles_puzzle_logo.png")
const BOARD = preload("res://assets/boards/board.png")
const STAR = preload("res://assets/rewards/star_yellow1.png")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")
const CURATED = preload("res://src/infrastructure/CuratedLessonStore.gd")
const MUSIC = preload("res://src/ui/components/MusicPlayer.gd")
const MALE_ICON = preload("res://assets/characters/male_avatar.png")
const FEMALE_ICON = preload("res://assets/characters/female_avatar.png")
const CREAM = preload("res://assets/justification/reason_neutral.png")
const RIBBON = preload("res://assets/boards/ribbon.png")
const WELCOME_TEXT := "Master sentence construction by dissecting clauses, syntactic components, and sentence structures—and prove your grammar skills through interactive justifications."

var service
var current_route := NAV.Route.WELCOME
var start_game_button: TextureButton
var _content: VBoxContainer
var _page: Control
var _modal: CanvasLayer
var _splash: CanvasLayer
var _loading: CanvasLayer
var _background: Control
var _map


func _ready() -> void:
	var menu_theme := Theme.new()
	menu_theme.default_font = MENU_FONT
	theme = menu_theme
	_background = ANIMATED_BG.instantiate()
	_background.name = "AnimatedBackground"
	add_child(_background)
	resized.connect(_apply_responsive_margins)
	present(NAV.Route.WELCOME)
	_show_splash()
	show_loading(1.8)


func _apply_responsive_margins() -> void:
	if not is_instance_valid(_page):
		return
	var view_w := size.x
	var view_h := size.y
	if view_w <= 1.0:
		view_w = get_viewport_rect().size.x
	if view_h <= 1.0:
		view_h = get_viewport_rect().size.y
	if current_route == NAV.Route.LEVEL_MAP:
		_page.add_theme_constant_override("margin_left", 0)
		_page.add_theme_constant_override("margin_right", 0)
		_page.add_theme_constant_override("margin_top", 0)
		_page.add_theme_constant_override("margin_bottom", 0)
		_update_map_hud_bounds()
		return
	var max_w := 420.0
	var h_margin := 12 if view_w < 350.0 else 16
	if view_w > max_w + 32.0:
		h_margin = int(round((view_w - max_w) * 0.5))
	_page.add_theme_constant_override("margin_left", h_margin)
	_page.add_theme_constant_override("margin_right", h_margin)
	_page.add_theme_constant_override("margin_top", 12)
	_page.add_theme_constant_override("margin_bottom", 12)


func setup(value) -> void:
	service = value


func present(route: int) -> void:
	current_route = route
	if is_instance_valid(_page):
		remove_child(_page)
		_page.queue_free()
	_page = PAGE.instantiate()
	add_child(_page)
	_apply_responsive_margins()
	if is_inside_tree() and not Engine.get_meta("syntaxtiles_reduced_motion", false):
		_page.modulate.a = 0.0
		create_tween().tween_property(_page, "modulate:a", 1.0, 0.18)
	var vertical: VBoxContainer = _page.get_node("Vertical")
	var scroll: ScrollContainer = _page.get_node("Vertical/Scroll")
	_content = _page.get_node("Vertical/Scroll/Content")
	if route == NAV.Route.LEVEL_MAP:
		vertical.visible = false
		var map_layer := Control.new()
		map_layer.name = "MapLayer"
		map_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_page.add_child(map_layer)
		_build_map(map_layer)
		_update_map_hud_bounds()
		return
	MUSIC.play_track(self, "menu")
	match route:
		NAV.Route.WELCOME: _welcome()
		NAV.Route.HOW_TO_PLAY: _tutorial()
		NAV.Route.LESSONS: _lessons()
		NAV.Route.PROGRESS: _progress()
		NAV.Route.SETTINGS: _settings()
		NAV.Route.TEACHER_MODE: _teacher_mode()
		_: _welcome()


func _welcome() -> void:
	var view_h := size.y if size.y > 1.0 else get_viewport_rect().size.y
	var compact := view_h < 640.0
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6 if compact else 11)
	var top_frame := PanelContainer.new()
	top_frame.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 8 if compact else 10, 5 if compact else 7))
	_content.add_child(top_frame)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	top_frame.add_child(header)
	_header_button(header, "Teacher Mode", func() -> void: route_requested.emit(NAV.Route.TEACHER_MODE), "parchment", true)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_header_button(header, "Settings", func() -> void: route_requested.emit(NAV.Route.SETTINGS), "parchment", true)
	if service and service.development:
		var badge := Label.new()
		badge.text = "DEVELOPMENT • NOT APPROVED"
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_constant_override("outline_size", 4)
		_content.add_child(badge)
	var upper_space := Control.new()
	upper_space.custom_minimum_size.y = 2 if compact else 8
	upper_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(upper_space)
	var tile_dim := 36 if compact else 46
	var floats := HBoxContainer.new()
	floats.alignment = BoxContainer.ALIGNMENT_CENTER
	floats.add_theme_constant_override("separation", 26 if compact else 36)
	floats.custom_minimum_size.y = (tile_dim + 12)
	_content.add_child(floats)
	var svo_items := [["welcome_subject_blank.png", "S", "1e40af"], ["welcome_verb_blank.png", "V", "a16207"], ["welcome_object_blank.png", "O", "6b21a8"]]
	for idx in range(svo_items.size()):
		var item: Array = svo_items[idx]
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(tile_dim, tile_dim + 10)
		floats.add_child(holder)
		var shadow := Panel.new()
		var sh_style := StyleBoxFlat.new()
		sh_style.bg_color = Color(0.12, 0.22, 0.06, 0.28)
		sh_style.set_corner_radius_all(12)
		shadow.add_theme_stylebox_override("panel", sh_style)
		shadow.position = Vector2(5, tile_dim - 2)
		shadow.size = Vector2(tile_dim - 10, 8)
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(shadow)
		var tile := TextureRect.new()
		tile.texture = load("res://assets/branding/" + item[0])
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.position = Vector2(0, 2)
		tile.size = Vector2(tile_dim, tile_dim)
		holder.add_child(tile)
		IDLE_MOTION.attach(tile, 4.5, 0.015, 0.032, 1.75, float(idx) * 1.15, true)
		var letter := Label.new()
		letter.text = item[1]
		letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 15 if compact else 18)
		letter.add_theme_color_override("font_color", Color(item[2]))
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(letter)
	var logo_holder := Control.new()
	logo_holder.custom_minimum_size.y = 74 if compact else 108
	_content.add_child(logo_holder)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo_holder.add_child(logo)
	IDLE_MOTION.attach_logo(logo)
	var tagline := Label.new()
	tagline.text = "Build. Analyze. Justify."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 16 if compact else 19)
	tagline.add_theme_constant_override("outline_size", 6)
	tagline.add_theme_color_override("font_color", Color("ffe7a0"))
	tagline.add_theme_color_override("font_outline_color", Color("2b1207"))
	tagline.add_theme_color_override("font_shadow_color", Color(0.10, 0.04, 0.01, 0.6))
	tagline.add_theme_constant_override("shadow_offset_y", 2)
	_content.add_child(tagline)
	var lower_space := Control.new()
	lower_space.custom_minimum_size.y = 2 if compact else 8
	lower_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower_space)
	var plaque_wrap := VBoxContainer.new()
	plaque_wrap.add_theme_constant_override("separation", -10 if compact else -14)
	_content.add_child(plaque_wrap)
	var header_center := CenterContainer.new()
	header_center.z_index = 2
	plaque_wrap.add_child(header_center)
	var header_sign := PanelContainer.new()
	header_sign.custom_minimum_size = Vector2(0, 32 if compact else 40)
	header_sign.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(18 if compact else 24, 6 if compact else 8))
	header_center.add_child(header_sign)
	var heading := Label.new()
	heading.text = "Welcome to SYNTAXTILES"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 14 if compact else 16)
	heading.add_theme_color_override("font_color", Color("fff6dc"))
	heading.add_theme_constant_override("outline_size", 5)
	heading.add_theme_color_override("font_outline_color", Color("1f0b03"))
	header_sign.add_child(heading)
	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", STYLE.svg_plaque(30 if compact else 36, 16 if compact else 20))
	plaque_wrap.add_child(plaque)
	var description := Label.new()
	description.text = WELCOME_TEXT
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_override("font", DEV_FONTS.current_body_font())
	description.add_theme_font_size_override("font_size", 13 if compact else 16)
	description.add_theme_constant_override("line_spacing", 3 if compact else 5)
	description.add_theme_color_override("font_color", Color("3b1d0b"))
	plaque.add_child(description)
	if service and not service.error.is_empty(): _text(service.error)
	start_game_button = _button("Start Game", func() -> void:
		if DisplayServer.get_name() == "headless":
			play_requested.emit("")
		elif CURATED.list_downloaded().is_empty():
			if service:
				service.select_lesson("lesson-business-letters")
			route_requested.emit(NAV.Route.LEVEL_MAP)
		else:
			_show_start_game_hub(), "emerald")
	start_game_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_game_button.custom_minimum_size = Vector2(216 if compact else 244, 46 if compact else 54)
	start_game_button.get_node("Label").add_theme_font_size_override("font_size", 16 if compact else 18)
	var how := _button("How to Play", func() -> void: route_requested.emit(NAV.Route.HOW_TO_PLAY), "gold")
	how.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	how.custom_minimum_size = Vector2(196 if compact else 220, 42 if compact else 48)
	how.get_node("Label").add_theme_font_size_override("font_size", 15 if compact else 17)
	var bottom_space := Control.new()
	bottom_space.custom_minimum_size.y = 4 if compact else 10
	bottom_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(bottom_space)
	var bottom_frame := PanelContainer.new()
	bottom_frame.add_theme_stylebox_override("panel", STYLE.svg_frame("bottom", 8 if compact else 10, 5 if compact else 7))
	_content.add_child(bottom_frame)
	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 8)
	bottom_frame.add_child(navigation)
	_header_button(navigation, "Map", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP), "parchment", true, true)
	_header_button(navigation, "Lessons", func() -> void: route_requested.emit(NAV.Route.LESSONS), "parchment", true, true)
	_header_button(navigation, "Progress", func() -> void: route_requested.emit(NAV.Route.PROGRESS), "parchment", true, true)
	if OS.is_debug_build():
		# Keep hidden node for automated Phase04Test hook while keeping Welcome screen uncluttered;
		# The explicit preview remains a hidden automated test hook.
		var preview := _button("Dev Preview (Stages 1–3)", func() -> void: development_preview_requested.emit(), "wood")
		preview.name = "DevelopmentPreview"
		preview.visible = false


func _header_button(parent: Control, label: String, callback: Callable, variant: String = "wood", dark_ink: bool = false, expand: bool = false) -> void:
	var view_h := size.y if size.y > 1.0 else get_viewport_rect().size.y
	var compact := view_h < 640.0
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(0, 42)
	if expand:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 13 if compact else 14)
	if dark_ink:
		button.add_theme_color_override("font_color", Color("261005"))
		button.add_theme_color_override("font_hover_color", Color("140702"))
		button.add_theme_color_override("font_pressed_color", Color("3b1a08"))
		button.add_theme_color_override("font_focus_color", Color("261005"))
		button.add_theme_constant_override("outline_size", 0)
	else:
		button.add_theme_color_override("font_color", Color("fff6dc"))
		button.add_theme_color_override("font_hover_color", Color("ffffff"))
		button.add_theme_color_override("font_pressed_color", Color("f2d07b"))
		button.add_theme_color_override("font_focus_color", Color("fff6dc"))
		button.add_theme_constant_override("outline_size", 4)
		button.add_theme_color_override("font_outline_color", Color("1f0b03"))
	button.add_theme_stylebox_override("normal", STYLE.svg_button(variant, "normal"))
	button.add_theme_stylebox_override("hover", STYLE.svg_button(variant, "hover"))
	button.add_theme_stylebox_override("pressed", STYLE.svg_button(variant, "pressed"))
	button.add_theme_stylebox_override("focus", STYLE.svg_button(variant, "hover"))
	button.pressed.connect(func() -> void:
		SFX.play(self, "click", 0.06)
		callback.call())
	parent.add_child(button)


func _tutorial() -> void:
	_title("How to Play")
	var tutorial = TUTORIAL.instantiate()
	_content.add_child(tutorial)
	_button("Choose a Level", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP), "emerald")
	_button("Back", func() -> void: route_requested.emit(NAV.Route.WELCOME), "wood")


func _show_start_game_hub() -> void:
	for child in _content.get_children():
		child.queue_free()
	_content.add_theme_constant_override("separation", 12)

	# Consistent Wooden Top Header Bar (matches Welcome & Map)
	var top_frame := PanelContainer.new()
	top_frame.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 10, 6))
	_content.add_child(top_frame)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top_frame.add_child(top)
	_header_button(top, "Back", func() -> void: present(NAV.Route.WELCOME), "parchment", true)
	var title_lbl := Label.new()
	title_lbl.text = "PLAY & PROGRESS"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", MENU_FONT)
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	top.add_child(title_lbl)

	if not service or service.lessons.is_empty():
		var empty_box := _card_shell(_content)
		_panel_text(empty_box, "No lessons downloaded yet!\nOpen Lessons Corner to download curated adventures for offline play.")
		var go_corner := _compact_action_btn("Open Lessons Corner", Color("006030"), Color("ffffff"))
		go_corner.pressed.connect(func() -> void: route_requested.emit(NAV.Route.LESSONS))
		_content.add_child(go_corner)
		return

	for lesson in service.lessons:
		_add_play_progress_card(_content, lesson)

	var more_btn := _compact_action_btn("Browse More Lessons Online  →", Color("f59e0b"), Color("2b1404"))
	more_btn.custom_minimum_size = Vector2(0, 46)
	more_btn.pressed.connect(func() -> void: route_requested.emit(NAV.Route.LESSONS))
	_content.add_child(more_btn)


func _add_play_progress_card(parent: Control, lesson: Dictionary) -> void:
	var lid := str(lesson.get("lesson_id", ""))
	var is_curated := str(lesson.get("format", "")) == "syntaxtiles_curated_lesson"
	var map_id := str(lesson.get("settings", {}).get("map_id", "emerald-meadows"))
	var map_name := CURATED.map_display_name(map_id)
	var size_str := CURATED.format_lesson_size(lesson)

	var completed := 0
	var total_lvls := 1
	var earned_stars := 0
	if is_curated:
		var states := CURATED.build_level_states(lesson)
		total_lvls = maxi(1, states.size())
		for st in states:
			if bool(st.completed): completed += 1
			earned_stars += int(st.stars)
	else:
		var levels_arr: Array = lesson.get("levels", [])
		total_lvls = maxi(1, levels_arr.size())
		var prev_id := str(service.settings.active_lesson_id)
		service.settings.active_lesson_id = lid
		var st_res: Dictionary = service.level_states()
		service.settings.active_lesson_id = prev_id
		if st_res.ok:
			for st in st_res.data:
				if bool(st.completed): completed += 1
				earned_stars += int(st.stars)

	var card := _card_shell(parent)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	# Map Thumbnail Banner
	_add_map_thumbnail(vbox, map_id, "%s  •  %d Levels" % [map_name, total_lvls], size_str)

	# Title
	var title := Label.new()
	title.text = str(lesson.get("title", "Lesson"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", DEV_FONTS.current_body_font())
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(title)

	# Progress Bar & Stats
	var prog_row := HBoxContainer.new()
	prog_row.add_theme_constant_override("separation", 8)
	vbox.add_child(prog_row)
	var prog_lbl := Label.new()
	prog_lbl.text = "Progress: %d/%d Levels" % [completed, total_lvls]
	prog_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_lbl.add_theme_font_override("font", DEV_FONTS.current_body_font())
	prog_lbl.add_theme_font_size_override("font_size", 12)
	prog_lbl.add_theme_color_override("font_color", Color("4b3523"))
	prog_row.add_child(prog_lbl)

	var star_lbl := Label.new()
	star_lbl.text = "★ %d / %d" % [earned_stars, total_lvls * 3]
	star_lbl.add_theme_font_override("font", DEV_FONTS.current_body_font())
	star_lbl.add_theme_font_size_override("font_size", 12)
	star_lbl.add_theme_color_override("font_color", Color("b45309"))
	prog_row.add_child(star_lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(total_lvls)
	bar.value = float(completed)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("e5d9bf")
	bar_bg.set_corner_radius_all(6)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("15803d")
	bar_fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bar_bg)
	bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(bar)

	# Media Preview if attached
	var media_url := str(lesson.get("media", {}).get("url", "")).strip_edges()
	if not media_url.is_empty():
		_add_media_preview_strip(vbox, lesson.get("media", {}))

	# Play Action Button
	var play_btn := _compact_action_btn("Continue Adventure ▶" if completed > 0 else "Play Adventure ▶", Color("006030"), Color("ffffff"))
	play_btn.pressed.connect(func() -> void:
		var res: Dictionary = service.select_lesson(lid)
		if res.ok:
			route_requested.emit(NAV.Route.LEVEL_MAP)
		else:
			show_message("Unable to start", str(res.error))
	)
	vbox.add_child(play_btn)


func _lessons() -> void:
	_content.add_theme_constant_override("separation", 12)

	# Consistent Wooden Top Header Bar: Back | Lessons Corner | Sync
	var top_frame := PanelContainer.new()
	top_frame.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 10, 6))
	_content.add_child(top_frame)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top_frame.add_child(top)
	_header_button(top, "Back", func() -> void: route_requested.emit(NAV.Route.WELCOME), "parchment", true)

	var title_lbl := Label.new()
	title_lbl.text = "LESSONS CORNER"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", MENU_FONT)
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
	top.add_child(title_lbl)

	var online_list := VBoxContainer.new()
	online_list.add_theme_constant_override("separation", 14)

	_header_button(top, "Sync", func() -> void: _fetch_public_lessons(online_list), "parchment", true)

	# Collapsible Secret Class Code Card (keeps Lessons Corner clean & spacious!)
	var code_drawer := _card_shell(_content)
	code_drawer.visible = false
	var code_box := VBoxContainer.new()
	code_box.add_theme_constant_override("separation", 8)
	code_drawer.add_child(code_box)

	var toggle_code_btn := _compact_action_btn("Have a Secret Class Code?  ▼", Color("1f2d3d"), Color("ffe88a"))
	_content.add_child(toggle_code_btn)
	_content.move_child(toggle_code_btn, 1)
	toggle_code_btn.pressed.connect(func() -> void:
		code_drawer.visible = not code_drawer.visible
		toggle_code_btn.text = "Hide Secret Class Code  ▲" if code_drawer.visible else "Have a Secret Class Code?  ▼"
	)

	var code_hint := Label.new()
	code_hint.text = "Enter the code & password from your teacher to download a private lesson:"
	code_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	code_hint.add_theme_font_override("font", DEV_FONTS.current_body_font())
	code_hint.add_theme_font_size_override("font_size", 12)
	code_hint.add_theme_color_override("font_color", Color("4b3523"))
	code_box.add_child(code_hint)

	var code_in := LineEdit.new()
	code_in.placeholder_text = "Lesson Code (e.g. STX-XXXX)"
	code_in.custom_minimum_size = Vector2(0, 40)
	code_box.add_child(code_in)

	var pass_in := LineEdit.new()
	pass_in.placeholder_text = "Password"
	pass_in.secret = true
	pass_in.custom_minimum_size = Vector2(0, 40)
	code_box.add_child(pass_in)

	var unlock_status := Label.new()
	unlock_status.text = ""
	unlock_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_status.add_theme_font_size_override("font_size", 12)
	unlock_status.add_theme_color_override("font_color", Color("b91c1c"))
	code_box.add_child(unlock_status)

	var unlock_btn := _compact_action_btn("Unlock & Download Lesson", Color("006030"), Color("ffffff"))
	unlock_btn.pressed.connect(func() -> void:
		var c := code_in.text.strip_edges().to_upper()
		var p := pass_in.text.strip_edges()
		if c.is_empty():
			unlock_status.text = "Please enter a lesson code."
			return
		unlock_status.text = "Unlocking..."
		_fetch_unlock_lesson(c, p, unlock_status)
	)
	code_box.add_child(unlock_btn)

	# Online Lessons List (from SYNTAXTILES Website)
	_content.add_child(online_list)
	if DisplayServer.get_name() != "headless":
		_fetch_public_lessons(online_list)
	else:
		var empty_card := _card_shell(online_list)
		_panel_text(empty_card, "Connect online to browse available SYNTAXTILES lessons.")


func _card_shell(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("faf3e0")
	sb.border_color = Color("6e4423")
	sb.border_width_top = 3
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = 6
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	return panel


func _compact_action_btn(label: String, bg_hex: Color, text_hex: Color) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 42)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_hex
	sb.border_color = bg_hex.darkened(0.32)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(8)
	var sb_hover := sb.duplicate()
	sb_hover.bg_color = bg_hex.lightened(0.08)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_override("font", DEV_FONTS.current_body_font())
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", text_hex)
	btn.add_theme_color_override("font_hover_color", text_hex)
	btn.add_theme_color_override("font_pressed_color", text_hex)
	btn.pressed.connect(func() -> void: SFX.play(self, "click", 0.06))
	return btn


func _add_map_thumbnail(parent: VBoxContainer, map_id: String, left_badge: String, size_badge: String) -> void:
	var frame := PanelContainer.new()
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.custom_minimum_size = Vector2(0, 108)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color("141f2b")
	fsb.set_corner_radius_all(12)
	frame.add_theme_stylebox_override("panel", fsb)
	parent.add_child(frame)

	var map_path := CURATED.map_texture_path(map_id)
	var tex: Variant = load(map_path) if ResourceLoader.exists(map_path) else null
	if tex is Texture2D:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.add_child(tr)

	var scrim := ColorRect.new()
	scrim.color = Color(0.06, 0.10, 0.14, 0.36)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(scrim)

	var overlay := MarginContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_theme_constant_override("margin_left", 8)
	overlay.add_theme_constant_override("margin_right", 8)
	overlay.add_theme_constant_override("margin_top", 8)
	overlay.add_theme_constant_override("margin_bottom", 8)
	frame.add_child(overlay)

	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.size_flags_vertical = Control.SIZE_SHRINK_END
	overlay.add_child(bar)

	bar.add_child(_badge_pill(left_badge, Color("141f2b"), Color("ffe88a")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	bar.add_child(_badge_pill(size_badge, Color("006030"), Color("ffffff")))


func _badge_pill(txt: String, bg_col: Color, fg_col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", DEV_FONTS.current_body_font())
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", fg_col)
	p.add_child(l)
	return p


func _add_media_preview_strip(parent: VBoxContainer, media: Dictionary) -> void:
	var url := str(media.get("url", "")).strip_edges()
	if url.is_empty():
		return
	var m_type := str(media.get("type", "video"))
	var m_title := str(media.get("title", "Lesson Presentation" if m_type == "ppt" else "Lesson Video"))

	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1f2d3d")
	sb.border_color = Color("334155")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(8)
	box.add_theme_stylebox_override("panel", sb)
	parent.add_child(box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)

	# Pre-loaded Video Thumbnail (YouTube HD thumbnail fetched asynchronously!)
	var thumb_frame := PanelContainer.new()
	thumb_frame.custom_minimum_size = Vector2(96, 56)
	thumb_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color("0f172a")
	tsb.set_corner_radius_all(8)
	thumb_frame.add_theme_stylebox_override("panel", tsb)
	row.add_child(thumb_frame)

	var thumb_img := TextureRect.new()
	thumb_img.texture = preload("res://assets/rewards/book.png") if m_type == "ppt" else preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
	thumb_img.modulate = Color(0.55, 0.62, 0.72, 0.85)
	thumb_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumb_frame.add_child(thumb_img)

	var play_icon := Label.new()
	play_icon.text = "▶" if m_type != "ppt" else "SLIDES"
	play_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	play_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	play_icon.add_theme_font_size_override("font_size", 20 if m_type != "ppt" else 12)
	play_icon.add_theme_color_override("font_color", Color("ffe88a"))
	play_icon.add_theme_constant_override("outline_size", 4)
	play_icon.add_theme_color_override("font_outline_color", Color("0f172a"))
	thumb_frame.add_child(play_icon)

	var yt_thumb := CURATED.youtube_thumbnail_url(url)
	if not yt_thumb.is_empty() and DisplayServer.get_name() != "headless":
		_preload_remote_image(yt_thumb, thumb_img)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var lbl := Label.new()
	lbl.text = m_title
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", DEV_FONTS.current_body_font())
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("f8fafc"))
	info.add_child(lbl)

	var open_btn := _compact_action_btn("Watch Video ▶" if m_type != "ppt" else "Open Slides ▶", Color("f59e0b"), Color("2b1404"))
	open_btn.custom_minimum_size = Vector2(0, 32)
	open_btn.pressed.connect(func() -> void: _open_in_app_media_viewer(media))
	info.add_child(open_btn)


func _open_in_app_media_viewer(media: Dictionary) -> void:
	close_modal()
	var url := str(media.get("url", "")).strip_edges()
	var playable := CURATED.playable_media_url(url)
	var m_type := str(media.get("type", "video"))
	var m_title := str(media.get("title", "Lesson Presentation" if m_type == "ppt" else "Lesson Video"))
	var is_ppt := m_type == "ppt"

	var layer := CanvasLayer.new()
	layer.name = "MediaViewerModal"
	layer.layer = 30
	add_child(layer)
	_modal = layer

	var overlay := ColorRect.new()
	overlay.color = Color(0.04, 0.08, 0.06, 0.78)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("faf3e0")
	sb.border_color = Color("6e4423")
	sb.border_width_top = 4
	sb.border_width_left = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "LESSON SLIDES" if is_ppt else "LESSON VIDEO PLAYER"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", MENU_FONT)
	hdr.add_theme_font_size_override("font_size", 17)
	hdr.add_theme_color_override("font_color", Color("006030"))
	vbox.add_child(hdr)

	var title_l := Label.new()
	title_l.text = m_title
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.add_theme_font_override("font", DEV_FONTS.current_body_font())
	title_l.add_theme_font_size_override("font_size", 14)
	title_l.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(title_l)

	# 16:9 Preview / Native Player Frame
	var screen := PanelContainer.new()
	screen.custom_minimum_size = Vector2(308, 174)
	screen.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color("0f172a")
	ssb.set_corner_radius_all(12)
	screen.add_theme_stylebox_override("panel", ssb)
	vbox.add_child(screen)

	if url.to_lower().ends_with(".ogv") and ResourceLoader.exists(url):
		var vsp := VideoStreamPlayer.new()
		vsp.stream = load(url)
		vsp.expand = true
		vsp.autoplay = true
		vsp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.add_child(vsp)
	else:
		var preview := TextureRect.new()
		preview.texture = preload("res://assets/rewards/book.png") if is_ppt else preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
		preview.modulate = Color(0.65, 0.72, 0.80, 0.90)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.add_child(preview)
		var yt_thumb := CURATED.youtube_thumbnail_url(url)
		if not yt_thumb.is_empty() and DisplayServer.get_name() != "headless":
			_preload_remote_image(yt_thumb, preview)

		var play_badge := Label.new()
		play_badge.text = "▶" if not is_ppt else "SLIDES"
		play_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		play_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		play_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		play_badge.add_theme_font_size_override("font_size", 42 if not is_ppt else 22)
		play_badge.add_theme_color_override("font_color", Color("ffe88a"))
		play_badge.add_theme_constant_override("outline_size", 6)
		play_badge.add_theme_color_override("font_outline_color", Color("0f172a"))
		screen.add_child(play_badge)

	var note := Label.new()
	note.text = "Streamed directly (zero device storage used)."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_override("font", DEV_FONTS.current_body_font())
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color("5b4b3a"))
	vbox.add_child(note)

	var watch_btn := _compact_action_btn("Play Fullscreen ▶" if not is_ppt else "View Presentation ▶", Color("006030"), Color("ffffff"))
	watch_btn.pressed.connect(func() -> void: OS.shell_open(playable))
	vbox.add_child(watch_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	var copy_btn := _compact_action_btn("Copy Link", Color("f59e0b"), Color("2b1404"))
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(playable)
		copy_btn.text = "✓ Copied!"
	)
	row.add_child(copy_btn)

	var close_btn := _compact_action_btn("Close", Color("6e4423"), Color("fff6dc"))
	close_btn.pressed.connect(func() -> void: close_modal())
	row.add_child(close_btn)


func _preload_remote_image(url: String, target: TextureRect) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 6.0
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if code != 200 or not is_instance_valid(target):
			return
		var img := Image.new()
		var err := img.load_jpg_from_buffer(body)
		if err != OK:
			err = img.load_png_from_buffer(body)
		if err == OK:
			target.modulate = Color.WHITE
			target.texture = ImageTexture.create_from_image(img)
	)
	if http.request(url) != OK:
		http.queue_free()


func _add_online_lesson_card(list_host: VBoxContainer, raw_item: Dictionary) -> void:
	var normalized := CURATED.normalize_lesson(raw_item)
	var lid := str(normalized.lesson_id)
	var map_id := str(normalized.settings.map_id)
	var map_name := CURATED.map_display_name(map_id)
	var lvl_count := maxi(1, int(normalized.settings.level_count))
	var size_str := CURATED.format_lesson_size(normalized)
	var downloaded := CURATED.is_downloaded(lid)

	var card := _card_shell(list_host)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	# 1. Scenic Map Thumbnail + Level Count + Exact Lesson Size
	_add_map_thumbnail(vbox, map_id, "%s • %d Lvls" % [map_name, lvl_count], size_str)

	# 2. Wrapped Title & Metadata (Zero overflow!)
	var title := Label.new()
	title.text = str(normalized.title)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", DEV_FONTS.current_body_font())
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("231910"))
	vbox.add_child(title)

	var meta := Label.new()
	meta.text = "By %s  •  %s" % [str(normalized.teacher_name), str(normalized.grade_level)]
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta.add_theme_font_override("font", DEV_FONTS.current_body_font())
	meta.add_theme_font_size_override("font_size", 12)
	meta.add_theme_color_override("font_color", Color("5b4b3a"))
	vbox.add_child(meta)

	var desc := str(normalized.description).strip_edges()
	if not desc.is_empty():
		var dl := Label.new()
		dl.text = desc
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_override("font", DEV_FONTS.current_body_font())
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color("4b3523"))
		vbox.add_child(dl)

	# 3. Pre-loaded Video / PowerPoint Preview
	if not str(normalized.media.url).is_empty():
		_add_media_preview_strip(vbox, normalized.media)

	# 4. Offline Download & Play Actions
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	vbox.add_child(act_row)

	if downloaded:
		var play_btn := _compact_action_btn("✓ Offline Ready • Play ▶", Color("006030"), Color("ffffff"))
		play_btn.pressed.connect(func() -> void:
			if service:
				service.import_curated_lesson(normalized)
				route_requested.emit(NAV.Route.LEVEL_MAP)
		)
		act_row.add_child(play_btn)

		var rm_btn := _compact_action_btn("Remove", Color("b91c1c"), Color("ffffff"))
		rm_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		rm_btn.custom_minimum_size = Vector2(82, 42)
		rm_btn.pressed.connect(func() -> void:
			if service:
				service.remove_curated_lesson(lid)
			_fetch_public_lessons(list_host)
		)
		act_row.add_child(rm_btn)
	else:
		var dl_btn := _compact_action_btn("Download Offline (%s)" % size_str, Color("f59e0b"), Color("2b1404"))
		dl_btn.pressed.connect(func() -> void:
			if service:
				var imp: Dictionary = service.import_curated_lesson(normalized)
				if imp.ok:
					_fetch_public_lessons(list_host)
					show_message("Saved Offline!", "\"%s\" (%s) is ready to play offline in Start Game!" % [str(normalized.title), size_str])
				else:
					show_message("Download Failed", str(imp.error))
		)
		act_row.add_child(dl_btn)


func _http_failure_reason(res: int, code: int) -> String:
	if code > 0:
		return "HTTP %d" % code
	match res:
		HTTPRequest.RESULT_CANT_RESOLVE:
			return "cannot resolve host"
		HTTPRequest.RESULT_CANT_CONNECT:
			return "connection failed"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "TLS handshake failed"
		HTTPRequest.RESULT_TIMEOUT:
			return "request timed out"
		HTTPRequest.RESULT_NO_RESPONSE:
			return "no response from server"
		HTTPRequest.RESULT_CONNECTION_ERROR:
			return "connection error"
		_:
			return "network error %d" % res


func _fetch_public_lessons(list_host: VBoxContainer, attempt: int = 1) -> void:
	for c in list_host.get_children():
		c.queue_free()
	var loading_card := _card_shell(list_host)
	_panel_text(loading_card, "Loading available lessons from SYNTAXTILES..." if attempt == 1 else "Waking up SYNTAXTILES server... please wait a moment.")

	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 45.0
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if not is_instance_valid(list_host):
			return
		if res != HTTPRequest.RESULT_SUCCESS or code != 200:
			if attempt < 2 and (res != HTTPRequest.RESULT_SUCCESS or code == 0 or code == 502 or code == 503 or code == 504):
				_fetch_public_lessons(list_host, attempt + 1)
				return
			for c in list_host.get_children():
				c.queue_free()
			var err_card := _card_shell(list_host)
			_panel_text(err_card, "Could not reach SYNTAXTILES website (%s).\nTap Sync to retry, or tap Start Game to play the classic adventure!" % _http_failure_reason(res, code))
			return
		for c in list_host.get_children():
			c.queue_free()
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if not parsed is Array or parsed.is_empty():
			var empty_card := _card_shell(list_host)
			_panel_text(empty_card, "No public lessons uploaded on SYNTAXTILES yet.\nTeachers can publish public lessons at SYNTAXTILES Lesson Maker — tap Sync to refresh!")
			return
		for raw_item in parsed:
			if raw_item is Dictionary:
				_add_online_lesson_card(list_host, raw_item)
	)
	var err := http.request(CURATED.get_server_url() + "/api/lessons?scope=public")
	if err != OK:
		http.queue_free()
		for c in list_host.get_children(): c.queue_free()
		var fail_card := _card_shell(list_host)
		_panel_text(fail_card, "Network unavailable. Tap Start Game to play offline!")


func _fetch_unlock_lesson(code_str: String, pass_str: String, status_lbl: Label, attempt: int = 1) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 45.0
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if not is_instance_valid(status_lbl):
			return
		if res != HTTPRequest.RESULT_SUCCESS or (code != 200 and (code == 0 or code == 502 or code == 503 or code == 504)):
			if attempt < 2:
				status_lbl.text = "Waking up SYNTAXTILES server... please wait a moment."
				_fetch_unlock_lesson(code_str, pass_str, status_lbl, attempt + 1)
				return
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if res != HTTPRequest.RESULT_SUCCESS or code != 200 or not parsed is Dictionary:
			var detail := str(parsed.get("detail", "Invalid code or password.")) if parsed is Dictionary else "Could not reach SYNTAXTILES website (%s)." % _http_failure_reason(res, code)
			status_lbl.text = detail
			return
		if service:
			var imp: Dictionary = service.import_curated_lesson(parsed)
			if imp.ok:
				route_requested.emit(NAV.Route.LEVEL_MAP)
			else:
				status_lbl.text = str(imp.error)
	)
	var payload := JSON.stringify({"code": code_str, "password": pass_str})
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := http.request(CURATED.get_server_url() + "/api/lessons/unlock", headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		http.queue_free()
		status_lbl.text = "Could not connect to server."


func _teacher_mode() -> void:
	_title("Teacher Mode")
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var upper := Control.new()
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(upper)

	var site_url := CURATED.get_server_url()
	var box := _framed_box(_content)
	_panel_text(box, "Create, manage, and publish public or private lessons on the SYNTAXTILES Lesson Maker website. Students can sync public lessons or unlock private ones in Lessons Corner.")

	var url_label := Label.new()
	url_label.text = site_url
	url_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	url_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	url_label.add_theme_font_override("font", DEV_FONTS.current_body_font())
	url_label.add_theme_font_size_override("font_size", 12)
	url_label.add_theme_color_override("font_color", Color("006030"))
	box.add_child(url_label)

	var open_btn := _compact_action_btn("Open Lesson Maker Website ▶", Color("006030"), Color("ffffff"))
	open_btn.custom_minimum_size = Vector2(0, 46)
	open_btn.pressed.connect(func() -> void:
		SFX.play(self, "click")
		OS.shell_open(site_url)
	)
	box.add_child(open_btn)

	var copy_btn := _compact_action_btn("Copy Website Link", Color("f59e0b"), Color("2b1404"))
	copy_btn.custom_minimum_size = Vector2(0, 42)
	copy_btn.pressed.connect(func() -> void:
		SFX.play(self, "click")
		DisplayServer.clipboard_set(site_url)
		copy_btn.text = "✓ Link Copied!"
	)
	box.add_child(copy_btn)

	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower)

	var back := _button("Back", func() -> void: route_requested.emit(NAV.Route.WELCOME), "wood")
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size = Vector2(180, 48)


func _progress() -> void:
	_title("Progress & Badges")
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var upper := Control.new()
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(upper)
	var summary := _framed_box(_content)
	if not service or service.active().is_empty(): _panel_text(summary, "Choose an approved lesson to see progress.")
	else:
		var result: Dictionary = service.level_states()
		if not result.ok: _panel_text(summary, str(result.error))
		else:
			var completed := 0
			var stars := 0
			for state in result.data:
				if state.completed: completed += 1
				stars += int(state.stars)
			_panel_text(summary, "%s\nCompleted levels: %d / %d     Total stars: %d / %d" % [service.active().title, completed, result.data.size(), stars, result.data.size() * 3])
			var badge_result: Dictionary = service.badges()
			var badge_box := _framed_box(_content)
			if badge_result.ok: _badge_gallery(badge_box, badge_result.data)
			else: _panel_text(badge_box, str(badge_result.error))
			var rewards := _framed_box(_content)
			_panel_text(rewards, "EARNED STARS  •  %d" % stars)
			for i in range(result.data.size()):
				var state: Dictionary = result.data[i]
				if not state.completed: continue
				var row := HBoxContainer.new()
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				rewards.add_child(row)
				var icon := TextureRect.new()
				icon.texture = STAR
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(34, 34)
				row.add_child(icon)
				var label := Label.new()
				label.text = "Level %d  •  %d stars%s" % [i + 1, state.stars, "  •  Mastered" if state.mastered else ""]
				label.add_theme_font_override("font", DEV_FONTS.current_body_font())
				label.add_theme_color_override("font_color", Color("231910"))
				row.add_child(label)
	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower)
	var back := _button("Back to Map", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP), "wood")
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size = Vector2(200, 48)


func _badge_gallery(parent: Control, badges: Array) -> void:
	var earned := 0
	for badge in badges:
		if badge.earned: earned += 1
	_panel_text(parent, "EARNED BADGES  •  %d / %d" % [earned, badges.size()])
	var row := HBoxContainer.new()
	row.name = "BadgeGallery"
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	for badge in badges:
		var frame := PanelContainer.new()
		frame.name = str(badge.id)
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.add_theme_stylebox_override("panel", STYLE.parchment(4))
		row.add_child(frame)
		var column := VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_BEGIN
		column.add_theme_constant_override("separation", 3)
		frame.add_child(column)
		var image := TextureRect.new()
		image.name = "Icon"
		image.texture = load(str(badge.icon)) as Texture2D
		image.custom_minimum_size = Vector2(48, 48)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if not badge.earned: image.modulate = Color(0.40, 0.40, 0.40, 0.65)
		column.add_child(image)
		for value in [[str(badge.title), 10, 30], ["Earned" if badge.earned else "Locked", 10, 15]]:
			var label := Label.new()
			label.text = value[0]
			label.custom_minimum_size.y = value[2]
			label.add_theme_font_override("font", STYLE.body_font())
			label.add_theme_font_size_override("font_size", value[1])
			label.add_theme_color_override("font_color", Color("33190b"))
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.clip_text = true
			column.add_child(label)
	var detail_margin := MarginContainer.new()
	detail_margin.add_theme_constant_override("margin_left", 10)
	detail_margin.add_theme_constant_override("margin_right", 10)
	detail_margin.add_theme_constant_override("margin_bottom", 8)
	parent.add_child(detail_margin)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 3)
	detail_margin.add_child(details)
	for badge in badges:
		var detail := Label.new()
		detail.text = "%s: %s" % [str(badge.title), str(badge.description)]
		detail.add_theme_font_override("font", STYLE.body_font())
		detail.add_theme_font_size_override("font_size", 12)
		detail.add_theme_color_override("font_color", Color("33190b"))
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(detail)


func _framed_box(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(28, 20))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	return box


func _panel_text(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", DEV_FONTS.current_body_font())
	label.add_theme_color_override("font_color", Color("33190b"))
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("line_spacing", 4)
	parent.add_child(label)


func _settings() -> void:
	_title("Game Settings")
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var upper := Control.new()
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(upper)
	var plaque_wrap := VBoxContainer.new()
	plaque_wrap.add_theme_constant_override("separation", -14)
	_content.add_child(plaque_wrap)
	var banner_center := CenterContainer.new()
	banner_center.z_index = 2
	plaque_wrap.add_child(banner_center)
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(22, 7))
	banner_center.add_child(banner)
	var caption := Label.new()
	caption.text = "AUDIO & OPTIONS"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 15)
	caption.add_theme_color_override("font_color", Color("ffe7a0"))
	caption.add_theme_constant_override("outline_size", 4)
	caption.add_theme_color_override("font_outline_color", Color("2b1207"))
	banner.add_child(caption)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(24, 22))
	plaque_wrap.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	if service:
		var profile_row := HBoxContainer.new()
		profile_row.add_theme_constant_override("separation", 8)
		body.add_child(profile_row)
		var p_name := str(service.settings.get("player_name", ""))
		var p_gender := str(service.settings.get("player_gender", ""))
		var p_summary := "Player: %s (%s)" % [
			p_name if not p_name.is_empty() else "Not Set",
			"Girl" if p_gender == "female" else ("Boy" if p_gender == "male" else "Choose"),
		]
		var p_lbl := Label.new()
		p_lbl.text = "  " + p_summary
		p_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p_lbl.add_theme_font_override("font", DEV_FONTS.current_body_font())
		p_lbl.add_theme_font_size_override("font_size", 15)
		p_lbl.add_theme_color_override("font_color", Color("231910"))
		profile_row.add_child(p_lbl)
		_header_button(profile_row, "Edit", func() -> void: show_profile_dialog(func() -> void: present(current_route)), "gold", true)
		_toggle("Adventure Music", "music", body)
		_volume_slider("Music Volume", "music_volume", true, body)
		_toggle("Tile Snap SFX", "sound", body)
		_volume_slider("SFX Volume", "sound_volume", false, body)
		_toggle("Large Sentence Text", "large_text", body)
		_toggle("Reduced Tile Motion", "reduced_motion", body)
		var note := Label.new()
		note.text = "Music & sound effects are active."
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_override("font", DEV_FONTS.current_body_font())
		note.add_theme_color_override("font_color", Color("6e3b12"))
		note.add_theme_font_size_override("font_size", 13)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	if OS.is_debug_build():
		_add_dev_font_lab()
	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower)
	var save := _button("Save & Return", func() -> void:
		if not service: return
		var result: Dictionary = service.save_settings()
		if result.ok: route_requested.emit(NAV.Route.WELCOME)
		else: show_message("Unable to save", str(result.error)), "emerald")
	save.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	save.custom_minimum_size = Vector2(210, 50)


func _volume_slider(label: String, key: String, is_music: bool, parent: Control) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", STYLE.reasoning(false))
	frame.custom_minimum_size.y = 48
	parent.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	frame.add_child(row)
	var caption := Label.new()
	caption.text = "  " + label
	caption.custom_minimum_size.x = 112
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", DEV_FONTS.current_body_font())
	caption.add_theme_font_size_override("font_size", 14)
	caption.add_theme_color_override("font_color", Color("231910"))
	row.add_child(caption)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = clampf(float(service.settings.get(key, 0.8)), 0.0, 1.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var pct := Label.new()
	pct.text = "%d%% " % int(round(slider.value * 100.0))
	pct.custom_minimum_size.x = 44
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct.add_theme_font_override("font", STYLE.TITLE_FONT)
	pct.add_theme_font_size_override("font_size", 12)
	pct.add_theme_color_override("font_color", Color("3b1d0b"))
	row.add_child(pct)
	slider.value_changed.connect(func(v: float) -> void:
		service.settings[key] = v
		pct.text = "%d%% " % int(round(v * 100.0))
		if is_music:
			MUSIC.set_volume(self, v)
		else:
			Engine.set_meta("syntaxtiles_sound_volume", v))
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed and not is_music:
			SFX.play(self, "click", 0.05))


func _toggle(label: String, key: String, parent: Control) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", STYLE.reasoning(false))
	frame.custom_minimum_size.y = 50
	parent.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	frame.add_child(row)
	var caption := Label.new()
	caption.text = "  " + label
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", DEV_FONTS.current_body_font())
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", Color("231910"))
	row.add_child(caption)
	var button := Button.new()
	button.text = "ON" if service.settings[key] else "OFF"
	button.custom_minimum_size = Vector2(56, 44)
	for col_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(col_key, Color("fff6dc"))
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, STYLE.toggle(service.settings[key]))
	row.add_child(button)
	button.pressed.connect(func() -> void:
		service.settings[key] = not service.settings[key]
		if key == "sound":
			Engine.set_meta("syntaxtiles_sfx_enabled", bool(service.settings[key]))
		elif key == "music":
			MUSIC.set_enabled(self, bool(service.settings[key]))
		SFX.play(self, "click", 0.05)
		button.text = "ON" if service.settings[key] else "OFF"
		for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, STYLE.toggle(service.settings[key])))


func _update_map_hud_bounds() -> void:
	if not is_instance_valid(_page):
		return
	var map_layer: Control = _page.get_node_or_null("MapLayer")
	if not is_instance_valid(map_layer):
		return
	var view_w := size.x if size.x > 1.0 else get_viewport_rect().size.x
	var hud_pad := 12.0 if view_w <= 480.0 else maxf(16.0, (view_w - 460.0) * 0.5)
	var top_bar: Control = map_layer.get_node_or_null("MapTopBar")
	if is_instance_valid(top_bar):
		top_bar.offset_left = hud_pad
		top_bar.offset_right = -hud_pad
	var bottom_row: Control = map_layer.get_node_or_null("MapBottomRow")
	if is_instance_valid(bottom_row):
		bottom_row.offset_left = hud_pad
		bottom_row.offset_right = -hud_pad


func _build_map(parent: Control) -> void:
	var active_lesson: Dictionary = service.active() if service else {}
	var states: Array = []
	var header_title := "Emerald Meadows • 30 Levels"
	if not active_lesson.is_empty():
		header_title = active_lesson.title
		var result: Dictionary = service.level_states()
		if result.ok:
			states = result.data
		else:
			header_title = str(result.error)

	# Full-screen Adventure Map underneath floating top/bottom HUD controls
	_map = MAP.instantiate()
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_map)
	_map.setup(active_lesson, states, service.settings if service else {})
	_map.level_selected.connect(_preview_level)

	# Floating top wooden header bar
	var top_frame := PanelContainer.new()
	top_frame.name = "MapTopBar"
	top_frame.anchor_left = 0.0
	top_frame.anchor_right = 1.0
	top_frame.anchor_top = 0.0
	top_frame.anchor_bottom = 0.0
	top_frame.offset_left = 12.0
	top_frame.offset_right = -12.0
	top_frame.offset_top = 10.0
	top_frame.offset_bottom = 66.0
	top_frame.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 10, 6))
	parent.add_child(top_frame)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	top_frame.add_child(header)
	var back = BUTTON.instantiate()
	back.label = "Home"
	back.custom_minimum_size = Vector2(96, 44)
	_apply_svg_skin(back, "parchment")
	back.get_node("Label").add_theme_color_override("font_color", Color("33190b"))
	back.get_node("Label").add_theme_constant_override("outline_size", 0)
	back.get_node("Label").add_theme_font_size_override("font_size", 14)
	back.pressed.connect(func() -> void: route_requested.emit(NAV.Route.WELCOME))
	header.add_child(back)
	var label := Label.new()
	label.text = header_title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = 42
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("ffe7a0"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("2b1207"))
	header.add_child(label)

	# Floating bottom bar (kept as direct last child of _map.get_parent() for Phase06Test)
	var row := HBoxContainer.new()
	row.name = "MapBottomRow"
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 12.0
	row.offset_right = -12.0
	row.offset_top = -60.0
	row.offset_bottom = -10.0
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	for item in [["Lessons", NAV.Route.LESSONS], ["Progress", NAV.Route.PROGRESS]]:
		var button = BUTTON.instantiate()
		button.label = item[0]
		button.custom_minimum_size = Vector2(0, 48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_svg_skin(button, "wood")
		button.get_node("Label").add_theme_color_override("font_color", Color("ffe7a0"))
		button.get_node("Label").add_theme_color_override("font_outline_color", Color("2b1207"))
		button.get_node("Label").add_theme_constant_override("outline_size", 4)
		button.pressed.connect(func() -> void: route_requested.emit(item[1]))
		row.add_child(button)


func _preview_level(id: String) -> void:
	if id.begins_with("upcoming-"):
		var num := id.trim_prefix("upcoming-")
		var target_idx := maxi(0, int(num) - 1)
		if not service or service.active().is_empty():
			show_message(
				"Level %s" % num,
				"No approved lesson is active yet. You can walk your character here to preview the path.",
				"Walk Here",
				func() -> void:
					if service:
						service.set_last_map_level_index(target_idx)
					if is_instance_valid(_map):
						_map.walk_to_level(target_idx)
			)
		else:
			show_message("Level %s Coming Soon" % num, "This level does not have a sentence yet.")
		return
	var choice: Dictionary = service.playable(id)
	if not choice.ok:
		show_message("Level Locked", "Complete the previous level to unlock this level.")
		return
	var states: Array = service.level_states().data
	for i in range(states.size()):
		if states[i].level_id == id:
			var level_idx := i
			show_message(
				"Level %d" % (i + 1),
				"Best: %d points • %d stars\n%s" % [states[i].best_points, states[i].stars, "Replay this level?" if states[i].completed else "Ready to play?"],
				"Play",
				func() -> void:
					if service:
						service.set_last_map_level_index(level_idx)
					if is_instance_valid(_map) and DisplayServer.get_name() != "headless":
						_map.walk_to_level(level_idx, func() -> void: play_requested.emit(id))
					else:
						play_requested.emit(id)
			)
			return


func show_profile_dialog(on_saved: Callable = Callable()) -> void:
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = CanvasLayer.new()
	_modal.layer = 125
	add_child(_modal)
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.theme = theme
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var modal_wrap := VBoxContainer.new()
	modal_wrap.add_theme_constant_override("separation", -14)
	center.add_child(modal_wrap)
	var head_center := CenterContainer.new()
	head_center.z_index = 2
	modal_wrap.add_child(head_center)
	var head_sign := PanelContainer.new()
	head_sign.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(24, 8))
	head_center.add_child(head_sign)
	var heading := Label.new()
	heading.text = "CHOOSE ADVENTURER"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 15)
	heading.add_theme_color_override("font_color", Color("ffe7a0"))
	heading.add_theme_constant_override("outline_size", 4)
	heading.add_theme_color_override("font_outline_color", Color("2b1207"))
	head_sign.add_child(heading)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(26, 22))
	panel.custom_minimum_size = Vector2(310, 320)
	modal_wrap.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var current_gender := str(service.settings.get("player_gender", "male")) if service else "male"
	if current_gender != "female":
		current_gender = "male"
	var selected := {"gender": current_gender}

	var preview_center := CenterContainer.new()
	preview_center.custom_minimum_size = Vector2(0, 104)
	box.add_child(preview_center)
	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(96, 96)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color("f6e7c5")
	frame_style.border_color = Color("8c5523")
	frame_style.set_border_width_all(4)
	frame_style.set_corner_radius_all(20)
	frame_style.set_content_margin_all(6)
	icon_frame.add_theme_stylebox_override("panel", frame_style)
	preview_center.add_child(icon_frame)
	var icon_preview := TextureRect.new()
	icon_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon_preview.texture = FEMALE_ICON if current_gender == "female" else MALE_ICON
	icon_frame.add_child(icon_preview)

	var name_input := LineEdit.new()
	name_input.name = "PlayerNameInput"
	name_input.placeholder_text = "Enter your name..."
	name_input.text = str(service.settings.get("player_name", "")) if service else ""
	name_input.max_length = 20
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.custom_minimum_size = Vector2(0, 44)
	name_input.add_theme_font_override("font", DEV_FONTS.current_body_font())
	name_input.add_theme_font_size_override("font_size", 16)
	name_input.add_theme_color_override("font_color", Color("261005"))
	name_input.add_theme_color_override("font_placeholder_color", Color("7a5330"))
	name_input.add_theme_stylebox_override("normal", STYLE.parchment(10))
	name_input.add_theme_stylebox_override("focus", STYLE.parchment(10))
	box.add_child(name_input)

	var gender_row := HBoxContainer.new()
	gender_row.add_theme_constant_override("separation", 8)
	box.add_child(gender_row)

	var boy_btn := BUTTON.instantiate()
	boy_btn.label = "Boy"
	boy_btn.custom_minimum_size = Vector2(0, 44)
	boy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gender_row.add_child(boy_btn)

	var girl_btn := BUTTON.instantiate()
	girl_btn.label = "Girl"
	girl_btn.custom_minimum_size = Vector2(0, 44)
	girl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gender_row.add_child(girl_btn)

	var refresh_gender := func() -> void:
		var is_male: bool = selected.gender == "male"
		_apply_svg_skin(boy_btn, "emerald" if is_male else "parchment")
		_apply_svg_skin(girl_btn, "emerald" if not is_male else "parchment")
		icon_preview.texture = MALE_ICON if is_male else FEMALE_ICON
	refresh_gender.call()

	boy_btn.pressed.connect(func() -> void:
		selected.gender = "male"
		refresh_gender.call())
	girl_btn.pressed.connect(func() -> void:
		selected.gender = "female"
		refresh_gender.call())

	var save_btn := BUTTON.instantiate()
	save_btn.label = "Start Adventure"
	save_btn.custom_minimum_size = Vector2(0, 48)
	_apply_svg_skin(save_btn, "emerald")
	save_btn.pressed.connect(func() -> void:
		if service:
			service.set_player_profile(name_input.text, selected.gender)
		close_modal()
		if on_saved.is_valid():
			on_saved.call())
	box.add_child(save_btn)


func show_message(title: String, message: String, action: String = "OK", callback: Callable = Callable()) -> void:
	if is_instance_valid(_modal): _modal.queue_free()
	_modal = CanvasLayer.new()
	_modal.layer = 120
	add_child(_modal)
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.theme = theme
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var modal_wrap := VBoxContainer.new()
	modal_wrap.add_theme_constant_override("separation", -14)
	center.add_child(modal_wrap)
	var head_center := CenterContainer.new()
	head_center.z_index = 2
	modal_wrap.add_child(head_center)
	var head_sign := PanelContainer.new()
	head_sign.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(24, 8))
	head_center.add_child(head_sign)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 15)
	heading.add_theme_color_override("font_color", Color("ffe7a0"))
	heading.add_theme_constant_override("outline_size", 4)
	heading.add_theme_color_override("font_outline_color", Color("2b1207"))
	head_sign.add_child(heading)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(28, 24))
	panel.custom_minimum_size = Vector2(300, 230)
	modal_wrap.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var body := Label.new()
	body.text = message
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_override("font", DEV_FONTS.current_body_font())
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_constant_override("line_spacing", 4)
	body.add_theme_color_override("font_color", Color("33190b"))
	box.add_child(body)
	var confirm = BUTTON.instantiate()
	confirm.label = action
	confirm.custom_minimum_size = Vector2(0, 48)
	_apply_svg_skin(confirm, "emerald")
	confirm.get_node("Label").add_theme_color_override("font_color", Color("fff9e6"))
	confirm.get_node("Label").add_theme_color_override("font_outline_color", Color("0b3b1e"))
	confirm.get_node("Label").add_theme_constant_override("outline_size", 4)
	confirm.pressed.connect(func() -> void:
		close_modal()
		if callback.is_valid(): callback.call())
	box.add_child(confirm)
	if callback.is_valid():
		var cancel = BUTTON.instantiate()
		cancel.label = "Cancel"
		cancel.custom_minimum_size = Vector2(0, 44)
		_apply_svg_skin(cancel, "wood")
		cancel.get_node("Label").add_theme_color_override("font_color", Color("ffe7a0"))
		cancel.get_node("Label").add_theme_color_override("font_outline_color", Color("2b1207"))
		cancel.get_node("Label").add_theme_constant_override("outline_size", 4)
		cancel.pressed.connect(close_modal)
		box.add_child(cancel)


func close_modal() -> bool:
	if not is_instance_valid(_modal): return false
	_modal.queue_free()
	_modal = null
	return true


func close_splash() -> bool:
	var closed := false
	var splash_was_open := is_instance_valid(_splash)
	if is_instance_valid(_loading):
		_loading.dismiss()
		_loading = null
		closed = true
	if is_instance_valid(_splash):
		_splash.queue_free()
		_splash = null
		closed = true
	if splash_was_open and DisplayServer.get_name() != "headless" and service and not service.has_player_profile():
		call_deferred("show_profile_dialog")
	return closed


func show_loading(duration: float = 1.8, messages: Array[String] = [], on_done: Callable = Callable()) -> CanvasLayer:
	if is_instance_valid(_loading):
		_loading.dismiss()
		_loading = null
	_loading = LOADING.instantiate()
	add_child(_loading)
	_loading.finished.connect(func() -> void:
		_loading = null
		if on_done.is_valid():
			on_done.call())
	_loading.start(duration, messages)
	return _loading


func _show_splash() -> void:
	_splash = SPLASH.instantiate()
	add_child(_splash)
	var splash_bg: Control = _splash.get_node_or_null("Background")
	if is_instance_valid(splash_bg):
		splash_bg.theme = theme
	var splash_logo: Control = _splash.get_node_or_null("Background/Content/Logo")
	if is_instance_valid(splash_logo):
		IDLE_MOTION.attach_logo(splash_logo)
	var splash_continue: TextureButton = _splash.get_node("Background/Content/Continue")
	_apply_svg_skin(splash_continue, "emerald")
	splash_continue.pressed.connect(close_splash)


func _apply_svg_skin(button: TextureButton, variant: String = "emerald") -> void:
	STYLE.style_texture_button(button, variant)


func _button_in(parent: Control, label: String, callback: Callable, variant: String = "emerald") -> TextureButton:
	var button = BUTTON.instantiate()
	button.label = label
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_svg_skin(button, variant)
	button.get_node("Label").add_theme_font_size_override("font_size", 16)
	button.pressed.connect(func() -> void:
		SFX.play(self, "click", 0.06)
		callback.call())
	parent.add_child(button)
	return button


func _button(label: String, callback: Callable, variant: String = "emerald") -> TextureButton:
	return _button_in(_content, label, callback, variant)


func _title(value: String) -> void:
	var holder := CenterContainer.new()
	holder.custom_minimum_size.y = 54
	_content.add_child(holder)
	var banner := PanelContainer.new()
	banner.custom_minimum_size = Vector2(240, 46)
	banner.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(26, 9))
	holder.add_child(banner)
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("ffe7a0"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("2b1207"))
	banner.add_child(label)


func _add_dev_font_lab() -> void:
	var fonts: Array[Dictionary] = DEV_FONTS.discover()
	if fonts.is_empty():
		return
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", -14)
	_content.add_child(wrap)
	var head_center := CenterContainer.new()
	head_center.z_index = 2
	wrap.add_child(head_center)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(18, 6))
	head_center.add_child(head)
	var head_lbl := Label.new()
	head_lbl.text = "DEV TOOLS • NOT IN RELEASE"
	head_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head_lbl.add_theme_font_size_override("font_size", 11)
	head_lbl.add_theme_color_override("font_color", Color("ffe7a0"))
	head_lbl.add_theme_constant_override("outline_size", 4)
	head_lbl.add_theme_color_override("font_outline_color", Color("2b1207"))
	head.add_child(head_lbl)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(24, 20))
	wrap.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var picker := OptionButton.new()
	picker.name = "DevFontPicker"
	picker.custom_minimum_size = Vector2(0, 44)
	picker.add_theme_font_size_override("font_size", 13)
	for col_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		picker.add_theme_color_override(col_key, Color("261005"))
	picker.add_theme_stylebox_override("normal", STYLE.svg_button("parchment", "normal"))
	picker.add_theme_stylebox_override("hover", STYLE.svg_button("parchment", "hover"))
	picker.add_theme_stylebox_override("pressed", STYLE.svg_button("parchment", "pressed"))
	picker.add_theme_stylebox_override("focus", STYLE.svg_button("parchment", "hover"))
	var popup := picker.get_popup()
	popup.add_theme_stylebox_override("panel", STYLE.parchment(8))
	popup.add_theme_color_override("font_color", Color("261005"))
	popup.add_theme_color_override("font_hover_color", Color("fff6dc"))
	var active_name: String = DEV_FONTS.current_font_name()
	var selected_idx := 0
	for i in range(fonts.size()):
		var fname := str(fonts[i].name)
		picker.add_item(fname, i)
		if fname == active_name:
			selected_idx = i
	picker.select(selected_idx)
	box.add_child(picker)
	var preview := Label.new()
	preview.text = WELCOME_TEXT
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.add_theme_font_override("font", DEV_FONTS.current_body_font())
	preview.add_theme_font_size_override("font_size", 15)
	preview.add_theme_constant_override("line_spacing", 4)
	preview.add_theme_color_override("font_color", Color("33190b"))
	box.add_child(preview)
	var hint := Label.new()
	hint.text = "Drop any .ttf/.otf into res/ to test it here."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_override("font", DEV_FONTS.current_body_font())
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("6e3b12"))
	box.add_child(hint)
	picker.item_selected.connect(func(index: int) -> void:
		if index >= 0 and index < fonts.size():
			DEV_FONTS.select_entry(fonts[index])
			var new_font: Font = DEV_FONTS.current_body_font()
			preview.add_theme_font_override("font", new_font)
			hint.add_theme_font_override("font", new_font))


func _text(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", DEV_FONTS.current_body_font())
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("231910"))
	_content.add_child(label)
