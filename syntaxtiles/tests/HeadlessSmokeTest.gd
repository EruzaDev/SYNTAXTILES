extends SceneTree

const MAIN_SCENE := preload("res://src/bootstrap/Main.tscn")
const NavigationStateScript := preload("res://src/core/navigation/NavigationState.gd")


func _init() -> void:
	var failures: Array[String] = []
	var navigation = NavigationStateScript.new()

	_expect(navigation.current_route == NavigationStateScript.Route.WELCOME, "Navigation begins at Welcome.", failures)
	_expect(navigation.navigate(NavigationStateScript.Route.HOW_TO_PLAY), "Known navigation route is accepted.", failures)
	_expect(navigation.current_route == NavigationStateScript.Route.HOW_TO_PLAY, "Navigation stores the requested route.", failures)
	_expect(not navigation.navigate(-1), "Unknown navigation route is rejected.", failures)

	var application := MAIN_SCENE.instantiate()
	_expect(application is Node, "Boot scene instantiates.", failures)
	root.add_child(application)
	_expect(application.get_node_or_null("ScreenRouter") is Control, "Boot scene includes the screen router.", failures)

	if failures.is_empty():
		print("SMOKE PASS: navigation and boot scene verified.")
		quit(0)
		return

	for failure in failures:
		push_error("SMOKE FAIL: %s" % failure)
	quit(1)


func _expect(condition: bool, description: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(description)
