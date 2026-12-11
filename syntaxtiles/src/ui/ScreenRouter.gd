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
const BACKGROUND = preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const LOGO = preload("res://assets/branding/glossy_syntaxtiles_puzzle_logo.png")
const BOARD = preload("res://assets/boards/board.png")
const STAR = preload("res://assets/rewards/star_yellow1.png")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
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
	_background = ANIMATED_BG.instantiate()
	_background.name = "AnimatedBackground"
	add_child(_background)
	present(NAV.Route.WELCOME)
	_show_splash()
	show_loading(1.8)


func setup(value) -> void:
	service = value


func present(route: int) -> void:
	current_route = route
	if is_instance_valid(_page):
		remove_child(_page)
		_page.queue_free()
	_page = PAGE.instantiate()
	add_child(_page)
	if is_inside_tree() and not Engine.get_meta("syntaxtiles_reduced_motion", false):
		_page.modulate.a = 0.0
		create_tween().tween_property(_page, "modulate:a", 1.0, 0.18)
	var vertical: VBoxContainer = _page.get_node("Vertical")
	var scroll: ScrollContainer = _page.get_node("Vertical/Scroll")
	_content = _page.get_node("Vertical/Scroll/Content")
	if route == NAV.Route.LEVEL_MAP:
		scroll.visible = false
		_build_map(vertical)
		return
	match route:
		NAV.Route.WELCOME: _welcome()
		NAV.Route.HOW_TO_PLAY: _tutorial()
		NAV.Route.LESSONS: _lessons()
		NAV.Route.PROGRESS: _progress()
		NAV.Route.SETTINGS: _settings()
		NAV.Route.TEACHER_MODE:
			_title("Teacher Mode")
			_text("Teacher editing is not available yet.")
			_button("Back", func() -> void: route_requested.emit(NAV.Route.WELCOME))
		_: _welcome()


func _welcome() -> void:
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	_content.add_child(header)
	_header_button(header, "Teacher Mode", func() -> void: route_requested.emit(NAV.Route.TEACHER_MODE))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_header_button(header, "Settings", func() -> void: route_requested.emit(NAV.Route.SETTINGS))
	if service and service.development:
		var badge := Label.new()
		badge.text = "DEVELOPMENT • NOT APPROVED"
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_constant_override("outline_size", 4)
		_content.add_child(badge)
	var upper_space := Control.new()
	upper_space.custom_minimum_size.y = 8
	upper_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(upper_space)
	var floats := HBoxContainer.new()
	floats.alignment = BoxContainer.ALIGNMENT_CENTER
	floats.add_theme_constant_override("separation", 42)
	_content.add_child(floats)
	for item in [["welcome_subject_blank.png", "S", "1e40af"], ["welcome_verb_blank.png", "V", "a16207"], ["welcome_object_blank.png", "O", "6b21a8"]]:
		var tile := TextureRect.new()
		tile.texture = load("res://assets/branding/" + item[0])
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.custom_minimum_size = Vector2(48, 48)
		floats.add_child(tile)
		var letter := Label.new()
		letter.text = item[1]
		letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 17)
		letter.add_theme_color_override("font_color", Color(item[2]))
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(letter)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 100
	_content.add_child(logo)
	var tagline := Label.new()
	tagline.text = "Build. Analyze. Justify."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 15)
	tagline.add_theme_constant_override("outline_size", 4)
	_content.add_child(tagline)
	var lower_space := Control.new()
	lower_space.custom_minimum_size.y = 8
	lower_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower_space)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", STYLE.wood(3))
	_content.add_child(frame)
	var inset := PanelContainer.new()
	inset.add_theme_stylebox_override("panel", STYLE.parchment(9))
	frame.add_child(inset)
	var description := Label.new()
	description.text = WELCOME_TEXT
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", Color("231910"))
	inset.add_child(description)
	if service and not service.error.is_empty(): _text(service.error)
	start_game_button = _button("Start Game", func() -> void: play_requested.emit(""))
	start_game_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_game_button.custom_minimum_size.x = 200
	var how := _button("How to Play", func() -> void: route_requested.emit(NAV.Route.HOW_TO_PLAY))
	how.texture_normal = CREAM
	how.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	how.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	how.custom_minimum_size.x = 180
	how.get_node("Label").add_theme_color_override("font_color", Color("231910"))
	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 4)
	_content.add_child(navigation)
	_header_button(navigation, "Map", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP))
	_header_button(navigation, "Lessons", func() -> void: route_requested.emit(NAV.Route.LESSONS))
	_header_button(navigation, "Progress", func() -> void: route_requested.emit(NAV.Route.PROGRESS))
	if OS.is_debug_build():
		var preview := _button("Development Preview (Stages 1–3)", func() -> void: development_preview_requested.emit())
		preview.name = "DevelopmentPreview"
		_button("Explore Student Mode (draft)", func() -> void: development_student_requested.emit())


