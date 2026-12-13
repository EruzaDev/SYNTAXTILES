extends SceneTree

const MAIN = preload("res://src/bootstrap/Main.tscn")
const SERVICE = preload("res://src/application/StudentService.gd")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const CONTENT = preload("res://src/domain/ContentValidator.gd")
const ARCHIVE = preload("res://src/infrastructure/RoundArchive.gd")
const PROGRESS = preload("res://src/domain/StudentProgression.gd")
const BADGES = preload("res://src/domain/BadgeProgression.gd")
const MAP = preload("res://src/ui/student/AdventureMap.tscn")
const NAV = preload("res://src/core/navigation/NavigationState.gd")
var base := "user://phase06-tests-" + Crypto.new().generate_random_bytes(8).hex_encode()
var failures: Array[String] = []
var checks := 0

func _init() -> void:
	call_deferred("run")


func run() -> void:
	var repo = REPO.new(base)
	var draft: Dictionary = repo.load_bundled("res://data/lessons/development_fixture.json").data
	var service = SERVICE.new(base)
	service.load_all()
	check(service.lessons.is_empty() and not service.playable().ok, "unapproved content cannot enter student catalog")
	check(not service.enable_development_fixture() or service.development, "fixture mode remains explicitly marked")
	service = SERVICE.new(base)
	var lesson := _approved_synthetic(draft)
	check(repo.save_custom(lesson).ok, "synthetic approval records save in isolated test store")
	service.load_all()
	check(service.lessons.size() == 1 and service.active().lesson_id == lesson.lesson_id, "approved local lesson discovered")
	var initial_badges: Dictionary = service.badges()
	check(initial_badges.ok and initial_badges.data.size() == 3 and not initial_badges.data[0].earned and not initial_badges.data[1].earned and not initial_badges.data[2].earned, "three provisional badges begin locked")
	check(ResourceLoader.exists(initial_badges.data[0].icon) and ResourceLoader.exists(initial_badges.data[1].icon) and ResourceLoader.exists(initial_badges.data[2].icon), "each badge uses supplied artwork")
	var states: Array = service.level_states().data
	check(states.size() == 4 and states[0].current and states[0].unlocked and not states[1].unlocked, "only first level initially unlocked")
	check(service.playable().level_id == "dev-level-1" and not service.playable("dev-level-2").ok, "Start selects current and rejects locked levels")
	service.settings.reduced_motion = true
	service.settings.large_text = true
	service.settings.music = false
	service.settings.sound = false
	check(service.save_settings().ok, "settings save")
	var reloaded = SERVICE.new(base)
	reloaded.load_all()
	check(reloaded.settings.reduced_motion and reloaded.settings.large_text and not reloaded.settings.music and not reloaded.settings.sound, "settings persist after reload")
	check(Engine.get_meta("syntaxtiles_reduced_motion", false), "reduced motion applied")
	var archive = ARCHIVE.new(base)
	check(archive.save(_attempt("one", "dev-level-1", "dev-ex-1"), _outcome(90, 3), 70, lesson).ok, "completed result stored by stable IDs")
	states = service.level_states().data
	check(states[0].completed and states[0].mastered and states[1].current and states[1].unlocked and not states[2].unlocked, "completion unlocks and focuses next level")
	var first_badges: Dictionary = service.badges()
	check(first_badges.ok and first_badges.data[0].earned and not first_badges.data[1].earned and first_badges.data[2].earned, "first completion and mastery award their respective badges")
	check(service.progress().data.earned_badges.size() == 2, "earned badge IDs are persisted with progress")
	var timed_attempt := _attempt("badge-timeout", "dev-level-2", "dev-ex-2")
	timed_attempt.status = "timed_out"
	check(archive.save(timed_attempt, _outcome(0, 0), 70).ok and service.badges().data == first_badges.data, "timeout does not grant badges")
	check(archive.save(_attempt("two-low", "dev-level-2", "dev-ex-2"), _outcome(50, 1), 70).ok, "low scoring replay saved")
	check(not service.level_states().data[2].unlocked, "low score does not unlock next")
	check(archive.save(_attempt("two-high", "dev-level-2", "dev-ex-2"), _outcome(90, 3), 70).ok, "higher retry saved")
	check(service.level_states().data[2].unlocked, "retry can unlock next")
	check(archive.save(_attempt("two-replay", "dev-level-2", "dev-ex-2"), _outcome(20, 0), 70).ok, "completed level replay saved separately")
	check(service.level_states().data[1].best_points == 90 and service.level_states().data[2].unlocked, "replay preserves best and unlock")
	var reloaded_badges = SERVICE.new(base)
	reloaded_badges.load_all()
	check(reloaded_badges.badges().data == service.badges().data, "badge state survives reload and lower-score replays")
	var all_base := base + "-badges"
	var all_archive = ARCHIVE.new(all_base)
	for i in range(4):
		check(all_archive.save(_attempt("badge-level-%d" % i, "dev-level-%d" % (i + 1), "dev-ex-%d" % (i + 1)), _outcome(90, 3), 70, lesson).ok, "store badge lesson level %d" % (i + 1))
	var all_data: Dictionary = all_archive._store.read("progress", lesson.lesson_id)
	var all_badges := BADGES.evaluate(lesson, all_data.data)
	check(all_badges[0].earned and all_badges[1].earned and all_badges[2].earned, "completing a lesson earns the lesson badge")
	check(all_data.data.earned_badges.size() == 3, "all badge IDs are stored exactly once")
	var extended: Dictionary = lesson.duplicate(true)
	extended.levels.append({"level_id": "new-level", "exercises": [{"exercise_id": "new-exercise"}]})
	check(BADGES.evaluate(extended, all_data.data)[1].earned, "an earned lesson badge remains after new levels are added")
	var before_generation: int = all_data.generation
	check(all_archive.reconcile().ok and all_archive._store.read("progress", lesson.lesson_id).generation == before_generation, "reconciliation never duplicates badge progress")
	var multi := {"levels": [{"level_id": "l1", "exercises": [{"exercise_id": "a"}, {"exercise_id": "b"}]}, {"level_id": "l2", "exercises": [{"exercise_id": "c"}]}]}
	var partial := {"levels": {"l1": {"best_stars": 3, "exercises": {"a": {"completed": true, "unlocked_next": true, "best_stars": 3}}}}}
	var ms: Array = PROGRESS.levels(multi, partial)
	check(not ms[1].unlocked and ms[0].exercise_id == "b" and not ms[0].mastered, "all exercises must pass before advancing")
	var legacy := {"levels": {"dev-level-1": {"best_stars": 3, "best_points": 90, "unlocked_next": true, "exercises": {"dev-ex-1": {"completed": true, "best_stars": 1, "unlocked_next": false}}}}}
	var legacy_states: Array = PROGRESS.levels(lesson, legacy)
	check(legacy_states[1].unlocked and legacy_states[0].mastered, "lower replay cannot relock a legacy single-exercise level")
	check(service.select_lesson(lesson.lesson_id).ok, "active lesson selection is persisted")
	var long_lesson := {"settings": {}, "levels": []}
	for i in range(13): long_lesson.levels.append({"level_id": "l%d" % i, "exercises": [{"exercise_id": "e%d" % i}]})
	var map_states: Array = PROGRESS.levels(long_lesson, {"levels": {}})
	var map = MAP.instantiate()
	root.add_child(map)
	map.size = Vector2(358, 500)
	map.setup(long_lesson, map_states)
	for frame in range(4): await process_frame
	check(map.nodes.size() == 13 and map._canvas.custom_minimum_size.y > 2000, "map extends for variable level counts")
	check(map._scroll.scroll_vertical > 0, "map focuses current level")
	var invalid_anchor: Dictionary = draft.duplicate(true)
	invalid_anchor.settings.map_anchor_points = [[2, 0.5]]
	check(not CONTENT.new().validate(invalid_anchor).is_empty(), "invalid map anchors are rejected")
	map.queue_free()
	await process_frame
	var app = MAIN.instantiate()
	root.add_child(app)
	app.student = service
	app.screen_router.setup(service)
	app.screen_router.close_splash()
	app._on_route_requested(NAV.Route.WELCOME)
	check(app.screen_router.WELCOME_TEXT.contains("structures—and prove"), "welcome text uses approved wording")
	app._on_route_requested(NAV.Route.LEVEL_MAP)
	check(app.screen_router._map.nodes.size() == 4, "adventure map uses lesson data")
	var map_row: HBoxContainer = app.screen_router._map.get_parent().get_child(-1)
	map_row.get_child(1).emit_signal("pressed")
	check(app.navigation_state.current_route == NAV.Route.PROGRESS, "map progress button routes to progress")
	var badge_gallery: Node = app.screen_router._content.find_child("BadgeGallery", true, false)
	check(is_instance_valid(badge_gallery) and badge_gallery.get_child_count() == 3, "progress screen shows the three real badge icons")
	app._on_route_requested(NAV.Route.LEVEL_MAP)
	map_row = app.screen_router._map.get_parent().get_child(-1)
	map_row.get_child(0).emit_signal("pressed")
	check(app.navigation_state.current_route == NAV.Route.LESSONS, "map lesson button routes to lessons")
	app._on_route_requested(NAV.Route.LEVEL_MAP)
	app.screen_router._preview_level("dev-level-4")
	check(is_instance_valid(app.screen_router._modal), "locked level opens explanation")
	app.screen_router.close_modal()
	app.screen_router._preview_level("dev-level-3")
	check(is_instance_valid(app.screen_router._modal), "unlocked level offers preview and play")
	app.screen_router.close_modal()
	app._start_level("dev-level-4")
	check(not is_instance_valid(app._gameplay), "locked direct launch rejected")
	app.screen_router.close_modal()
	app._start_level("")
	check(is_instance_valid(app._gameplay) and app._gameplay.session.snapshot().attempt.level_id == "dev-level-3", "Start Game opens next playable level")
	app._gameplay._toggle_pause()
	check(app._gameplay._manual_paused and app._gameplay._overlay.kind == "pause", "pause dialog appears")
	app._gameplay._overlay_action("exit")
	check(app._gameplay._overlay.kind == "exit", "exit requires confirmation")
	app._gameplay._overlay_action("stay")
	check(app._gameplay._manual_paused and app._gameplay._overlay.kind == "pause", "cancel exit returns to pause")
	app._gameplay._overlay_action("resume")
	check(not app._gameplay._manual_paused, "resume returns to gameplay")
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	app._gameplay._unhandled_key_input(back)
	check(app._gameplay._overlay.kind == "exit", "Android back opens exit confirmation")
	app._gameplay._overlay_action("stay")
	app._gameplay._exit()
	app._gameplay._overlay_action("confirm_exit")
	check(not is_instance_valid(app._gameplay) and app.screen_router.visible and app.navigation_state.current_route == NAV.Route.LEVEL_MAP, "confirmed exit returns to map")
	app._start_level("")
	app._gameplay._deadline = Time.get_ticks_msec() - 1
	app._gameplay._process(0)
	check(app._gameplay._overlay.kind == "timeout" and app._gameplay.session.snapshot().state == "timed_out", "timeout dialog accompanies incomplete attempt")
	app._gameplay._overlay_action("review")
	check(not app._gameplay._overlay.visible and app._gameplay._summary != null, "timeout dialog opens learning review")
	app._gameplay._exit()
	app._gameplay._overlay_action("confirm_exit")
	app._on_route_requested(NAV.Route.HOW_TO_PLAY)
	var tutorial = app.screen_router._content.get_child(1)
	for frame in range(4): await process_frame
	check(tutorial._socket != null and tutorial._drag.is_processing_input(), "tutorial uses shared physical drag controller")
	var tutorial_tile: Control = tutorial.get_child(3)
	var from: Vector2 = tutorial_tile.get_global_transform_with_canvas() * (tutorial_tile.size / 2)
	var into: Vector2 = tutorial._socket.get_global_transform_with_canvas() * (tutorial._socket.size / 2)
	_mouse(tutorial._drag, from, true)
	var motion := InputEventMouseMotion.new()
	motion.position = into
	tutorial._drag._input(motion)
	_mouse(tutorial._drag, into, false)
	check(tutorial._feedback.text.begins_with("Nice!") and tutorial._socket.get_child_count() == 1, "tutorial drag snaps actual physical tile")
	app._on_route_requested(NAV.Route.HOW_TO_PLAY)
	tutorial = app.screen_router._content.get_child(1)
	for frame in range(4): await process_frame
	tutorial_tile = tutorial.get_child(3)
	from = tutorial_tile.get_global_transform_with_canvas() * (tutorial_tile.size / 2)
	into = tutorial._socket.get_global_transform_with_canvas() * (tutorial._socket.size / 2)
	_mouse(tutorial._drag, from, true)
	_mouse(tutorial._drag, from, false)
	_mouse(tutorial._drag, into, true)
	_mouse(tutorial._drag, into, false)
	check(tutorial._feedback.text.begins_with("Nice!"), "tutorial supports tap to select and place")
	app._on_route_requested(NAV.Route.SETTINGS)
	check(app.navigation_state.current_route == NAV.Route.SETTINGS, "settings navigation")
	app._on_route_requested(NAV.Route.PROGRESS)
	check(app.navigation_state.current_route == NAV.Route.PROGRESS, "progress navigation")
	app._on_route_requested(NAV.Route.LESSONS)
	check(app.navigation_state.current_route == NAV.Route.LESSONS, "lesson selection navigation")
	app._unhandled_key_input(back)
	check(app.navigation_state.current_route == NAV.Route.WELCOME, "Android back returns to welcome")
	app.queue_free()
	for failure in failures: push_error("FAIL: " + failure)
	print("Phase 06: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func _approved_synthetic(source: Dictionary) -> Dictionary:
	var validator = CONTENT.new()
	var lesson: Dictionary = source.duplicate(true)
	lesson.status = "approved"
	lesson.review = {"reviewer": "synthetic test only", "date": "2026-12-11", "version": "1"}
	for level in lesson.levels:
		for exercise in level.exercises:
			exercise.approved = true
			exercise.review = lesson.review.duplicate(true)
			exercise.reviewed_sentence_sha256 = exercise.sentence.sha256_text()
			for question in exercise.justifications:
				question.approved = true
				question.review = lesson.review.duplicate(true)
				question.reviewed_content_sha256 = validator.review_hash(question)
			exercise.reviewed_content_sha256 = validator.review_hash(exercise)
	lesson.reviewed_content_sha256 = validator.review_hash(lesson)
	return lesson


func _attempt(id: String, level: String, exercise: String) -> Dictionary:
	return {"attempt_id": id, "lesson_id": "dev-lesson", "level_id": level, "exercise_id": exercise, "status": "completed"}


func _outcome(points: int, stars: int) -> Dictionary:
	return {"points": points, "stars": stars, "complete": true}


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)


func _mouse(controller: CanvasLayer, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	controller._input(event)
