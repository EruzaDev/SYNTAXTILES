class_name ScreenRouter
extends Control

## Presentation-only shell router. It intentionally does not own lessons,
## gameplay state, persistence, or teacher editing logic.

signal route_requested(route: int)
signal development_preview_requested

const NavigationStateScript := preload("res://src/core/navigation/NavigationState.gd")

@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel
@onready var status_label: Label = %StatusLabel
@onready var start_game_button: Button = %StartGameButton
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var teacher_mode_button: Button = %TeacherModeButton
@onready var level_map_button: Button = %LevelMapButton


func _ready() -> void:
	start_game_button.pressed.connect(_request_route.bind(NavigationStateScript.Route.GAMEPLAY))
	how_to_play_button.pressed.connect(_request_route.bind(NavigationStateScript.Route.HOW_TO_PLAY))
	teacher_mode_button.pressed.connect(_request_route.bind(NavigationStateScript.Route.TEACHER_MODE))
	level_map_button.pressed.connect(_request_route.bind(NavigationStateScript.Route.LEVEL_MAP))
	if OS.is_debug_build():
		var preview := Button.new()
		preview.name = "DevelopmentPreview"
		preview.text = "Development Preview (Stages 1–2)"
		preview.custom_minimum_size.y = 48
		preview.pressed.connect(func() -> void: development_preview_requested.emit())
		start_game_button.get_parent().add_child(preview)


func present(route: int) -> void:
	match route:
		NavigationStateScript.Route.WELCOME:
			title_label.text = "Welcome to SYNTAXTILES"
			body_label.text = "Master sentence construction by dissecting clauses, syntactic components, and sentence structures - and prove your grammar skills through interactive justifications."
			status_label.text = "Foundation shell ready. No lesson is published yet."
		NavigationStateScript.Route.GAMEPLAY:
			title_label.text = "Start Game"
			body_label.text = "The next milestone will load Stage 1 from the active published lesson."
			status_label.text = "Blocked until a reviewed development lesson is published."
		NavigationStateScript.Route.HOW_TO_PLAY:
			title_label.text = "How to Play"
			body_label.text = "Each exercise uses physical grammar tiles across clauses, components, and sentence structure, with a required authored justification after every stage."
			status_label.text = "Tutorial interaction is planned for the student gameplay milestone."
		NavigationStateScript.Route.TEACHER_MODE:
			title_label.text = "Teacher Mode"
			body_label.text = "Teacher tools will author and validate lessons locally. Grammar answer keys remain under researcher and adviser approval."
			status_label.text = "Teacher editing is intentionally outside Phase 00."
		NavigationStateScript.Route.LEVEL_MAP:
			title_label.text = "Adventure Map"
			body_label.text = "The map will render its winding path and level nodes from the active lesson, not from baked interaction data."
			status_label.text = "Map implementation is planned after the lesson repository."
		_:
			push_error("Unsupported navigation route: %s" % route)


func _request_route(route: int) -> void:
	route_requested.emit(route)
