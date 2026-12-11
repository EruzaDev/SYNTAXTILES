class_name NavigationState
extends RefCounted

## Pure navigation state. Keeping this separate from Control nodes lets tests
## cover application routing without starting the visual shell.

enum Route {
	WELCOME,
	GAMEPLAY,
	HOW_TO_PLAY,
	TEACHER_MODE,
	LEVEL_MAP,
	LESSONS,
	PROGRESS,
	SETTINGS,
}

var current_route: int = Route.WELCOME


func navigate(route: int) -> bool:
	if route < Route.WELCOME or route > Route.SETTINGS:
		return false
	current_route = route
	return true
