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
const BACKGROUND = preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const LOGO = preload("res://assets/branding/glossy_syntaxtiles_puzzle_logo.png")
const BOARD = preload("res://assets/boards/board.png")
const STAR = preload("res://assets/rewards/star_yellow1.png")
const WELCOME_TEXT := "Master sentence construction by dissecting clauses, syntactic components, and sentence structures—and prove your grammar skills through interactive justifications."

var service
var current_route := NAV.Route.WELCOME
var start_game_button: TextureButton
var _content: VBoxContainer
var _page: Control
var _modal: CanvasLayer
var _splash: CanvasLayer
var _map


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = BACKGROUND
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	present(NAV.Route.WELCOME)
	_show_splash()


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
	if service and service.development: _title("DEVELOPMENT • UNAPPROVED")
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 150
	_content.add_child(logo)
	_title("Build. Analyze. Justify.")
	_text(WELCOME_TEXT)
	if service and not service.error.is_empty(): _text(service.error)
	start_game_button = _button("Start Game", func() -> void: play_requested.emit(""))
	_button("How to Play", func() -> void: route_requested.emit(NAV.Route.HOW_TO_PLAY))
	_button("Adventure Map", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP))
	_button("Choose Lesson", func() -> void: route_requested.emit(NAV.Route.LESSONS))
	_button("Progress & Badges", func() -> void: route_requested.emit(NAV.Route.PROGRESS))
	_button("Settings", func() -> void: route_requested.emit(NAV.Route.SETTINGS))
	_button("Teacher Mode", func() -> void: route_requested.emit(NAV.Route.TEACHER_MODE))
	if OS.is_debug_build():
		var preview := _button("Development Preview (Stages 1–3)", func() -> void: development_preview_requested.emit())
		preview.name = "DevelopmentPreview"
		_button("Explore Student Mode (draft)", func() -> void: development_student_requested.emit())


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
	if not service or service.active().is_empty(): _text("Choose an approved lesson to see progress.")
	else:
		var result: Dictionary = service.level_states()
		if not result.ok: _text(str(result.error))
		else:
			var completed := 0
			var stars := 0
			for state in result.data:
				if state.completed: completed += 1
				stars += int(state.stars)
			_text("%s\nCompleted levels: %d / %d\nTotal stars: %d / %d" % [service.active().title, completed, result.data.size(), stars, result.data.size() * 3])
			_text("Earned rewards: %d star%s" % [stars, "" if stars == 1 else "s"])
			for i in range(result.data.size()):
				var state: Dictionary = result.data[i]
				if not state.completed: continue
				var row := HBoxContainer.new()
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				_content.add_child(row)
				var icon := TextureRect.new()
				icon.texture = STAR
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(34, 34)
				row.add_child(icon)
				var label := Label.new()
				label.text = "Level %d  •  %d stars%s" % [i + 1, state.stars, "  •  Mastered" if state.mastered else ""]
				label.add_theme_constant_override("outline_size", 4)
				row.add_child(label)
	_button("Back to Map", func() -> void: route_requested.emit(NAV.Route.LEVEL_MAP))


func _settings() -> void:
	_title("Game Settings")
	if service:
		_toggle("Adventure Music", "music")
		_toggle("Tile Sound", "sound")
		_toggle("Large Sentence Text", "large_text")
		_toggle("Reduced Tile Motion", "reduced_motion")
		_text("No approved audio files are supplied yet.")
	_button("Save & Return", func() -> void:
		if not service: return
		var result: Dictionary = service.save_settings()
		if result.ok: route_requested.emit(NAV.Route.WELCOME)
		else: show_message("Unable to save", str(result.error)))


func _toggle(label: String, key: String) -> void:
	var button = _button(label + (": ON" if service.settings[key] else ": OFF"), func() -> void: pass)
	button.pressed.connect(func() -> void:
		service.settings[key] = not service.settings[key]
		button.label = label + (": ON" if service.settings[key] else ": OFF"))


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
	var panel := NinePatchRect.new()
	panel.texture = BOARD
	panel.custom_minimum_size = Vector2(300, 300)
	for side in ["patch_margin_left", "patch_margin_right", "patch_margin_top", "patch_margin_bottom"]: panel.set(side, 35)
	center.add_child(panel)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["margin_left", "margin_right"]: inset.add_theme_constant_override(edge, 48)
	for edge in ["margin_top", "margin_bottom"]: inset.add_theme_constant_override(edge, 58)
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
	if not is_instance_valid(_splash): return false
	_splash.queue_free()
	_splash = null
	return true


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
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("231910"))
	_content.add_child(label)


func _text(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("231910"))
	_content.add_child(label)
