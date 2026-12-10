extends Node

## Composes the application shell. Gameplay services are deliberately not
## initialized here until their modules exist and a lesson has been published.

const NavigationStateScript := preload("res://src/core/navigation/NavigationState.gd")
const DevelopmentPreview := preload("res://tools/preview/Stage1Preview.tscn")

@onready var screen_router: Control = $ScreenRouter

var navigation_state = NavigationStateScript.new()
var _development_preview: Node


func _ready() -> void:
	screen_router.route_requested.connect(_on_route_requested)
	screen_router.development_preview_requested.connect(_open_development_preview)
	screen_router.present(navigation_state.current_route)


func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(_development_preview): return
	if event.is_action_pressed("ui_cancel") and navigation_state.current_route != NavigationStateScript.Route.WELCOME:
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


func _close_development_preview() -> void:
	if is_instance_valid(_development_preview): _development_preview.queue_free()
	_development_preview = null
	screen_router.visible = true
