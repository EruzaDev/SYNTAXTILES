extends SceneTree

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const PREVIEW = preload("res://tools/preview/Stage1Preview.tscn")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const STORE = preload("res://src/infrastructure/VersionedStore.gd")
const ARCHIVE = preload("res://src/infrastructure/RoundArchive.gd")
const OUTCOME = preload("res://src/domain/RoundOutcome.gd")
const CONTENT = preload("res://src/domain/ContentValidator.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")
var failures: Array[String] = []
var checks := 0
var lesson: Dictionary
var base := "user://phase05-tests-" + Crypto.new().generate_random_bytes(8).hex_encode()


func _init() -> void:
	call_deferred("run")


func run() -> void:
	lesson = REPO.new().load_bundled("res://data/lessons/development_fixture.json").data
	var board = _new_board("complete")
	var complete_sounds: Array = []
	board.result_sound_requested.connect(func(sound: String) -> void: complete_sounds.append(sound))
	check(SFX.STREAMS.game_loss is AudioStreamMP3 and SFX.STREAMS.game_finish is AudioStreamMP3, "requested result sounds are imported MP3 streams")
	var deadline: int = board._deadline
	_step_to_three(board, false)
	check(board._timer_running and board._deadline == deadline, "single countdown continues through both stages")
	check(board._structure_bank.visible and board._structure_tiles.size() == 4 and board._socket.accepts_tiles, "four structure tiles and socket visible")
	for frame in range(3): await process_frame
	var tile: Control = board._structure_tiles[2]
	var from: Vector2 = tile.get_global_transform_with_canvas() * (tile.size / 2)
	var into: Vector2 = board._socket.get_global_transform_with_canvas() * (board._socket.size / 2)
	_mouse(board._drag, from, true)
	var motion := InputEventMouseMotion.new()
	motion.position = into
	board._drag._input(motion)
	var snap_rect: Rect2 = board._socket.get_global_transform_with_canvas() * board._socket.tile_content_rect()
	check(board._drag._preview.get_rect().is_equal_approx(snap_rect), "structure drag preview aligns with socket content")
	_mouse(board._drag, into, false)
	check(board._dialog.visible and board.session.snapshot().attempt.stages[2].original == "complex", "structure answer recorded before mandatory justification")
	board._on_drop(board._structure_tiles[0], board._socket)
	check(board.session.snapshot().attempt.stages.size() == 3, "duplicate structure drop ignored")
	board._deadline = Time.get_ticks_msec() + 200
	_reason(board, "d3-a3")
	check(board.session.snapshot().state == "review" and board._stage3_locked and not board._timer_running, "third justification stops countdown on entry to final review")
	var review_remaining: float = board._remaining()
	var review_elapsed: float = board.session.snapshot().attempt.elapsed_seconds
	await create_timer(0.35).timeout
	board._process(0)
	check(is_equal_approx(board._remaining(), review_remaining) and board.session.snapshot().state == "review", "time spent in review does not decrease remaining time or cause timeout")
	check(is_equal_approx(board.session.snapshot().attempt.elapsed_seconds, review_elapsed), "review time does not increase recorded elapsed time")
	board._summary_action("check")
	check(board.session.snapshot().state == "completed" and board._outcome.points == 100 and board._outcome.stars == 3, "all-correct final result and completion bonus")
	check(complete_sounds == ["game_finish"], "successful completion requests the finish sound")
	check(board._new_badges.size() == 2 and is_instance_valid(board._summary.find_child("NewBadges", true, false)), "first completion and mastery display newly earned badges")
	var store = STORE.new(base)
	var saved: Dictionary = store.read("attempts", "complete")
	check(saved.ok and saved.data.attempt.status == "completed" and saved.data.attempt.stages.size() == 3, "completed attempt survives reload")
	check(is_equal_approx(saved.data.attempt.elapsed_seconds, review_elapsed) and is_equal_approx(saved.data.attempt.remaining_seconds, review_remaining), "saved timing excludes time in final review")
	var progress: Dictionary = store.read("progress", "dev-lesson")
	check(progress.ok and progress.data.levels["dev-level-3"].best_points == 100 and progress.data.levels["dev-level-3"].rewards.size() == 3, "best score and rewards saved")
	var generation: int = progress.generation
	board._summary_action("check")
	check(complete_sounds == ["game_finish"], "duplicate finalization cannot repeat the result sound")
	check(board._new_badges.size() == 2, "duplicate finalization does not duplicate badges")
	check(STORE.new(base).read("progress", "dev-lesson").generation == generation, "duplicate check cannot grant rewards again")
	check(ARCHIVE.new(base).save(board.session.snapshot().attempt, board._outcome, 70).ok, "replaying saved attempt is idempotent")
	check(STORE.new(base).read("progress", "dev-lesson").generation == generation, "archive retry does not duplicate rewards")
	var crash_base := base + "-interrupted"
	check(STORE.new(crash_base).write("attempts", "complete", saved.data).ok, "simulate interrupted progress update")
	check(ARCHIVE.new(crash_base).reconcile().ok and STORE.new(crash_base).read("progress", "dev-lesson").data.levels["dev-level-3"].best_points == 100, "restart reconciles a saved attempt without duplicate rewards")
	check(STORE.new(crash_base).read("progress", "dev-lesson").data.earned_badges.size() == 2, "recovery restores earned badges from the archived lesson context")
	check(board._next_level() == "dev-level-4", "passing score unlocks configured next level")
	board.queue_free()
	await process_frame
	var mixed = _new_board("mixed")
	var replay_sounds: Array = []
	mixed.result_sound_requested.connect(func(sound: String) -> void: replay_sounds.append(sound))
	_step_to_three(mixed, true)
	mixed._on_drop(mixed._structure_tiles[0], mixed._socket)
	check(mixed.session.snapshot().attempt.stages[2].original == "simple" and mixed.session.snapshot().attempt.stages[2].correction == "complex", "incorrect structure and correction kept separately")
	_reason(mixed, "d3-b3")
	check(mixed.session.snapshot().state == "justification" and mixed._dialog.visible, "failed third justification stays mandatory")
	_reason(mixed, "d3-a3")
	mixed._summary_action("check")
	check(mixed._outcome.points == 20 and mixed._outcome.stars == 0 and mixed._outcome.correct_stages == 0, "mixed mistakes and retries never receive first-answer credit")
	check(mixed.session.snapshot().attempt.stages[2].justification_attempts.size() == 2, "reason retry history retained")
	check(mixed._next_level() == "dev-level-4", "previously unlocked level stays unlocked after a lower score")
	check(replay_sounds == ["game_finish"], "replay with an already unlocked next level requests finish sound")
	var low_archive = ARCHIVE.new(base + "-low")
	check(low_archive.save(mixed.session.snapshot().attempt, mixed._outcome, 70).ok and not low_archive.is_next_unlocked("dev-lesson", "dev-level-3"), "low score alone does not unlock next level")
	check(STORE.new(base).read("progress", "dev-lesson").data.levels["dev-level-3"].best_points == 100, "lower retry cannot overwrite best score")
	mixed.queue_free()
	await process_frame
	var failed = _new_board("failed")
	failed._archive = ARCHIVE.new(base + "-no-unlock")
	var fail_sounds: Array = []
	failed.result_sound_requested.connect(func(sound: String) -> void: fail_sounds.append(sound))
	_step_to_three(failed, true)
	failed._on_drop(failed._structure_tiles[0], failed._socket)
	_reason(failed, "d3-a3")
	failed._summary_action("check")
	check(failed._next_level().is_empty() and fail_sounds == ["game_loss"], "below-threshold result without an unlocked next level requests loss sound")
	failed.queue_free()
	await process_frame
	var timeout = _new_board("timeout")
	var timeout_sounds: Array = []
	timeout.result_sound_requested.connect(func(sound: String) -> void: timeout_sounds.append(sound))
	timeout._deadline = Time.get_ticks_msec() - 1
	timeout._on_drop(timeout._tiles[2], timeout._socket)
	var timed: Dictionary = STORE.new(base).read("attempts", "timeout")
	check(timeout.session.snapshot().state == "timed_out" and timed.ok and timed.data.attempt.status == "timed_out", "late answer loses race to recorded timeout")
	check(timeout.session.snapshot().attempt.stages.is_empty() and timeout._summary != null, "timeout offers learning review without recording late answer")
	timeout._timeout()
	check(timeout_sounds == ["game_loss"], "timeout requests loss sound exactly once")
	var retried := []
	timeout.restart_requested.connect(func(id: String) -> void: retried.append(id))
	timeout._summary_action("retry")
	check(retried == ["dev-level-3"], "timeout offers retry of same level")
	timeout.queue_free()
	await process_frame
	var late_reason = _new_board("reason-timeout")
	_step_to_three(late_reason, false)
	late_reason._on_drop(late_reason._structure_tiles[2], late_reason._socket)
	late_reason._deadline = Time.get_ticks_msec() - 1
	_reason(late_reason, "d3-a3")
	check(late_reason.session.snapshot().state == "timed_out" and not late_reason._outcome.complete, "timeout wins if final justification is submitted after expiry")
	late_reason.queue_free()
	await process_frame
	var feedback = _new_board("review-feedback")
	_step_to_three(feedback, false)
	feedback._on_drop(feedback._structure_tiles[2], feedback._socket)
	feedback.feedback_delay = 0.2
	feedback._deadline = Time.get_ticks_msec() + 100
	_reason(feedback, "d3-a3")
	check(feedback.session.snapshot().state == "review" and not feedback._timer_running, "timer freezes immediately before success feedback delay")
	await create_timer(0.3).timeout
	check(feedback._stage3_locked and feedback.session.snapshot().state == "review", "feedback delay cannot time out an accepted final justification")
	feedback.queue_free()
	await process_frame
	var pause = _new_board("pause")
	var before: float = pause._remaining()
	pause._toggle_pause()
	await create_timer(0.05).timeout
	check(absf(pause._remaining() - before) < 0.03, "configured manual pause suspends monotonic countdown")
	pause._on_drop(pause._tiles[2], pause._socket)
	check(pause.session.snapshot().attempt.stages.is_empty(), "paused input cannot submit")
	pause._toggle_pause()
	check(pause._timer_running and pause._paused_at == 0, "resume continues same countdown")
	pause._timer_policy.pause_in_background = true
	pause._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var background_time: float = pause._remaining()
	await create_timer(0.05).timeout
	check(absf(pause._remaining() - background_time) < 0.03, "configured background pause suspends countdown")
	pause._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(pause._paused_at == 0, "returning from background resumes countdown")
	pause.queue_free()
	await process_frame
	var running_pause = _new_board("running-pause")
	running_pause._timer_policy.pause_on_pause = false
	running_pause._toggle_pause()
	running_pause._deadline = Time.get_ticks_msec() - 1
	running_pause._process(0)
	var retry_while_paused := []
	running_pause.restart_requested.connect(func(id: String) -> void: retry_while_paused.append(id))
	running_pause._summary_action("retry")
	check(running_pause.session.snapshot().state == "timed_out" and retry_while_paused.size() == 1, "timeout while paused still exposes review and retry")
	running_pause.queue_free()
	await process_frame
	var custom := {"stage_points": 7, "justification_points": 3, "completion_bonus": 5, "star_thresholds": [10, 20, 30]}
	check(OUTCOME.calculate(saved.data.attempt, custom).points == 35 and OUTCOME.calculate(saved.data.attempt, custom).stars == 3, "configurable scoring and star thresholds")
	var invalid: Dictionary = lesson.duplicate(true)
	invalid.settings.scoring = {"star_thresholds": [50, 50, 90]}
	check(not CONTENT.new().validate(invalid).is_empty(), "invalid scoring configuration rejected")
	var preview = PREVIEW.instantiate()
	root.add_child(preview)
	var old_id: String = preview._board.session.snapshot().attempt.attempt_id
	preview._board._timeout()
	preview._board._summary_action("retry")
	check(preview._board.session.snapshot().attempt.attempt_id != old_id, "retry creates unique attempt ID")
	preview.queue_free()
	for failure in failures: push_error("FAIL: " + failure)
	print("Phase 05: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func _new_board(id: String) -> Control:
	var board = BOARD.instantiate()
	board.feedback_delay = 0
	board.storage_base = base
	root.add_child(board)
	check(board.start_lesson(lesson, "dev-level-3", "dev-ex-3", id, true).ok, "round starts: " + id)
	return board


func _step_to_three(board: Control, mixed: bool) -> void:
	board._on_drop(board._tiles[0 if mixed else 2], board._socket)
	_reason(board, "d3-a1")
	var assignments: Array = [] if mixed else board._exercise.components.duplicate(true)
	board._submit_components(assignments)
	_reason(board, "d3-b2" if mixed else "d3-a2")
	if mixed: _reason(board, "d3-a2")


func _reason(board: Control, id: String) -> void:
	board._dialog._choice_nodes[id].button_pressed = true
	board._dialog._submit.emit_signal("pressed")


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)


func _mouse(controller: CanvasLayer, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	controller._input(event)