func _header_button(parent: Control, label: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 42
	button.add_theme_font_size_override("font_size", 13)
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, STYLE.wood_pill())
	button.pressed.connect(callback)
	parent.add_child(button)


func _tutorial() -> void:
	_title("How to Play")
	var tutorial = TUTORIAL.instantiate()
	_content.add_child(tutorial)
	_button("Choose a Level", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP))
	_button("Back", func() -> void: route_requested.emit(NAV.Route.WELCOME))


func _lessons() -> void:
	_title("Choose a Lesson")
	if not service or service.lessons.is_empty(): _text("No approved lessons are available yet.")
	else:
		for lesson in service.lessons:
			var name: String = lesson.title
			if lesson.lesson_id == service.settings.active_lesson_id: name += " • Active"
			_button(name, func() -> void:
				var result: Dictionary = service.select_lesson(lesson.lesson_id)
				if result.ok: route_requested.emit(NAV.Route.LEVEL_MAP)
				else: show_message("Unable to save", str(result.error)))
	_button("Back", func() -> void: route_requested.emit(NAV.Route.WELCOME))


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
				label.add_theme_color_override("font_color", Color("231910"))
				row.add_child(label)
	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower)
	var back := _button("Back to Map", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 180


func _framed_box(parent: Control) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", STYLE.wood(5))
	parent.add_child(frame)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.parchment(12))
	frame.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	return box


func _panel_text(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("231910"))
	label.add_theme_font_size_override("font_size", 15)
	parent.add_child(label)


func _settings() -> void:
	_title("Game Settings")
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var upper := Control.new()
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(upper)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", STYLE.wood(5))
	_content.add_child(frame)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.parchment(10))
	frame.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	panel.add_child(body)
	var banner := TextureRect.new()
	banner.texture = RIBBON
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.custom_minimum_size.y = 34
	body.add_child(banner)
	var caption := Label.new()
	caption.text = "AUDIO & OPTIONS"
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 15)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(caption)
	if service:
		_toggle("Adventure Music", "music", body)
		_toggle("Tile Snap SFX", "sound", body)
		_toggle("Large Sentence Text", "large_text", body)
		_toggle("Reduced Tile Motion", "reduced_motion", body)
		var note := Label.new()
		note.text = "Audio awaits approved files."
		note.add_theme_color_override("font_color", Color("6e4423"))
		note.add_theme_font_size_override("font_size", 12)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(lower)
	var save := _button("Save & Return", func() -> void:
		if not service: return
		var result: Dictionary = service.save_settings()
		if result.ok: route_requested.emit(NAV.Route.WELCOME)
		else: show_message("Unable to save", str(result.error)))
	save.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	save.custom_minimum_size.x = 180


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
	caption.add_theme_font_size_override("font_size", 14)
	caption.add_theme_color_override("font_color", Color("231910"))
	row.add_child(caption)
	var button := Button.new()
	button.text = "ON" if service.settings[key] else "OFF"
	button.custom_minimum_size = Vector2(52, 48)
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, STYLE.toggle(service.settings[key]))
	row.add_child(button)
	button.pressed.connect(func() -> void:
		service.settings[key] = not service.settings[key]
		button.text = "ON" if service.settings[key] else "OFF"
		for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, STYLE.toggle(service.settings[key])))


