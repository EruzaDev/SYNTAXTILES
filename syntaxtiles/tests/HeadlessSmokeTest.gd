extends SceneTree

const MAIN_SCENE := preload("res://src/bootstrap/Main.tscn")
const NavigationStateScript := preload("res://src/core/navigation/NavigationState.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	var navigation = NavigationStateScript.new()

	_expect(navigation.current_route == NavigationStateScript.Route.WELCOME, "Navigation begins at Welcome.", failures)
	_expect(navigation.navigate(NavigationStateScript.Route.HOW_TO_PLAY), "Known navigation route is accepted.", failures)
	_expect(navigation.current_route == NavigationStateScript.Route.HOW_TO_PLAY, "Navigation stores the requested route.", failures)
	_expect(not navigation.navigate(-1), "Unknown navigation route is rejected.", failures)

	await process_frame
	var application := MAIN_SCENE.instantiate()
	_expect(application is Node, "Boot scene instantiates.", failures)
	root.add_child(application)
	var router := application.get_node_or_null("ScreenRouter")
	_expect(router is Control, "Boot scene includes the screen router.", failures)
	var bg := router.get_node_or_null("AnimatedBackground") if router != null else null
	_expect(bg is Control and bg.has_method("get_elapsed"), "ScreenRouter mounts AnimatedMeadowBackground.", failures)
	if bg != null:
		var t0: float = bg.get_elapsed()
		bg._process(0.5)
		_expect(bg.get_elapsed() > t0, "AnimatedMeadowBackground advances loop time.", failures)
		Engine.set_meta("syntaxtiles_reduced_motion", true)
		var t1: float = bg.get_elapsed()
		bg._process(0.5)
		_expect(is_equal_approx(bg.get_elapsed(), t1), "AnimatedMeadowBackground respects reduced motion.", failures)
		Engine.set_meta("syntaxtiles_reduced_motion", false)
	_expect(router != null and is_instance_valid(router._splash), "ScreenRouter presents Splash on boot.", failures)
	if router != null and is_instance_valid(router._splash):
		var splash_bg: Node = router._splash.get_node_or_null("Background")
		var splash_content: Node = router._splash.get_node_or_null("Background/Content")
		var splash_backdrop: Node = router._splash.get_node_or_null("Background/Backdrop")
		_expect(splash_bg != null and splash_content != null and splash_backdrop != null and splash_content.get_index() > splash_backdrop.get_index(), "Splash content renders above AnimatedMeadowBackground backdrop.", failures)
	_expect(router != null and is_instance_valid(router._loading), "ScreenRouter presents LoadingScreen on boot.", failures)
	if router != null and is_instance_valid(router._loading):
		router._loading.set_progress(0.5, "Testing...")
		_expect(router._loading._progress_bar.value >= 49.9, "LoadingScreen updates progress bar.", failures)
		_expect(router.close_splash(), "close_splash dismisses active loading and splash overlays.", failures)
		_expect(router._loading == null and router._splash == null, "Loading and splash references clear after dismiss.", failures)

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
