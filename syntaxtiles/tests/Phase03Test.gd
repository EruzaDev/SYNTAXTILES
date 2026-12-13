extends SceneTree

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
var failures: Array[String] = []
var checks := 0


func _init() -> void:
	call_deferred("run")


func run() -> void:
	var loaded: Dictionary = REPO.new().load_bundled("res://data/lessons/development_fixture.json")
	check(loaded.ok and loaded.diagnostics.is_empty(), "development fixture structurally valid")
	var board = BOARD.instantiate()
	board.feedback_delay = 0
	root.add_child(board)
	check(not board.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "no-publication").ok, "unapproved content not playable in student mode")
	check(board.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "phase03-test", true).ok, "preview starts")
	await process_frame
	var tile: Control = board._tiles[0]
	var from := tile.get_global_transform_with_canvas() * (tile.size / 2)
	var into: Vector2 = board._socket.get_global_transform_with_canvas() * (board._socket.size / 2)
	_mouse(board._drag, from, true)
	_motion(board._drag, Vector2(5, 5))
	_mouse(board._drag, Vector2(5, 5), false)
	check(board.session.snapshot().attempt.stages.is_empty(), "invalid drop does not submit")
	_mouse(board._drag, from, true)
	_motion(board._drag, into)
	var snap_rect: Rect2 = board._socket.get_global_transform_with_canvas() * board._socket.tile_content_rect()
	check(board._drag._preview.get_rect().is_equal_approx(snap_rect), "clause drag preview aligns with socket content")
	_mouse(board._drag, into, false)
	check(board._dialog.visible and board.session.snapshot().state == "justification", "mouse drag submits and opens mandatory modal")
	var attempt: Dictionary = board.session.snapshot().attempt.stages[0]
	check(attempt.original == "independent" and attempt.correction == "both" and not attempt.correct, "original incorrect answer retained before correction")
	check(not board._drag.is_processing_input() and not board._socket.accepts_tiles, "input disabled behind modal")
	board._on_drop(tile, board._socket)
	check(board.session.snapshot().attempt.stages.size() == 1, "duplicate placement rejected")
	board._exit()
	check(board._dialog.visible, "mandatory modal cannot be bypassed by exit")
	board._dialog._choice_nodes["d3-b1"].button_pressed = true
	board._dialog._submit.emit_signal("pressed")
	check(board._dialog.visible and board.session.snapshot().stage == 1, "wrong reason remains on stage")
	check(board.session.snapshot().attempt.stages[0].justification_attempts.size() == 1, "wrong justification attempt recorded")
	board._dialog._choice_nodes["d3-a1"].button_pressed = true
	board._dialog._submit.emit_signal("pressed")
	check(board._locked and not board._dialog.visible and board.session.snapshot().stage == 2, "successful justification locks stage and enters stage 2")
	check(board._score == 0 and board._stage_label.text.begins_with("STAGE 2"), "retry does not award first-attempt points")
	board._on_drop(tile, board._socket)
	check(board.session.snapshot().attempt.stages.size() == 1, "stale drop cannot submit to locked stage")
	board.queue_free()
	await process_frame
	var correct = BOARD.instantiate()
	correct.feedback_delay = 0
	root.add_child(correct)
	correct.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "correct-test", true)
	await process_frame
	correct._on_drop(correct._tiles[2], correct._socket)
	check(correct.session.snapshot().attempt.stages[0].correct and correct._score == 20, "correct clause scores original attempt")
	correct._dialog._choice_nodes["d3-a1"].button_pressed = true
	correct._dialog._submit.emit_signal("pressed")
	check(correct._score == 30 and correct._locked, "first-correct justification awards points once")
	correct._on_justification("d3-a1")
	check(correct._score == 30, "duplicate reasoning ignored")
	correct.queue_free()
	await process_frame
	var custom_lesson: Dictionary = loaded.data.duplicate(true)
	custom_lesson.settings.scoring = {"stage_points": 7, "justification_points": 3}
	var custom = BOARD.instantiate()
	custom.feedback_delay = 0
	root.add_child(custom)
	custom.start_lesson(custom_lesson, "dev-level-3", "dev-ex-3", "custom-score", true)
	custom._on_drop(custom._tiles[2], custom._socket)
	custom._dialog._choice_nodes["d3-a1"].button_pressed = true
	custom._dialog._submit.emit_signal("pressed")
	check(custom._score == 10, "lesson scoring overrides apply")
	custom.queue_free()
	await process_frame
	var timeout = BOARD.instantiate()
	timeout.feedback_delay = 0
	root.add_child(timeout)
	timeout.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "timeout-test", true)
	timeout._deadline = Time.get_ticks_msec() - 1
	timeout._on_drop(timeout._tiles[2], timeout._socket)
	check(timeout.session.snapshot().state == "timed_out" and timeout.session.snapshot().attempt.stages.is_empty(), "timeout wins over late answer")
	timeout.queue_free()
	await process_frame
	var delayed = BOARD.instantiate()
	delayed.feedback_delay = 0.05
	root.add_child(delayed)
	delayed.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "stale-test", true)
	delayed._on_drop(delayed._tiles[2], delayed._socket)
	delayed._timeout()
	await create_timer(0.1).timeout
	check(not delayed._dialog.visible and delayed.session.snapshot().state == "timed_out", "stale feedback cannot reopen modal after timeout")
	delayed.queue_free()
	for failure in failures: push_error("FAIL: " + failure)
	print("Phase 03: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func _mouse(controller: CanvasLayer, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	event.device = 0
	controller._input(event)


func _motion(controller: CanvasLayer, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.device = 0
	controller._input(event)


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)
