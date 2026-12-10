extends SceneTree

const Content = preload("res://src/domain/ContentValidator.gd")
const Answers = preload("res://src/domain/AnswerValidator.gd")
const Round = preload("res://src/application/RoundSession.gd")
const Store = preload("res://src/infrastructure/VersionedStore.gd")
const Lessons = preload("res://src/infrastructure/LessonRepository.gd")
var failures: Array[String] = []
var checks := 0


func _init() -> void:
	var repo = Lessons.new("user://phase01-test-" + str(Time.get_unix_time_from_system()).replace(".", "-"))
	var loaded: Dictionary = repo.load_bundled("res://data/lessons/development_fixture.json")
	check(loaded.ok, "fixture loads")
	if not loaded.ok:
		finish()
		return
	var lesson: Dictionary = loaded.data
	var validator = Content.new()
	check(validator.validate(lesson).is_empty(), "all four fixtures are structurally valid: " + str(validator.validate(lesson)))
	check(not validator.validate(lesson, true).is_empty(), "unapproved fixture cannot publish")
	var approved: Dictionary = lesson.duplicate(true)
	approved.status = "approved"
	approved.review = {"reviewer":"test", "date":"2026-12-11", "version":"1"}
	for level in approved.levels:
		for exercise in level.exercises:
			exercise.approved = true
			exercise.review = approved.review.duplicate(true)
			exercise.reviewed_sentence_sha256 = exercise.sentence.sha256_text()
			for question in exercise.justifications:
				question.approved = true
				question.review = approved.review.duplicate(true)
				question.reviewed_content_sha256 = validator.review_hash(question)
			exercise.reviewed_content_sha256 = validator.review_hash(exercise)
	approved.reviewed_content_sha256 = validator.review_hash(approved)
	check(validator.validate(approved, true).is_empty(), "complete synthetic approval records pass publication rules")
	var edited_approval: Dictionary = approved.duplicate(true)
	edited_approval.levels[0].exercises[0].sentence = "changed"
	check(not validator.validate(edited_approval, true).is_empty(), "sentence edits invalidate approval")
	edited_approval = approved.duplicate(true)
	edited_approval.levels[0].exercises[0].justifications[0].choices[0].text = "Changed"
	check(not validator.validate(edited_approval, true).is_empty(), "choice edits invalidate approval")
	check(repo.save_custom(approved).ok and repo.load_version("dev-lesson", 1).ok, "approved version is archived")
	var new_version: Dictionary = lesson.duplicate(true)
	new_version.lesson_version = 2
	check(repo.save_custom(new_version).ok and repo.load_version("dev-lesson", 1).data.status == "approved", "new draft preserves published version")
	check(not repo.save_custom(lesson).ok, "published historical version cannot be overwritten")
	var bad: Dictionary = lesson.duplicate(true)
	bad.levels[0].exercises[0].tokens[1].id = bad.levels[0].exercises[0].tokens[0].id
	check(not validator.validate(bad).is_empty(), "duplicate identifiers rejected")
	bad = lesson.duplicate(true)
	bad.settings.round_seconds = 0
	bad.levels[0].exercises[0].components[0].ranges = [[0, 999]]
	bad.levels[0].exercises[0].structure = "complex"
	bad.levels[0].exercises[0].justifications = []
	check(validator.validate(bad).size() >= 4, "timer, range, structure and justification rejected")
	bad = lesson.duplicate(true)
	bad.levels[0].exercises[0].tokens[0].text = "Wrong"
	check(not validator.validate(bad).is_empty(), "mismatched token rejected")
	bad = lesson.duplicate(true)
	bad.levels[2].exercises[0].components[0].scope_id = "d3-s2"
	check(not validator.validate(bad).is_empty(), "component outside assigned scope rejected")
	bad = lesson.duplicate(true)
	bad.levels[0].exercises[0].sentence = "Birds sing Birds."
	bad.levels[0].exercises[0].tokens[2].text = "Birds"
	check(validator.validate(bad).is_empty(), "repeated words retain distinct token positions")
	var answers = Answers.new()
	var ex: Dictionary = lesson.levels[2].exercises[0]
	check(answers.check_components(ex, ex.components).correct, "nested overlapping components accepted")
	var changed: Array = ex.components.duplicate(true)
	changed[0].scope_id = "d3-s2"
	check(not answers.check_components(ex, changed).correct, "scope is part of component identity")
	var alternative_ex: Dictionary = ex.duplicate(true)
	alternative_ex.component_alternatives = [{"assignments": changed, "approved": false}]
	check(not answers.check_components(alternative_ex, changed).correct, "unapproved alternative rejected")
	alternative_ex.component_alternatives[0].approved = true
	alternative_ex.component_alternatives[0].review = {"reviewer":"reviewer", "date":"2026-12-11", "version":"1"}
	alternative_ex.component_alternatives[0].reviewed_content_sha256 = validator.review_hash(alternative_ex.component_alternatives[0])
	check(answers.check_components(alternative_ex, changed).correct, "approved alternative accepted")
	check(answers.check_clause(ex, "both").correct and not answers.check_structure(ex, "simple").correct, "deterministic clause and structure answers")
	check(not answers.check_justification(ex.justifications[0], "missing").valid, "unknown justification rejected")
	var session = Round.new()
	check(not session.start(lesson, "dev-level-1", "dev-ex-1", "test-attempt").ok, "draft cannot start as student lesson")
	check(session.start(lesson, "dev-level-1", "dev-ex-1", "test-attempt", true).ok, "draft round starts for preview")
	check(session.submit_answer("both").ok, "incorrect first submission recorded")
	check(not session.submit_answer("independent").ok, "duplicate submission rejected")
	check(session.submit_justification("d1-b1").feedback.correct == false, "wrong justification retries")
	check(session.submit_justification("d1-a1").stage == 2, "correct justification advances")
	var first: Dictionary = session.snapshot().attempt.stages[0]
	check(first.original == "both" and first.correction == "independent" and first.justification_attempts.size() == 2, "original, correction, and retries remain distinct")
	var ex1: Dictionary = lesson.levels[0].exercises[0]
	check(session.submit_answer(ex1.components).ok, "stage two accepted")
	session.submit_justification("d1-a2")
	session.submit_answer("simple")
	session.submit_justification("d1-a3")
	check(session.finalize().ok and not session.finalize().ok, "finalize once")
	var timed = Round.new()
	timed.start(lesson, "dev-level-1", "dev-ex-1", "timeout-test", true)
	check(timed.interrupt("timed_out").ok and not timed.submit_answer("independent").ok, "timeout is terminal")
	var save_path := "user://phase01-save-test-" + str(Time.get_unix_time_from_system()).replace(".", "-")
	var store = Store.new(save_path)
	check(store.write("settings", "main", {"volume": 1}).ok, "first save")
	check(store.write("settings", "main", {"volume": 2}).ok, "second save")
	check(store.write("progress", "player", {"unlocked": 2}).ok and store.read("progress", "player").data.unlocked == 2, "progress save and reload")
	check(store.write("attempts", "attempt-1", {"status": "completed"}).ok and store.read("attempts", "attempt-1").data.status == "completed", "attempt save and reload")
	check(store.read("settings", "main").data.volume == 2, "latest generation reloads")
	var corrupt_path: String = save_path.path_join("settings/main.0.json")
	var file := FileAccess.open(corrupt_path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var recovered: Dictionary = store.read("settings", "main")
	check(recovered.ok and recovered.recovered and recovered.data.volume == 1, "previous generation recovers from corruption")
	check(not store.write("../escape", "x", {}).ok, "unsafe key rejected")
	check(repo.save_custom(new_version).ok and repo.load_custom("dev-lesson").ok, "custom lesson save and reload")
	finish()


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures.append(label)


func finish() -> void:
	for failure in failures: push_error("FAIL: " + failure)
	print("Phase 01: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)
