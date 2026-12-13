extends Node

## Composes the application shell. Gameplay services are deliberately not
## initialized here until their modules exist and a lesson has been published.

const NavigationStateScript := preload("res://src/core/navigation/NavigationState.gd")
const DevelopmentPreview := preload("res://tools/preview/Stage1Preview.tscn")
const StudentService := preload("res://src/application/StudentService.gd")
const GameplayBoard := preload("res://src/ui/gameplay/GameplayBoard.tscn")
const CuratedGameplayBoard := preload("res://src/ui/gameplay/CuratedGameplayBoard.gd")
const LoadingScreenScene := preload("res://src/ui/student/LoadingScreen.tscn")
const CloudTransitionScript := preload("res://src/ui/student/CloudTransition.gd")
const MUSIC := preload("res://src/ui/components/MusicPlayer.gd")

@onready var screen_router: Control = $ScreenRouter

var navigation_state = NavigationStateScript.new()
var _development_preview: Node
var student = StudentService.new()
var _gameplay: Control
var draft_storage_base := "user://business_letter_draft"


func _ready() -> void:
	_enforce_mobile_desktop_window()
	student.load_all()
	# Draft content is usable only in a debug build and isolated from real saves.
	if DisplayServer.get_name() != "headless":
		_activate_business_drafts(draft_storage_base)
	screen_router.setup(student)
	screen_router.route_requested.connect(_on_route_requested)
	screen_router.development_preview_requested.connect(_open_development_preview)
	screen_router.development_student_requested.connect(_open_development_student)
	screen_router.play_requested.connect(_start_level)
	screen_router.present(navigation_state.current_route)


func _activate_business_drafts(base: String) -> bool:
	if not OS.is_debug_build() or not student.lessons.is_empty() or not student.error.is_empty(): return false
	var draft_student = StudentService.new(base)
	draft_student.load_all()
	if not draft_student.error.is_empty() or not draft_student.enable_business_letter_drafts(): return false
	student = draft_student
	return true


func _enforce_mobile_desktop_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.get_name() not in ["Windows", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD", "macOS"]:
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, true)
	var target := Vector2i(390, 844)
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	if usable.size.x > 0 and usable.size.y > 0:
		var max_h := maxi(568, usable.size.y - 48)
		if target.y > max_h:
			var ratio := float(max_h) / float(target.y)
			target = Vector2i(int(round(float(target.x) * ratio)), max_h)
		DisplayServer.window_set_size(target)
		DisplayServer.window_set_min_size(target)
		DisplayServer.window_set_max_size(target)
		var centered := usable.position + (usable.size - target) / 2
		DisplayServer.window_set_position(centered)


func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(_development_preview) or is_instance_valid(_gameplay): return
	if event.is_action_pressed("ui_cancel"):
		if screen_router.close_splash() or screen_router.close_modal():
			get_viewport().set_input_as_handled()
		elif navigation_state.current_route != NavigationStateScript.Route.WELCOME:
			_on_route_requested(NavigationStateScript.Route.WELCOME)
			get_viewport().set_input_as_handled()


func _on_route_requested(route: int) -> void:
	if navigation_state.navigate(route):
		screen_router.present(navigation_state.current_route)


func _open_development_preview() -> void:
	if not OS.is_debug_build() or is_instance_valid(_development_preview): return
	screen_router.visible = false
	_development_preview = DevelopmentPreview.instantiate()
	_development_preview.exit_requested.connect(_close_development_preview)
	add_child(_development_preview)
	MUSIC.play_track(self, "gameplay")
	_show_transition_loading(_development_preview, ["Opening preview board...", "Arranging grammar tiles...", "Ready!"])


func _close_development_preview() -> void:
	if is_instance_valid(_development_preview): _development_preview.queue_free()
	_development_preview = null
	screen_router.visible = true
	MUSIC.play_track(self, "menu")


func _open_development_student() -> void:
	if not OS.is_debug_build(): return
	student = StudentService.new("user://student_demo")
	student.load_all()
	if student.enable_development_fixture(DisplayServer.get_name() != "headless"):
		screen_router.setup(student)
		_on_route_requested(NavigationStateScript.Route.WELCOME)


func _start_level(level_id: String) -> void:
	if is_instance_valid(_gameplay): return
	var choice: Dictionary = student.playable(level_id)
	if not choice.ok:
		screen_router.show_message("Unable to start", str(choice.error))
		return
	var launch_board := func() -> void:
		if is_instance_valid(_gameplay): return
		if student.is_active_curated():
			var states_res: Dictionary = student.level_states()
			var lvl_idx := 0
			if states_res.ok:
				for i in range(states_res.data.size()):
					if str(states_res.data[i].level_id) == str(choice.level_id):
						lvl_idx = i
						break
			_gameplay = CuratedGameplayBoard.new()
			_gameplay.exit_requested.connect(_close_gameplay)
			_gameplay.restart_requested.connect(_restart_level)
			add_child(_gameplay)
			var c_res: Dictionary = _gameplay.start_curated(student.active(), lvl_idx)
			if not c_res.ok:
				_gameplay.queue_free()
				_gameplay = null
				screen_router.show_message("Unable to start", str(c_res.error))
				return
			screen_router.visible = false
			MUSIC.play_track(self, "gameplay")
			return
		_gameplay = GameplayBoard.instantiate()
		_gameplay.storage_base = student.base
		_gameplay.exit_requested.connect(_close_gameplay)
		_gameplay.restart_requested.connect(_restart_level)
		add_child(_gameplay)
		var attempt_id := "round-" + Crypto.new().generate_random_bytes(16).hex_encode()
		var active_lesson: Dictionary = student.active()
		var allow_bundled_classic: bool = bool(student.development) or str(active_lesson.get("lesson_id", "")) == StudentService.BUSINESS_LESSON_ID or str(active_lesson.get("format", "")) == "syntaxtiles_classic_lesson"
		var result: Dictionary = _gameplay.start_lesson(active_lesson, choice.level_id, choice.exercise_id, attempt_id, allow_bundled_classic)
		if not result.ok:
			_gameplay.queue_free()
			_gameplay = null
			screen_router.show_message("Unable to start", str(result.error))
			return
		screen_router.visible = false
		MUSIC.play_track(self, "gameplay")
	if DisplayServer.get_name() == "headless":
		launch_board.call()
		return
	var cloud := CloudTransitionScript.new()
	add_child(cloud)
	cloud.play(launch_board)


func _show_transition_loading(host: Node, messages: Array[String]) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(host):
		return
	var loader := LoadingScreenScene.instantiate()
	host.add_child(loader)
	loader.start(0.65, messages)


func _restart_level(level_id: String) -> void:
	if is_instance_valid(_gameplay):
		remove_child(_gameplay)
		_gameplay.queue_free()
		_gameplay = null
	_start_level.call_deferred(level_id)


func _close_gameplay() -> void:
	if is_instance_valid(_gameplay): _gameplay.queue_free()
	_gameplay = null
	screen_router.visible = true
	_on_route_requested(NavigationStateScript.Route.LEVEL_MAP)
