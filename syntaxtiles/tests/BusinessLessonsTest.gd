extends SceneTree

const MAIN = preload("res://src/bootstrap/Main.tscn")
const SERVICE = preload("res://src/application/StudentService.gd")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const VALIDATOR = preload("res://src/domain/ContentValidator.gd")
const ANSWERS = preload("res://src/domain/AnswerValidator.gd")
const SESSION = preload("res://src/application/RoundSession.gd")
const WORKSPACE = preload("res://src/application/ComponentWorkspace.gd")
const COMPONENT_STAGE = preload("res://src/ui/gameplay/ComponentStage.gd")
const NAV = preload("res://src/core/navigation/NavigationState.gd")
const PROGRESSION = preload("res://src/domain/StudentProgression.gd")
const BOARD = preload("res://src/ui/gameplay/GameplayBoard.gd")
const ARCHIVE = preload("res://src/infrastructure/RoundArchive.gd")
var base := "user://business-lessons-test-" + Crypto.new().generate_random_bytes(8).hex_encode()
var failures: Array[String] = []
var checks := 0


func _initialize() -> void: call_deferred("run")


func run() -> void:
	var service = SERVICE.new(base)
	service.load_all()
	check(service.lessons.is_empty(), "unapproved drafts do not enter the published catalog")
	check(service.enable_business_letter_drafts() and service.development and service.lessons.size() == 1, "debug catalog loads one continuous draft lesson")
	var total := 0
	var ids := {}
	for lesson in service.lessons:
		check(lesson.status == "draft" and lesson.levels.size() == 20, "combined lesson contains 20 unapproved levels")
		check(VALIDATOR.new().validate(lesson, false).is_empty() and not VALIDATOR.new().validate(lesson, true).is_empty(), "draft is structurally valid but blocked from publication")
		check(service.select_lesson(lesson.lesson_id).ok and service.playable().level_id == lesson.levels[0].level_id, "lesson selection starts at its first playable level")
		for level in lesson.levels:
			var ex: Dictionary = level.exercises[0]
			total += 1
			ids[ex.exercise_id] = true
			check(ex.review_issues.size() > 0 and ex.justifications.size() == 3, "draft exercise retains adviser review requirements")
			check(not SESSION.new().start(lesson, level.level_id, ex.exercise_id, "publish-blocked").ok, "normal published round rejects unreviewed draft")
			check(_complete_round(lesson, level, ex), "all three authored draft stages and reasons can complete")
	check(total == 20 and ids.size() == 20, "all 20 client exercises appear once")
	var lesson: Dictionary = service.active()
	var ex7: Dictionary = lesson.levels[6].exercises[0]
	var workspace = WORKSPACE.new(ex7)
	check(workspace.select_token("ex-07-t-001") and workspace.add_segment() and workspace.select_token("ex-07-t-004"), "split verb words can be selected with Add part")
	check(workspace.place("V", "ex-07-t-004").ok and workspace.assignments[0].ranges == [[0, 1], [3, 4]], "restored source verb keeps two separate ranges")
	check(ANSWERS.new().check_components(ex7, ex7.components).correct, "restored component set validates deterministically")
	var ex9: Dictionary = lesson.levels[8].exercises[0]
	for exercise in [ex7, ex9]:
		var stage = COMPONENT_STAGE.new()
		root.add_child(stage)
		stage.setup(exercise)
		check(stage._scope_picker.visible == (exercise.scopes.size() > 1), "clause selector appears when multiple scopes are present")
		check(await _place_components(stage, exercise), "stage UI can place all draft components including split and nested scopes")
		check(ANSWERS.new().check_components(exercise, stage.workspace.assignments).correct, "placed draft components validate against stable scope IDs")
		stage.queue_free()
		await process_frame
	var restored = SERVICE.new(base)
	restored.load_all()
	check(restored.enable_business_letter_drafts() and restored.active().lesson_id == "lesson-business-letters", "continuous lesson selection survives reload")
	for boundary in [5, 10, 15, 20]:
		var records := {"levels": {}}
		for i in range(boundary):
			var level: Dictionary = lesson.levels[i]
			records.levels[level.level_id] = {"unlocked_next": true, "best_stars": 2}
		var states := PROGRESSION.levels(lesson, records)
		var board = BOARD.new()
		board._archive = ARCHIVE.new(base + "-next")
		board._archive._store.write("progress", lesson.lesson_id, {"schema_version": 1, "levels": records.levels, "processed_attempts": []})
		board._lesson = lesson
		board._level_id = lesson.levels[boundary - 1].level_id
		board._exercise = lesson.levels[boundary - 1].exercises[0]
		board._outcome = {"complete": true}
		if boundary < 20:
			check(states[boundary].unlocked and states[boundary].current, "progression continues across topic boundary %d" % boundary)
			check(board._next_level() == lesson.levels[boundary].level_id, "results advance across topic boundary %d" % boundary)
		else:
			check(states.size() == 20 and states[19].current, "no nonexistent level is unlocked after level 20")
			check(board._next_level().is_empty(), "final results do not offer an empty level 21")
		board.free()
	var legacy = SERVICE.new(base + "-migration")
	legacy.load_all()
	var old_data := {"schema_version": 1, "levels": {"sent-level-6": {"best_points": 90, "best_stars": 3, "unlocked_next": true, "exercises": {"ex-06": {"completed": true, "unlocked_next": true, "best_stars": 3}}}}, "processed_attempts": ["old-attempt"], "earned_badges": ["lesson-complete"]}
	check(legacy.store.write("progress", "lesson-inquiry", old_data).ok, "legacy topic progress prepared")
	check(legacy.enable_business_letter_drafts(), "legacy progress migrates")
	var migrated: Dictionary = legacy.store.read("progress", "lesson-business-letters")
	check(migrated.ok and migrated.data.levels.has("sent-level-6") and "old-attempt" in migrated.data.processed_attempts, "legacy level and attempt index are retained")
	check(not migrated.data.get("earned_badges", []).has("lesson-complete") and legacy.store.read("progress", "lesson-inquiry").ok, "topic completion is not misrepresented as campaign completion; old save remains")
	var generation: int = migrated.generation
	check(legacy.enable_business_letter_drafts() and legacy.store.read("progress", "lesson-business-letters").generation == generation, "migration is idempotent")
	var app = MAIN.instantiate()
	root.add_child(app)
	app.student = SERVICE.new(base + "-published")
	app.student.load_all()
	check(app._activate_business_drafts(base + "-start") and app.student.development, "Start Game debug fallback activates isolated drafts")
	app.screen_router.setup(app.student)
	app._on_route_requested(NAV.Route.LESSONS)
	var lesson_buttons := 0
	for button in app.screen_router._content.find_children("*", "TextureButton", true, false):
		if str(button.get("label")).begins_with("Business Letters"): lesson_buttons += 1
	check(lesson_buttons == 1, "lesson selection displays one business-letter choice")
	app._on_route_requested(NAV.Route.LEVEL_MAP)
	check(app.screen_router._map._node_items.size() == 30 and app.screen_router._map._node_items[19].level_id == "sent-level-20" and app.screen_router._map._node_items[20].level_id == "upcoming-21", "map shows twenty real levels followed by future positions")
	app.screen_router._preview_level("upcoming-21")
	var coming_soon := false
	for label in app.screen_router._modal.find_children("*", "Label", true, false):
		if label.text == "Level 21 Coming Soon": coming_soon = true
	check(coming_soon, "future positions explain that content is coming soon")
	app.screen_router.close_modal()
	app._on_route_requested(NAV.Route.SETTINGS)
	var has_preview := false
	for button in app.screen_router._content.find_children("*", "TextureButton", true, false):
		if str(button.get("label")).contains("Dev Preview") or str(button.get("label")).contains("Explore Student Mode"): has_preview = true
	check(not has_preview, "settings no longer exposes development preview buttons")
	app._on_route_requested(NAV.Route.WELCOME)
	app.screen_router.start_game_button.emit_signal("pressed")
	check(is_instance_valid(app._gameplay) and app._gameplay.session.snapshot().attempt.exercise_id == "ex-01", "Start Game enters the first client sentence")
	check(is_instance_valid(app._gameplay) and app._gameplay._preview_badge.visible, "draft gameplay remains visibly marked as unapproved")
	app.queue_free()
	for failure in failures: push_error("FAIL: " + failure)
	print("Business lesson drafts: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)


func _complete_round(lesson: Dictionary, level: Dictionary, ex: Dictionary) -> bool:
	var round = SESSION.new()
	if not round.start(lesson, level.level_id, ex.exercise_id, "test-draft", true).ok: return false
	var answers: Array = [ex.clause_answer, ex.components, ex.structure]
	for i in range(3):
		var submitted: Dictionary = round.submit_answer(answers[i])
		if not submitted.ok or not submitted.feedback.correct: return false
		var question: Dictionary = {}
		for item in ex.justifications:
			if int(item.stage) == i + 1: question = item
		var reason: Dictionary = round.submit_justification(str(question.get("correct_choice_id", "")))
		if not reason.ok or not reason.feedback.correct: return false
	return round.snapshot().state == "review" and round.finalize().ok


func _place_components(stage: Control, ex: Dictionary) -> bool:
	for component in ex.components:
		var scope_index: int = stage._scope_ids.find(component.scope_id)
		if scope_index < 0: return false
		stage._scope_picker.select(scope_index)
		stage._scope_changed(scope_index)
		for i in range(component.ranges.size()):
			var span: Array = component.ranges[i]
			stage._select_token(ex.tokens[int(span[0])].id)
			if int(span[1]) - int(span[0]) > 1: stage._select_token(ex.tokens[int(span[1]) - 1].id)
			if i + 1 < component.ranges.size(): stage._add_segment()
		var tile: Control
		for item in stage._bank.get_children():
			if item.tile_id == component.role: tile = item
		if not is_instance_valid(tile) or not stage.handle_drop(tile, stage._targets[int(component.ranges[-1][0])]): return false
		await process_frame
	return true
