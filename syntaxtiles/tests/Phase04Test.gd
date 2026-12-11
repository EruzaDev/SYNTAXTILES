extends SceneTree

const WORKSPACE = preload("res://src/application/ComponentWorkspace.gd")
const ANSWERS = preload("res://src/domain/AnswerValidator.gd")
const VALIDATOR = preload("res://src/domain/ContentValidator.gd")
const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const STAGE = preload("res://src/ui/gameplay/ComponentStage.gd")
const MAIN = preload("res://src/bootstrap/Main.tscn")
var failures: Array[String] = []
var checks := 0


func _init() -> void:
	call_deferred("run")


func run() -> void:
	var loaded: Dictionary = REPO.new().load_bundled("res://data/lessons/development_fixture.json")
	var ex: Dictionary = loaded.data.levels[2].exercises[0]
	var ws = WORKSPACE.new(ex)
	check(ws.select_token("d3-t1") and ws.select_token("d3-t2") and ws.selection == [0, 2], "stable token selection creates contiguous span")
	check(ws.place("S", "d3-t1").ok, "span placement")
	ws.select_token("d3-t2")
	ws.select_token("d3-t3")
	check(not ws.place("V", "d3-t2").ok and ws.assignments.size() == 1, "partial overlap rejected without changing placements")
	ws.reset()
	check(ws.assignments.is_empty() and ws.undo() and ws.assignments.size() == 1, "reset can be undone")
	var id: String = ws.assignments[0].id
	ws.select_token("d3-t4")
	check(ws.place("S", "d3-t4", id).ok and ws.assignments[0].ranges == [[3, 4]], "reposition assignment")
	check(ws.remove(id) and ws.undo(), "remove can be undone")
	ws.select_token("d3-t4")
	check(ws.place("V", "d3-t4").ok and ws.assignments.size() == 1 and ws.assignments[0].role == "V", "same span replacement")
	ws.select_token("d3-t1")
	check(ws.place("V", "d3-t1").ok and ws.assignments.size() == 2, "repeated labels allowed")
	check(ws.set_scope("d3-s2"), "scope switch")
	ws.select_token("d3-t4")
	check(ws.place("S", "d3-t4").ok and ws.assignments.size() == 3, "overlap in separate scope allowed")
	check(not ws.select_token("d3-t1") and not ws.place("S", "d3-t1").ok, "out-of-scope target rejected")
	var split = WORKSPACE.new(ex)
	split.select_token("d3-t1")
	check(split.add_segment(), "save first discontinuous segment")
	split.select_token("d3-t3")
	check(not split.place("V", "d3-t2").ok, "drop outside chosen segments rejected")
	check(split.place("V", "d3-t3").ok and split.assignments[0].ranges == [[0, 1], [2, 3]], "linked disjoint token segments preserved")
	var answer = ANSWERS.new()
	var split_key := {"components": [{"id":"split-key", "scope_id":"d3-s1", "role":"V", "ranges":[[0.0,1.0],[2.0,3.0]]}]}
	check(answer.check_components(split_key, split.assignments).correct, "linked segments validate against authored JSON ranges")
	var partial: Array = [ex.components[0].duplicate(true), {"scope_id":"d3-s1", "role":"O", "ranges":[[1,2]]}]
	var partial_result: Dictionary = answer.check_components(ex, partial)
	check(not partial_result.correct and partial_result.submission_results == [true, false] and partial_result.extra_count == 1, "partial correctness tracks submitted placements")
	check(not answer.check_components(ex, [{"scope_id":"d3-s1", "role":"S", "ranges":[[0.1,1.0]]}]).submission_results[0], "fractional ranges do not match integer offsets")
	var alternate: Dictionary = ex.duplicate(true)
	var assignments: Array = ex.components.duplicate(true)
	assignments[0].role = "C"
	var choice := {"approved": true, "review": {"reviewer":"test", "date":"2026-12-11", "version":"test"}, "assignments": assignments}
	choice.reviewed_content_sha256 = VALIDATOR.new().review_hash(choice)
	alternate.component_alternatives = [choice]
	var alt_result: Dictionary = answer.check_components(alternate, assignments)
	check(alt_result.correct and alt_result.correction[0].role == "C", "authored approved alternative preserved in correction")
	var alt_partial: Dictionary = answer.check_components(alternate, [assignments[0]])
	check(not alt_partial.correct and alt_partial.submission_results == [true] and alt_partial.correction[0].role == "C", "partial feedback follows the best matching approved analysis")
	choice.approved = false
	check(not answer.check_components(alternate, assignments).correct, "unapproved alternative rejected")
	var board = BOARD.instantiate()
	board.feedback_delay = 0
	root.add_child(board)
	board.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "stage2-test", true)
	board._on_drop(board._tiles[2], board._socket)
	board._dialog._choice_nodes["d3-a1"].button_pressed = true
	board._dialog._submit.emit_signal("pressed")
	check(board.session.snapshot().stage == 2 and board._timer_running, "stage one enters active stage two without restarting timer")
	var stage = board._component_stage
	check(stage._exercise.sentence == ex.sentence and stage._exercise.tokens[0].id == "d3-t1", "same snapshot and stable tokens shown")
	var bank_s: Control = stage._bank.get_child(0)
	await process_frame
	var from := bank_s.get_global_transform_with_canvas() * (bank_s.size / 2)
	var target: Control = stage._targets[0]
	var into := target.get_global_transform_with_canvas() * (target.size / 2)
	stage._word_buttons[0].emit_signal("pressed")
	check(stage.workspace.selection == [0, 1], "word button selects its stable token")
	await process_frame
	target = stage._targets[0]
	into = target.get_global_transform_with_canvas() * (target.size / 2)
	_touch(board._drag, 0, from, true)
	var touch_move := InputEventScreenDrag.new()
	touch_move.index = 0
	touch_move.position = into - board._drag.finger_offset
	board._drag._input(touch_move)
	_touch(board._drag, 1, from, true)
	_touch(board._drag, 0, into, false)
	_touch(board._drag, 1, from, false)
	check(stage.workspace.assignments.is_empty(), "touch interruption cancels without placement")
	_mouse(board._drag, from, true)
	_motion(board._drag, into)
	_mouse(board._drag, into, false)
	check(stage.workspace.assignments.size() == 1 and stage.workspace.assignments[0].role == "S", "physical subject placement through mouse drag controller")
	check(stage._targets[0].get_child(0).size.y <= stage._targets[0].custom_minimum_size.y, "placed label fits above the word")
	check(stage._feedback.is_empty() and board._score == 30, "no correctness disclosed before submit")
	stage._undo()
	check(stage.workspace.assignments.is_empty(), "stage undo removes last placement")
	check(_place(stage, "S", 0), "replace after undo")
	stage._reset()
	check(stage.workspace.assignments.is_empty(), "stage reset clears assignments")
	stage._undo()
	check(stage.workspace.assignments.size() == 1, "stage undo restores reset")
	stage._select_token("d3-t2")
	var placed: Control = stage._targets[0].get_child(0)
	check(stage.handle_drop(placed, stage._targets[1]) and stage.workspace.assignments[0].ranges == [[1, 2]], "dragged existing tile repositions in UI")
	stage._undo()
	stage.select_placement(stage._targets[0].get_child(0))
	stage._remove()
	check(stage.workspace.assignments.is_empty(), "selected placed tile is removable")
	stage._undo()
	check(stage.workspace.assignments.size() == 1 and stage.workspace.assignments[0].ranges == [[0, 1]], "removed UI placement can be undone")
	stage._submit()
	var attempt: Dictionary = board.session.snapshot().attempt.stages[1]
	check(board._dialog.visible and not attempt.correct and attempt.original.size() == 1, "submission preserves original partial answers")
	check(attempt.submission_results == [true] and attempt.item_results.size() == ex.components.size(), "original component accuracy recorded")
	stage._submit()
	check(board.session.snapshot().attempt.stages.size() == 2, "duplicate submission rejected")
	board._dialog._choice_nodes["d3-b2"].button_pressed = true
	board._dialog._submit.emit_signal("pressed")
	check(board._dialog.visible and board.session.snapshot().stage == 2, "incorrect justification remains mandatory")
	board._dialog._choice_nodes["d3-a2"].button_pressed = true
	board._dialog._submit.emit_signal("pressed")
	check(board._stage2_locked and board.session.snapshot().stage == 3 and board._stage_label.text.begins_with("STAGE 3"), "justification locks stage two and enters stage three")
	check(stage._locked and board._drag.is_processing_input() and board._stage_index == 3, "locked stage two does not accept placements while stage three is active")
	board.queue_free()
	await process_frame
	var complete = BOARD.instantiate()
	complete.feedback_delay = 0
	root.add_child(complete)
	complete.start_lesson(loaded.data, "dev-level-3", "dev-ex-3", "stage2-complete", true)
	complete._on_drop(complete._tiles[2], complete._socket)
	complete._dialog._choice_nodes["d3-a1"].button_pressed = true
	complete._dialog._submit.emit_signal("pressed")
	var full = complete._component_stage
	check(_place(full, "S", 0), "place main subject")
	check(_place(full, "V", 1), "place main verb")
	check(_place(full, "A", 2, 5), "place multiword adverbial")
	check(full._word_buttons[3].get_theme_stylebox("normal").border_width_bottom == 2, "phrase coverage remains visible before submission")
	full._scope_picker.select(1)
	full._scope_changed(1)
	check(_place(full, "S", 3) and _place(full, "V", 4) and _place(full, "A", 5), "place repeated child-scope roles")
	full._submit()
	check(complete.session.snapshot().attempt.stages[1].correct and complete._score == 50, "complete authored set validates and earns stage points")
	complete._dialog._choice_nodes["d3-a2"].button_pressed = true
	complete._dialog._submit.emit_signal("pressed")
	check(complete._score == 60 and complete.session.snapshot().stage == 3, "first-correct stage two reasoning advances once")
	complete.queue_free()
	await process_frame
	var long_ex: Dictionary = ex.duplicate(true)
	long_ex.tokens = []
	for i in range(40): long_ex.tokens.append({"id": "long-%d" % i, "text": "word"})
	long_ex.scopes = [{"id": "long-scope", "kind": "independent", "ranges": [[0, 40]]}]
	var long_stage = STAGE.new()
	root.add_child(long_stage)
	long_stage.size = Vector2(300, 400)
	long_stage.setup(long_ex)
	for frame in range(4): await process_frame
	var bar: VScrollBar = long_stage._scroll.get_v_scroll_bar()
	check(bar.max_value > bar.page, "long sentence produces a scrollable token board")
	long_stage._scroll.scroll_vertical = int(bar.max_value - bar.page)
	await process_frame
	long_stage._select_token("long-39")
	for frame in range(3): await process_frame
	check(long_stage.workspace.selection == [39, 40] and long_stage._scroll.scroll_vertical > 0, "selection uses stable IDs and preserves scroll")
	long_stage._scroll.scroll_vertical = 0
	long_stage._select_token("long-0")
	check(long_stage.workspace.selection == [0, 40], "a long phrase spans repeated words across wrapped rows")
	long_stage._reset()
	long_stage._select_token("long-0")
	long_stage._add_segment()
	long_stage._select_token("long-2")
	check(long_stage.handle_drop(long_stage._bank.get_child(1), long_stage._targets[2]) and long_stage._targets[0].get_child_count() == 1 and long_stage._targets[2].get_child_count() == 1, "linked segments display labels above each selected part")
	long_stage.queue_free()
	await process_frame
	var app = MAIN.instantiate()
	root.add_child(app)
	if OS.is_debug_build():
		var preview_button = app.screen_router.start_game_button.get_parent().get_node_or_null("DevelopmentPreview")
		check(preview_button != null, "debug menu exposes labeled preview")
		if preview_button:
			preview_button.emit_signal("pressed")
			check(is_instance_valid(app._development_preview) and not app.screen_router.visible, "debug preview opens from project menu")
			app._close_development_preview()
			check(app.screen_router.visible, "preview exit restores project menu")
	app.queue_free()
	for failure in failures: push_error("FAIL: " + failure)
	print("Phase 04: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)


func _place(stage: VBoxContainer, role: String, first: int, last: int = -1) -> bool:
	stage._select_token(stage._exercise.tokens[first].id)
	if last >= 0: stage._select_token(stage._exercise.tokens[last].id)
	var role_index := ["S", "V", "O", "C", "A"].find(role)
	return stage.handle_drop(stage._bank.get_child(role_index), stage._targets[first])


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


func _touch(controller: CanvasLayer, index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	controller._input(event)
