extends Node

## Composes the application shell. Gameplay services are deliberately not
## initialized here until their modules exist and a lesson has been published.

const NavigationStateScript := preload("res://src/core/navigation/NavigationState.gd")

@onready var screen_router: Control = $ScreenRouter

var navigation_state = NavigationStateScript.new()


func _ready() -> void:
	screen_router.route_requested.connect(_on_route_requested)
	screen_router.present(navigation_state.current_route)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and navigation_state.current_route != NavigationStateScript.Route.WELCOME:
		_on_route_requested(NavigationStateScript.Route.WELCOME)
		get_viewport().set_input_as_handled()


func _on_route_requested(route: int) -> void:
	if navigation_state.navigate(route):
		screen_router.present(navigation_state.current_route)