func _build_map(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	parent.add_child(header)
	var back = BUTTON.instantiate()
	back.label = "Home"
	back.custom_minimum_size = Vector2(90, 48)
	back.pressed.connect(func() -> void: route_requested.emit(NAV.Route.WELCOME))
	header.add_child(back)
	var label := Label.new()
	label.text = "Adventure Map"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = 42
	label.add_theme_font_size_override("font_size", 13)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_constant_override("outline_size", 4)
	header.add_child(label)
	if not service or service.active().is_empty():
		label.text = "No approved lesson available"
		var choose = BUTTON.instantiate()
		choose.label = "Choose Lesson"
		choose.pressed.connect(func() -> void: route_requested.emit(NAV.Route.LESSONS))
		parent.add_child(choose)
		return
	label.text = service.active().title
	var result: Dictionary = service.level_states()
	if not result.ok:
		label.text = str(result.error)
		return
	_map = MAP.instantiate()
	parent.add_child(_map)
	_map.setup(service.active(), result.data)
	_map.level_selected.connect(_preview_level)
	var row := HBoxContainer.new()
	parent.add_child(row)
	for item in [["Lessons", NAV.Route.LESSONS], ["Progress", NAV.Route.PROGRESS]]:
		var button = BUTTON.instantiate()
		button.label = item[0]
		button.custom_minimum_size = Vector2(0, 50)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: route_requested.emit(item[1]))
		row.add_child(button)


func _preview_level(id: String) -> void:
	var choice: Dictionary = service.playable(id)
	if not choice.ok:
		show_message("Level Locked", "Complete the previous level to unlock this level.")
		return
	var states: Array = service.level_states().data
	for i in range(states.size()):
		if states[i].level_id == id:
			show_message("Level %d" % (i + 1), "Best: %d points • %d stars\n%s" % [states[i].best_points, states[i].stars, "Replay this level?" if states[i].completed else "Ready to play?"], "Play", func() -> void: play_requested.emit(id))
			return


func show_message(title: String, message: String, action: String = "OK", callback: Callable = Callable()) -> void:
	if is_instance_valid(_modal): _modal.queue_free()
	_modal = CanvasLayer.new()
	_modal.layer = 120
	add_child(_modal)
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.75)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.wood(5))
	panel.custom_minimum_size = Vector2(300, 300)
	center.add_child(panel)
	var inset := PanelContainer.new()
	inset.add_theme_stylebox_override("panel", STYLE.parchment(18))
	panel.add_child(inset)
	var box := VBoxContainer.new()
	inset.add_child(box)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("006030"))
	box.add_child(heading)
	var body := Label.new()
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("font_color", Color("231910"))
	box.add_child(body)
	var confirm = BUTTON.instantiate()
	confirm.label = action
	confirm.custom_minimum_size = Vector2(0, 50)
	confirm.pressed.connect(func() -> void:
		close_modal()
		if callback.is_valid(): callback.call())
	box.add_child(confirm)
	if callback.is_valid():
		var cancel = BUTTON.instantiate()
		cancel.label = "Cancel"
		cancel.custom_minimum_size = Vector2(0, 45)
		cancel.pressed.connect(close_modal)
		box.add_child(cancel)


func close_modal() -> bool:
	if not is_instance_valid(_modal): return false
	_modal.queue_free()
	_modal = null
	return true


func close_splash() -> bool:
	var closed := false
	if is_instance_valid(_loading):
		_loading.dismiss()
		_loading = null
		closed = true
	if is_instance_valid(_splash):
		_splash.queue_free()
		_splash = null
		closed = true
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
	_splash.get_node("Background/Content/Continue").pressed.connect(close_splash)


func _button(label: String, callback: Callable) -> TextureButton:
	var button = BUTTON.instantiate()
	button.label = label
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.get_node("Label").add_theme_font_size_override("font_size", 16)
	button.pressed.connect(callback)
	_content.add_child(button)
	return button


func _title(value: String) -> void:
	var holder := CenterContainer.new()
	holder.custom_minimum_size.y = 65
	_content.add_child(holder)
	var banner := TextureRect.new()
	banner.texture = BOARD
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.custom_minimum_size = Vector2(260, 65)
	holder.add_child(banner)
	var label := Label.new()
	label.text = value
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 20
	label.offset_right = -20
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("231910"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(label)


func _text(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("231910"))
	_content.add_child(label)
