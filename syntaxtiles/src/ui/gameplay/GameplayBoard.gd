extends Control

signal exit_requested
signal stage_two_entered
signal stage_three_entered
signal restart_requested(level_id: String)
signal result_sound_requested(sound_name: String)

const SESSION = preload("res://src/application/RoundSession.gd")
const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const SOCKET = preload("res://src/ui/components/TileSocket.tscn")
const BOARD = preload("res://src/ui/components/SentenceBoard.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const ICON = preload("res://src/ui/components/IconButton.tscn")
const PROGRESS_TRAY = preload("res://src/ui/components/StageProgressTray.tscn")
const DRAG = preload("res://src/ui/interaction/DragController.tscn")
const DIALOG = preload("res://src/ui/gameplay/JustificationDialog.tscn")
const COMPONENT_STAGE = preload("res://src/ui/gameplay/ComponentStage.gd")
const SUMMARY = preload("res://src/ui/gameplay/RoundSummary.gd")
const OUTCOME = preload("res://src/domain/RoundOutcome.gd")
const ARCHIVE = preload("res://src/infrastructure/RoundArchive.gd")
const OVERLAY = preload("res://src/ui/gameplay/GameOverlay.gd")
const PROGRESSION = preload("res://src/domain/StudentProgression.gd")
const BADGES = preload("res://src/domain/BadgeProgression.gd")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")
const MUSIC = preload("res://src/ui/components/MusicPlayer.gd")
const BACKGROUND = preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const ANIMATED_BG = preload("res://src/ui/components/AnimatedMeadowBackground.tscn")
const ART := {"independent": "res://assets/clauses/glossy_independent_clause_tile.png", "dependent": "res://assets/clauses/glossy_purple_dependent_clause_tile.png", "both": "res://assets/clauses/ic_dc_both_tile.png"}
const STRUCTURE_ART := {"simple": "res://assets/structures/glossy_sapphire_simple_syntax_tile.png", "compound": "res://assets/structures/compound_trimmed.png", "complex": "res://assets/structures/complex_sentence_structure_badge.png", "compound_complex": "res://assets/structures/glossy_compound_complex_puzzle_tile.png"}

@export var feedback_delay := 0.7
var session = SESSION.new()
var _exercise: Dictionary = {}
var _locked := false
var _active := false
var _epoch := 0
var _deadline := 0
var _score := 0
var _socket: Control
var _slot_tile: Control
var _slot_hint: Label
var _tiles: Array[Control] = []
var _drag: CanvasLayer
var _dialog: CanvasLayer
var _sentence: Label
var _notice: Label
var _timer_label: Label
var _score_label: Label
var _stage_label: Label
var _timer_running := false
var _preview_badge: Label
var _progress_labels: Array[Label] = []
var _level_label: Label
var _stage_points := 20
var _justification_points := 10
var _stage_index := 1
var _stage2_locked := false
var _stack: VBoxContainer
var _board: Control
var _clause_bank: Control
var _component_stage: VBoxContainer
var _structure_bank: GridContainer
var _structure_tiles: Array[Control] = []
var _stage3_locked := false
var _summary: VBoxContainer
var _lesson: Dictionary = {}
var _level_id := ""
var _preview := false
var _round_ms := 0
var _paused_at := 0
var _pause_sources := {}
var _timer_policy := {}
var _scoring := {}
var _outcome := {}
var _archive
var _save_error := ""
var storage_base := ""
var _pause_button: TextureButton
var _manual_paused := false
var _overlay: CanvasLayer
var _new_unlock := false
var _new_badges: Array = []
var _result_sound_played := false
var _tray: Control
var _upper_space: Control
var _lower_space: Control
var _board_margin: MarginContainer
var _edge_glow: Control
var _edge_glow_color: Color = Color(0.16, 0.88, 0.42, 0.0)
var _edge_glow_alpha: float = 0.0
var _shake_time: float = 0.0
var _shake_strength: float = 0.0
var _awaiting_continue: bool = false
var _continue_callback: Callable = Callable()
var _continue_banner: PanelContainer


func _ready() -> void:
	_build()


func start_lesson(lesson: Dictionary, level_id: String, exercise_id: String, attempt_id: String, preview: bool = false) -> Dictionary:
	var result: Dictionary = session.start(lesson, level_id, exercise_id, attempt_id, preview)
	if not result.ok: return result
	_lesson = lesson.duplicate(true)
	_level_id = level_id
	_preview = preview
	_scoring = lesson.settings.get("scoring", {}).duplicate(true) if lesson.settings.get("scoring", {}) is Dictionary else {}
	_timer_policy = lesson.settings.get("timer_policy", {}).duplicate(true) if lesson.settings.get("timer_policy", {}) is Dictionary else {}
	_archive = ARCHIVE.new(storage_base if not storage_base.is_empty() else ("user://development_rounds" if preview else "user://store"))
	var recovery: Dictionary = _archive.reconcile()
	_exercise = session.snapshot().exercise
	_sentence.text = _exercise.sentence
	if Engine.get_meta("syntaxtiles_large_text", false): _sentence.add_theme_font_size_override("font_size", 22)
	call_deferred("_fit_sentence_view")
	var scoring: Variant = lesson.settings.get("scoring", {})
	if scoring is Dictionary:
		if scoring.get("stage_points", 20) is int or scoring.get("stage_points", 20) is float: _stage_points = maxi(0, int(scoring.get("stage_points", 20)))
		if scoring.get("justification_points", 10) is int or scoring.get("justification_points", 10) is float: _justification_points = maxi(0, int(scoring.get("justification_points", 10)))
	for index in range(lesson.levels.size()):
		if lesson.levels[index].level_id == level_id: _level_label.text = "LEVEL %d\nROUND 1 / 3" % (index + 1)
	_preview_badge.visible = preview
	_notice.text = "Lift a tile into the clause slot." if recovery.ok else "Saved progress needs attention: " + str(recovery.get("error", "unknown error"))
	_round_ms = int(lesson.settings.round_seconds * 1000)
	_deadline = Time.get_ticks_msec() + _round_ms
	_timer_running = true
	_active = true
	_drag.set_interaction_enabled(true)
	return result


func _unhandled_key_input(event: InputEvent) -> void:
	if _awaiting_continue and (event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER])):
		_consume_continue()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("ui_cancel"): return
	if _dialog.visible:
		get_viewport().set_input_as_handled()
		return
	if _overlay.visible:
		if _overlay.kind == "pause": _toggle_pause()
		elif _overlay.kind == "exit": _cancel_exit()
		get_viewport().set_input_as_handled()
		return
	_exit()
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _awaiting_continue:
		return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_consume_continue()
		get_viewport().set_input_as_handled()


func _wait_for_continue(prompt_text: String, next_cb: Callable) -> void:
	if feedback_delay <= 0.0 or DisplayServer.get_name() == "headless":
		if next_cb.is_valid():
			next_cb.call()
		return
	_awaiting_continue = true
	_continue_callback = next_cb
	if is_instance_valid(_notice):
		_notice.visible = false
	if is_instance_valid(_continue_banner):
		var lbl: Label = _continue_banner.get_node_or_null("Label")
		if is_instance_valid(lbl):
			lbl.text = prompt_text
		_continue_banner.visible = true


func _consume_continue() -> void:
	if not _awaiting_continue:
		return
	_awaiting_continue = false
	if is_instance_valid(_continue_banner):
		_continue_banner.visible = false
	if is_instance_valid(_notice):
		_notice.visible = true
	SFX.play(self, "click", 0.05)
	var cb := _continue_callback
	_continue_callback = Callable()
	if cb.is_valid():
		cb.call()


func _trigger_answer_fx(correct: bool) -> void:
	# Haptic vibration on Android/mobile + subtle screen shake on desktop
	if DisplayServer.get_name() != "headless":
		Input.vibrate_handheld(45 if correct else 130)
	_edge_glow_color = Color(0.14, 0.88, 0.42, 1.0) if correct else Color(0.96, 0.20, 0.20, 1.0)
	_edge_glow_alpha = 0.72 if correct else 0.82
	if is_instance_valid(_edge_glow):
		_edge_glow.queue_redraw()
	if not bool(Engine.get_meta("syntaxtiles_reduced_motion", false)):
		_shake_time = 0.14 if correct else 0.28
		_shake_strength = 2.0 if correct else 6.0


func _process(delta: float) -> void:
	if _edge_glow_alpha > 0.005:
		_edge_glow_alpha = maxf(0.0, _edge_glow_alpha - delta * 1.15)
		if is_instance_valid(_edge_glow):
			_edge_glow.queue_redraw()
	if _shake_time > 0.0 and is_instance_valid(_board_margin):
		_shake_time = maxf(0.0, _shake_time - delta)
		if _shake_time <= 0.0:
			_board_margin.position = Vector2.ZERO
		else:
			var mag := _shake_strength * (_shake_time / 0.28)
			_board_margin.position = Vector2(randf_range(-mag, mag), randf_range(-mag * 0.5, mag * 0.5))
	if not _timer_running: return
	var remaining := maxi(0, ceili(_remaining()))
	_timer_label.text = "%02d:%02d" % [remaining / 60, remaining % 60]
	if remaining == 0:
		_timeout()


func _timeout() -> void:
	if not _timer_running: return
	_record_clock()
	_timer_running = false
	_active = false
	_manual_paused = false
	_awaiting_continue = false
	_continue_callback = Callable()
	if is_instance_valid(_continue_banner): _continue_banner.visible = false
	_pause_sources.clear()
	_paused_at = 0
	_pause_button.disabled = true
	_epoch += 1
	var interrupted: Dictionary = session.interrupt("timed_out")
	if not interrupted.ok: return
	_play_result_sound("game_loss")
	_drag.set_interaction_enabled(false)
	_dialog.visible = false
	if is_instance_valid(_component_stage): _component_stage.set_locked(true)
	_notice.text = "Time is up. This attempt is incomplete."
	_save_attempt()
	_show_review(true)
	_overlay.present("timeout", "Time Up", "This attempt is incomplete. Review your answers and retry when you are ready.", [["Review Answers", "review"]])


func _on_drop(tile: Control, target: Control) -> void:
	if _manual_paused: return
	if _expired():
		_timeout()
		return
	if _stage_index == 2:
		if _active and not _stage2_locked and is_instance_valid(_component_stage): _component_stage.handle_drop(tile, target)
		return
	if not _active or (_stage_index == 1 and _locked) or (_stage_index == 3 and _stage3_locked) or target != _socket or not _socket.accepts_tiles: return
	if _stage_index == 3 and tile.tile_id not in STRUCTURE_ART: return
	if _stage_index == 1 and tile.tile_id not in ART: return
	var result: Dictionary = session.submit_answer(tile.tile_id)
	if not result.ok: return
	_active = false
	_epoch += 1
	var expected_epoch := _epoch
	_socket.accepts_tiles = false
	_drag.set_interaction_enabled(false)
	for item in _tiles + _structure_tiles: item.interaction_enabled = false
	_show_slot(tile.tile_id, "correct" if result.feedback.correct else "incorrect")
	_trigger_answer_fx(bool(result.feedback.correct))
	MUSIC.duck(self, 0.85)
	SFX.play(self, "correct" if result.feedback.correct else "wrong")
	_notice.text = "Correct!" if result.feedback.correct else "Not quite. The correct tile is shown."
	if result.feedback.correct:
		_score += _stage_points
		_update_score()
	var open_justify := func() -> void:
		if expected_epoch != _epoch: return
		_show_slot(str(result.feedback.correction), "correct")
		var question: Dictionary = {}
		for entry in _exercise.justifications:
			if int(entry.stage) == _stage_index: question = entry
		var context: Dictionary = session.snapshot().attempt.stages[-1].duplicate(true)
		context.sentence = _exercise.sentence
		_dialog.present(question, result.feedback.correct, context)
	if feedback_delay > 0.0 and DisplayServer.get_name() != "headless":
		if not result.feedback.correct:
			await get_tree().create_timer(0.45).timeout
			if expected_epoch != _epoch: return
			_show_slot(str(result.feedback.correction), "correct")
		_wait_for_continue("Tap anywhere to continue →", open_justify)
	else:
		open_justify.call()


func _on_justification(choice_id: String) -> void:
	if _manual_paused: return
	if _expired():
		_timeout()
		return
	if not _dialog.visible or (_stage_index == 1 and _locked) or (_stage_index == 2 and _stage2_locked) or (_stage_index == 3 and _stage3_locked): return
	var current_stage := _stage_index
	var result: Dictionary = session.submit_justification(choice_id)
	if not result.ok: return
	_trigger_answer_fx(bool(result.feedback.correct))
	MUSIC.duck(self, 0.75)
	SFX.play(self, "correct" if result.feedback.correct else "wrong")
	_dialog.show_feedback(result.feedback.correct, result.feedback.hint)
	if not result.feedback.correct: return
	if current_stage == 3:
		# The session has entered review; freeze before the feedback animation can
		# consume time or race a timeout. Keep the frozen instant for persistence.
		if _paused_at == 0: _paused_at = Time.get_ticks_msec()
		_record_clock()
		_timer_running = false
		_pause_button.disabled = true
		var remaining := maxi(0, ceili(_remaining()))
		_timer_label.text = "%02d:%02d" % [remaining / 60, remaining % 60]
	var attempts: Array = session.snapshot().attempt.stages[current_stage - 1].justification_attempts
	if attempts.size() == 1:
		_score += _justification_points
		_update_score()
	var expected_epoch := _epoch
	if feedback_delay > 0: await get_tree().create_timer(feedback_delay).timeout
	if expected_epoch != _epoch: return
	_dialog.visible = false
	if current_stage == 3:
		_stage3_locked = true
		_show_slot(str(session.snapshot().attempt.stages[2].correction), "locked")
		_show_review(false)
		return
	if current_stage == 2:
		_enter_stage_three()
		return
	_locked = true
	_show_slot(str(session.snapshot().attempt.stages[0].correction), "locked")
	_enter_stage_two()


func _enter_stage_two() -> void:
	_stage_index = 2
	_stage_label.text = "STAGE 2 • IDENTIFY COMPONENTS"
	_level_label.text = _level_label.text.replace("ROUND 1 / 3", "ROUND 2 / 3")
	_progress_labels[0].text = "1. CLAUSES\n" + str(session.snapshot().attempt.stages[0].correction).replace("_", " ").capitalize()
	if get_viewport_rect().size.y < 820:
		for slot in _tray.get_children(): slot.custom_minimum_size.y = 48
	_progress_labels[1].text = "2. PARTS\nACTIVE"
	_tray.get_child(0).set_highlight(false)
	_tray.get_child(1).set_highlight(true)
	_board.visible = false
	_socket.visible = false
	_clause_bank.visible = false
	_upper_space.visible = false
	_lower_space.visible = false
	_notice.text = "Tap words to select, then drag a role tile onto them to color-code."
	_component_stage = COMPONENT_STAGE.new()
	_component_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stack.add_child(_component_stage)
	_component_stage.setup(_exercise)
	_component_stage.submit_requested.connect(_submit_components)
	_active = true
	_drag.set_interaction_enabled(true)
	stage_two_entered.emit()


func _submit_components(assignments: Array) -> void:
	if _manual_paused: return
	if _expired():
		_timeout()
		return
	if _stage_index != 2 or not _active or _stage2_locked: return
	var result: Dictionary = session.submit_answer(assignments)
	if not result.ok: return
	_active = false
	_epoch += 1
	var expected_epoch := _epoch
	_drag.set_interaction_enabled(false)
	_component_stage.set_locked(true)
	_component_stage.show_feedback(assignments, result.feedback.submission_results)
	_trigger_answer_fx(bool(result.feedback.correct))
	MUSIC.duck(self, 0.85)
	SFX.play(self, "correct" if result.feedback.correct else "wrong")
	_notice.text = "Correct!" if result.feedback.correct else "Review the corrected labels."
	if result.feedback.correct:
		_score += _stage_points
		_update_score()
	var open_s2_justify := func() -> void:
		if expected_epoch != _epoch: return
		_component_stage.show_correction(result.feedback.correction)
		var question: Dictionary = {}
		for entry in _exercise.justifications:
			if int(entry.stage) == 2: question = entry
		var context: Dictionary = session.snapshot().attempt.stages[-1].duplicate(true)
		context.sentence = _exercise.sentence
		_dialog.present(question, result.feedback.correct, context)
	if feedback_delay > 0.0 and DisplayServer.get_name() != "headless":
		if not result.feedback.correct:
			await get_tree().create_timer(0.5).timeout
			if expected_epoch != _epoch: return
			_component_stage.show_correction(result.feedback.correction)
		_wait_for_continue("Tap anywhere to continue →", open_s2_justify)
	else:
		open_s2_justify.call()


func _enter_stage_three() -> void:
	_stage2_locked = true
	_stage_index = 3
	_active = true
	_component_stage.visible = false
	_board.visible = true
	_upper_space.visible = true
	_lower_space.visible = true
	_socket.visible = true
	_socket.accepts_tiles = true
	_socket.wooden_frame = true
	_socket.set_feedback_state("")
	_socket.queue_redraw()
	_socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var compact_s3 := get_viewport_rect().size.y < 700
	# Match the wide structure artwork's aspect ratio inside the 8 px frame.
	_socket.custom_minimum_size = Vector2(104, 72) if compact_s3 else Vector2(116, 80)
	if compact_s3:
		_board.custom_minimum_size.y = 160
		_stack.add_theme_constant_override("separation", 3)
		for tile in _structure_tiles: tile.custom_minimum_size = Vector2(115, 50)
	_slot_tile.visible = false
	_slot_hint.text = "Drop Tile"
	_slot_hint.add_theme_font_size_override("font_size", 12 if compact_s3 else 13)
	_slot_hint.visible = true
	_structure_bank.visible = true
	for tile in _structure_tiles: tile.interaction_enabled = true
	_drag.set_interaction_enabled(true)
	_stage_label.text = "STAGE 3 • SENTENCE STRUCTURE"
	_level_label.text = _level_label.text.replace("ROUND 2 / 3", "ROUND 3 / 3")
	_progress_labels[1].text = "2. PARTS\nLOCKED"
	_progress_labels[2].text = "3. STRUCTURE\nACTIVE"
	_tray.get_child(1).set_highlight(false)
	_tray.get_child(2).set_highlight(true)
	_notice.text = "Clauses: %s • Drag a tile into the slot." % str(session.snapshot().attempt.stages[0].correction).capitalize()
	stage_three_entered.emit()


func _on_tile_selected(tile: Control) -> void:
	if _stage_index == 2 and is_instance_valid(_component_stage): _component_stage.select_placement(tile)


func _show_slot(id: String, state: String) -> void:
	if not ART.has(id) and not STRUCTURE_ART.has(id): return
	_slot_hint.visible = false
	_socket.set_feedback_state(state)
	_slot_tile.artwork = ART.get(id, STRUCTURE_ART.get(id, ""))
	_slot_tile.set_visual_state(state)
	_slot_tile.visible = true


func _fit_sentence_view() -> void:
	if not is_instance_valid(_board) or not is_instance_valid(_sentence): return
	var margin: Control = _board.get_node("Margin")
	margin.offset_bottom = -45
	var available_height := maxf(1.0, _board.size.y - margin.offset_top - 45.0)
	var available_width := maxf(1.0, _board.size.x + margin.offset_right - margin.offset_left)
	var font: Font = _sentence.get_theme_font("font")
	if font == null: return
	_sentence.add_theme_constant_override("line_spacing", 0)
	var maximum := 22 if Engine.get_meta("syntaxtiles_large_text", false) else 17
	var word_break := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var smart_break := word_break | TextServer.BREAK_GRAPHEME_BOUND
	for font_size in range(maximum, 0, -1):
		var words := font.get_multiline_string_size(_sentence.text, HORIZONTAL_ALIGNMENT_CENTER, available_width, font_size, -1, word_break)
		var smart := font.get_multiline_string_size(_sentence.text, HORIZONTAL_ALIGNMENT_CENTER, available_width, font_size, -1, smart_break)
		if maxf(words.y, smart.y) <= available_height - 2.0 or font_size == 1:
			_sentence.add_theme_font_size_override("font_size", font_size)
			break
	call_deferred("_verify_sentence_fit")


func _verify_sentence_fit() -> void:
	if not is_instance_valid(_sentence): return
	var viewport: Control = _sentence.get_parent()
	var lines := _sentence.get_line_count()
	var actual_height := lines * _sentence.get_line_height() + maxi(0, lines - 1) * _sentence.get_theme_constant("line_spacing")
	var font_size := _sentence.get_theme_font_size("font_size")
	if actual_height > viewport.size.y and font_size > 1:
		_sentence.add_theme_font_size_override("font_size", font_size - 1)
		call_deferred("_verify_sentence_fit")


func _update_score() -> void:
	_score_label.text = "★ %d" % _score


func _remaining() -> float:
	var now := _paused_at if _paused_at > 0 else Time.get_ticks_msec()
	return maxf(0.0, float(_deadline - now) / 1000.0)


func _expired() -> bool:
	return _timer_running and _remaining() <= 0.0


func _record_clock() -> void:
	var remaining := _remaining()
	session.record_elapsed(float(_round_ms) / 1000.0 - remaining, remaining)


func _set_clock_pause(source: String, pause: bool) -> void:
	if not _timer_running: return
	if pause:
		if _pause_sources.is_empty(): _paused_at = Time.get_ticks_msec()
		_pause_sources[source] = true
	else:
		_pause_sources.erase(source)
		if _pause_sources.is_empty() and _paused_at > 0:
			_deadline += Time.get_ticks_msec() - _paused_at
			_paused_at = 0


func _toggle_pause() -> void:
	if _dialog.visible or not _timer_running: return
	if _expired():
		_timeout()
		return
	_manual_paused = not _manual_paused
	_pause_button.label = "Resume" if _manual_paused else "Pause"
	if _timer_policy.get("pause_on_pause", true): _set_clock_pause("manual", _manual_paused)
	_drag.set_interaction_enabled(not _manual_paused and _active)
	if _stage_index == 2 and is_instance_valid(_component_stage) and not _stage2_locked:
		_component_stage.set_locked(_manual_paused or not _active)
	if is_instance_valid(_summary): _summary.visible = not _manual_paused
	_notice.text = "Paused" if _manual_paused else "Continue your round."
	if _manual_paused: _overlay.present("pause", "Game Paused", "Your placements are safe. Resume or return to the map.", [["Resume Game", "resume"], ["Exit Level", "exit"]])
	else: _overlay.dismiss()


func _notification(what: int) -> void:
	if not is_node_ready() or not _timer_running: return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _timer_policy.get("pause_in_background", false):
		_set_clock_pause("focus", true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _timer_policy.get("pause_in_background", false):
		_set_clock_pause("focus", false)
	elif what == NOTIFICATION_APPLICATION_PAUSED and _timer_policy.get("pause_in_background", false):
		_set_clock_pause("application", true)
	elif what == NOTIFICATION_APPLICATION_RESUMED and _timer_policy.get("pause_in_background", false):
		_set_clock_pause("application", false)


func _show_review(incomplete: bool) -> void:
	_active = false
	_drag.set_interaction_enabled(false)
	_socket.visible = false
	_board.visible = false
	_clause_bank.visible = false
	_structure_bank.visible = false
	_upper_space.visible = false
	_lower_space.visible = false
	if is_instance_valid(_component_stage): _component_stage.visible = false
	_stage_label.text = "TIME'S UP • LEARNING REVIEW" if incomplete else "FINAL REVIEW"
	_notice.text = "Time is up. This attempt is incomplete." if incomplete else "Review your answers before finishing."
	_progress_labels[2].text = "3. STRUCTURE\nLOCKED" if not incomplete else "3. STRUCTURE\nINCOMPLETE"
	if not is_instance_valid(_summary):
		_summary = SUMMARY.new()
		_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_stack.add_child(_summary)
		_summary.action_requested.connect(_summary_action)
	_summary.visible = true
	_summary.show_review(_exercise, session.snapshot().attempt, _remaining(), incomplete)
	if not _save_error.is_empty(): _notice.text = "Save failed: " + _save_error


func _summary_action(action: String) -> void:
	if _manual_paused: return
	if action == "retry":
		if not _save_error.is_empty() and not _save_attempt(): return
		restart_requested.emit(_level_id)
	elif action == "next":
		if not _save_error.is_empty() and not _save_attempt(): return
		var next := _next_level()
		if not next.is_empty(): restart_requested.emit(next)
	elif action == "check":
		_finalize()


func _finalize() -> void:
	if _expired():
		_timeout()
		return
	if session.snapshot().state == "review":
		_record_clock()
		if not session.finalize().ok: return
		_timer_running = false
		_pause_button.disabled = true
	elif session.snapshot().state != "completed": return
	if not _save_attempt():
		_notice.text = "Save failed: " + _save_error + ". Press Check Answers to retry."
		return
	_score = int(_outcome.points)
	_update_score()
	_stage_label.text = "RESULTS"
	_notice.text = "Round complete!"
	var next := _next_level()
	var passed := int(_outcome.points) >= int(_scoring.get("unlock_points", 70))
	_play_result_sound("game_finish" if passed or not next.is_empty() else "game_loss")
	_summary.show_results(_outcome, not next.is_empty(), "Next level unlocked!" if _new_unlock and not next.is_empty() and next != _level_id else "", _new_badges)


func _play_result_sound(sound_name: String) -> void:
	if _result_sound_played: return
	_result_sound_played = true
	result_sound_requested.emit(sound_name)
	SFX.play(self, sound_name)


func _save_attempt() -> bool:
	var attempt: Dictionary = session.snapshot().attempt
	_outcome = OUTCOME.calculate(attempt, _scoring)
	var prior: Dictionary = _archive._store.read("progress", attempt.lesson_id)
	var previous_badges: Array = BADGES.evaluate(_lesson, prior.data if prior.ok else {})
	var before: bool = _archive.is_next_unlocked(attempt.lesson_id, attempt.level_id)
	var result: Dictionary = _archive.save(attempt, _outcome, int(_scoring.get("unlock_points", 70)), _lesson)
	if result.ok and not before and _archive.is_next_unlocked(attempt.lesson_id, attempt.level_id): _new_unlock = true
	if result.ok and attempt.status == "completed":
		var saved: Dictionary = _archive._store.read("progress", attempt.lesson_id)
		if saved.ok:
			var already := {}
			for badge in previous_badges:
				if badge.earned: already[badge.id] = true
			for badge in _new_badges: already[badge.id] = true
			for badge in BADGES.evaluate(_lesson, saved.data):
				if badge.earned and not already.has(badge.id): _new_badges.append(badge)
	_save_error = "" if result.ok else str(result.get("error", "unknown error"))
	return result.ok


func _next_level() -> String:
	if not _outcome.get("complete", false): return ""
	var saved: Dictionary = _archive._store.read("progress", _lesson.lesson_id)
	if not saved.ok: return ""
	var states: Array = PROGRESSION.levels(_lesson, saved.data)
	for i in range(states.size()):
		if states[i].level_id != _level_id: continue
		if states[i].current and states[i].exercise_id != _exercise.exercise_id: return _level_id
		if i + 1 < states.size() and states[i + 1].unlocked: return states[i + 1].level_id
		# The isolated direct-gameplay fixture deliberately starts at level 3.
		if _preview and _lesson.levels[i].exercises.size() == 1 and i + 1 < states.size() and _archive.is_next_unlocked(_lesson.lesson_id, _level_id): return states[i + 1].level_id
	return ""


func _exit() -> void:
	if _dialog.visible: return
	if _overlay.visible and _overlay.kind == "exit": return
	if _timer_running and _timer_policy.get("pause_on_pause", true): _set_clock_pause("exit", true)
	_drag.set_interaction_enabled(false)
	_overlay.present("exit", "Leave Level?", "Your current attempt will be marked incomplete.", [["Leave Level", "confirm_exit"], ["Stay", "stay"]])


func _cancel_exit() -> void:
	_set_clock_pause("exit", false)
	if _manual_paused:
		_overlay.present("pause", "Game Paused", "Your placements are safe. Resume or return to the map.", [["Resume Game", "resume"], ["Exit Level", "exit"]])
	else:
		_overlay.dismiss()
		_drag.set_interaction_enabled(_active)


func _overlay_action(action: String) -> void:
	match action:
		"resume": _toggle_pause()
		"exit": _exit()
		"stay": _cancel_exit()
		"review": _overlay.dismiss()
		"confirm_exit": _confirm_exit()


func _confirm_exit() -> void:
	_epoch += 1
	_timer_running = false
	_awaiting_continue = false
	_continue_callback = Callable()
	if is_instance_valid(_continue_banner): _continue_banner.visible = false
	_drag.set_interaction_enabled(false)
	if session.snapshot().attempt.get("status") == "active":
		_record_clock()
		session.interrupt("abandoned")
		_save_attempt()
	exit_requested.emit()


func _build() -> void:
	var board_theme := Theme.new()
	board_theme.default_font = STYLE.body_font()
	theme = board_theme
	var background = ANIMATED_BG.instantiate()
	background.name = "AnimatedBackground"
	background.motion_intensity = 0.75
	add_child(background)
	var margin := MarginContainer.new()
	_board_margin = margin
	margin.name = "BoardMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right"]: margin.add_theme_constant_override(key, 16)
	for key in ["margin_top", "margin_bottom"]: margin.add_theme_constant_override(key, 12)
	add_child(margin)
	resized.connect(func() -> void:
		var vw := size.x if size.x > 1.0 else get_viewport_rect().size.x
		var hm := 16 if vw <= 492.0 else int(round((vw - 460.0) * 0.5))
		margin.add_theme_constant_override("margin_left", hm)
		margin.add_theme_constant_override("margin_right", hm))
	var stack := VBoxContainer.new()
	_stack = stack
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.clip_contents = false
	var compact_view := get_viewport_rect().size.y < 700
	stack.add_theme_constant_override("separation", 3 if compact_view else 8)
	margin.add_child(stack)
	_preview_badge = Label.new()
	_preview_badge.text = "DEVELOPMENT PREVIEW • NOT APPROVED"
	_preview_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_badge.add_theme_font_size_override("font_size", 12)
	_preview_badge.add_theme_color_override("font_color", Color("ffffff"))
	_preview_badge.add_theme_color_override("font_shadow_color", Color("231910"))
	_preview_badge.add_theme_constant_override("shadow_offset_x", 2)
	_preview_badge.add_theme_constant_override("shadow_offset_y", 2)
	_preview_badge.visible = false
	stack.add_child(_preview_badge)
	var hud_frame := PanelContainer.new()
	hud_frame.add_theme_stylebox_override("panel", STYLE.svg_frame("top", 6, 3 if compact_view else 5))
	stack.add_child(hud_frame)
	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 4)
	hud_frame.add_child(hud)
	var back = ICON.instantiate()
	back.label = "‹"
	back.pressed.connect(_exit)
	hud.add_child(back)
	_pause_button = BUTTON.instantiate()
	_pause_button.label = "Pause"
	_pause_button.custom_minimum_size = Vector2(58, 36 if compact_view else 40)
	STYLE.style_texture_button(_pause_button, "parchment")
	_pause_button.get_node("Label").add_theme_font_size_override("font_size", 11)
	_pause_button.pressed.connect(_toggle_pause)
	hud.add_child(_pause_button)
	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 14)
	_level_label.text = "LEVEL\nROUND 1 / 3"
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_label.add_theme_color_override("font_color", Color("ffffff"))
	_level_label.add_theme_color_override("font_shadow_color", Color("231910"))
	_level_label.add_theme_constant_override("shadow_offset_x", 2)
	_level_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(_level_label)
	_timer_label = Label.new()
	_timer_label.text = "02:00"
	_timer_label.add_theme_font_size_override("font_size", 16)
	_timer_label.add_theme_constant_override("outline_size", 4)
	_timer_label.add_theme_color_override("font_outline_color", Color("231910"))
	hud.add_child(_timer_label)
	_score_label = Label.new()
	_score_label.text = "★ 0"
	_score_label.add_theme_font_size_override("font_size", 16)
	_score_label.add_theme_constant_override("outline_size", 4)
	_score_label.add_theme_color_override("font_outline_color", Color("231910"))
	hud.add_child(_score_label)
	var stage_banner := PanelContainer.new()
	stage_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage_banner.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(18, 5 if compact_view else 7))
	stack.add_child(stage_banner)
	_stage_label = Label.new()
	_stage_label.text = "STAGE 1 • IDENTIFY THE CLAUSES"
	_stage_label.add_theme_font_override("font", STYLE.TITLE_FONT)
	_stage_label.add_theme_font_size_override("font_size", 12 if compact_view else 14)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_label.add_theme_color_override("font_color", Color("ffe7a0"))
	_stage_label.add_theme_color_override("font_outline_color", Color("2b1207"))
	_stage_label.add_theme_constant_override("outline_size", 4)
	stage_banner.add_child(_stage_label)
	var tray_frame := PanelContainer.new()
	tray_frame.add_theme_stylebox_override("panel", STYLE.wood(4))
	stack.add_child(tray_frame)
	var tray = PROGRESS_TRAY.instantiate()
	_tray = tray
	tray_frame.add_child(tray)
	for i in range(3):
		tray.get_child(i).custom_minimum_size.x = clampf((get_viewport_rect().size.x - 76.0) / 3.0, 72.0, 100.0)
		tray.get_child(i).custom_minimum_size.y = 48 if compact_view else 56
		var badge := Label.new()
		badge.text = ["1. CLAUSES\nACTIVE", "2. PARTS\nLOCKED", "3. STRUCTURE\nLOCKED"][i]
		tray.get_child(i).add_child(badge)
		badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge.offset_left = 5
		badge.offset_top = 4
		badge.offset_right = -5
		badge.offset_bottom = -4
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.clip_text = true
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_override("font", STYLE.TITLE_FONT)
		badge.add_theme_font_size_override("font_size", 9 if get_viewport_rect().size.x <= 360 else 11)
		badge.add_theme_color_override("font_color", Color("fff6dc"))
		_progress_labels.append(badge)
	tray.get_child(0).set_highlight(true)
	_upper_space = Control.new()
	_upper_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upper_space.size_flags_stretch_ratio = 0.20
	stack.add_child(_upper_space)
	var board = BOARD.instantiate()
	_board = board
	board.custom_minimum_size.y = 160 if compact_view else 190
	var sentence_margin: Control = board.get_node("Margin")
	sentence_margin.offset_left = 54
	sentence_margin.offset_right = -54
	sentence_margin.offset_top = 50 if compact_view else 54
	sentence_margin.offset_bottom = -45
	stack.add_child(board)
	_sentence = board.get_node("Margin/Scroll/Sentence")
	_sentence.add_theme_font_override("font", STYLE.body_font())
	board.resized.connect(_fit_sentence_view)
	# Tile-sized wooden dashed drop-guide box right below the sentence board (matches tile dimensions)
	_socket = SOCKET.instantiate()
	_socket.socket_id = "clause"
	_socket.wooden_frame = true
	_socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_socket.custom_minimum_size = Vector2(76, 76) if compact_view else Vector2(100, 100)
	_socket.set_guide_texture(load("res://assets/clauses/glossy_independent_clause_tile.png"))
	stack.add_child(_socket)
	_slot_hint = Label.new()
	_slot_hint.text = "Drop\nTile"
	_slot_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slot_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slot_hint.add_theme_font_override("font", STYLE.TITLE_FONT)
	_slot_hint.add_theme_font_size_override("font_size", 11 if compact_view else 13)
	_slot_hint.add_theme_color_override("font_color", Color("fde68a"))
	_slot_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_socket.add_child(_slot_hint)
	_slot_tile = TILE.instantiate()
	_slot_tile.interaction_enabled = false
	_slot_tile.custom_minimum_size = Vector2.ZERO
	_socket.add_child(_slot_tile)
	_slot_tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slot_tile.offset_left = 8
	_slot_tile.offset_top = 8
	_slot_tile.offset_right = -8
	_slot_tile.offset_bottom = -8
	_slot_tile.visible = false
	_lower_space = Control.new()
	_lower_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lower_space.size_flags_stretch_ratio = 0.80
	stack.add_child(_lower_space)
	_notice = Label.new()
	_notice.add_theme_font_size_override("font_size", 13 if compact_view else 16)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_theme_color_override("font_color", Color("ffffff"))
	_notice.add_theme_color_override("font_shadow_color", Color("231910"))
	_notice.add_theme_constant_override("shadow_offset_x", 2)
	_notice.add_theme_constant_override("shadow_offset_y", 2)
	stack.add_child(_notice)
	# Inline tap-anywhere-to-continue banner (replaces _notice in flow so it never overlaps tiles/buttons)
	_continue_banner = PanelContainer.new()
	_continue_banner.name = "ContinueBanner"
	_continue_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_banner.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(16, 6))
	_continue_banner.visible = false
	stack.add_child(_continue_banner)
	var cont_lbl := Label.new()
	cont_lbl.name = "Label"
	cont_lbl.text = "Tap anywhere to continue →"
	cont_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cont_lbl.custom_minimum_size.x = 120
	cont_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cont_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cont_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cont_lbl.add_theme_font_override("font", STYLE.TITLE_FONT)
	cont_lbl.add_theme_font_size_override("font_size", 12 if compact_view else 13)
	cont_lbl.add_theme_color_override("font_color", Color("ffe7a0"))
	cont_lbl.add_theme_color_override("font_outline_color", Color("2b1207"))
	cont_lbl.add_theme_constant_override("outline_size", 4)
	cont_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_banner.add_child(cont_lbl)
	var bank := HBoxContainer.new()
	_clause_bank = bank
	bank.alignment = BoxContainer.ALIGNMENT_CENTER
	bank.add_theme_constant_override("separation", 10 if compact_view else 14)
	bank.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(bank)
	var clause_tile_dim := 64 if compact_view else 88
	for id in ["independent", "dependent", "both"]:
		var holder := PanelContainer.new()
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color("3b1e0a", 0.55)
		hsb.border_color = Color("c58b3c", 0.70)
		hsb.set_border_width_all(2)
		hsb.set_corner_radius_all(14)
		hsb.set_content_margin_all(4)
		holder.add_theme_stylebox_override("panel", hsb)
		bank.add_child(holder)
		var tile = TILE.instantiate()
		tile.tile_id = id
		tile.artwork = ART[id]
		tile.custom_minimum_size = Vector2(clause_tile_dim, clause_tile_dim)
		holder.add_child(tile)
		_tiles.append(tile)
	_structure_bank = GridContainer.new()
	_structure_bank.columns = 2
	_structure_bank.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_structure_bank.add_theme_constant_override("h_separation", 8)
	_structure_bank.add_theme_constant_override("v_separation", 4)
	_structure_bank.visible = false
	stack.add_child(_structure_bank)
	for id in ["simple", "compound", "complex", "compound_complex"]:
		var tile = TILE.instantiate()
		tile.tile_id = id
		tile.artwork = STRUCTURE_ART[id]
		tile.custom_minimum_size = Vector2(130, 65)
		_structure_bank.add_child(tile)
		_structure_tiles.append(tile)
	_drag = DRAG.instantiate()
	add_child(_drag)
	_drag.set_interaction_enabled(false)
	_drag.drop_requested.connect(_on_drop)
	_drag.tile_selected.connect(_on_tile_selected)
	_dialog = DIALOG.instantiate()
	add_child(_dialog)
	_dialog.choice_submitted.connect(_on_justification)
	_overlay = OVERLAY.new()
	add_child(_overlay)
	_overlay.visible = false
	_overlay.action_selected.connect(_overlay_action)
	# Screen-edge green/red feedback glow overlay
	_edge_glow = Control.new()
	_edge_glow.name = "EdgeGlowOverlay"
	_edge_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge_glow.z_index = 60
	_edge_glow.draw.connect(_draw_edge_glow)
	add_child(_edge_glow)


func _draw_edge_glow() -> void:
	if not is_instance_valid(_edge_glow) or _edge_glow_alpha <= 0.005:
		return
	var sz := _edge_glow.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	var base := _edge_glow_color
	var thickness := clampf(minf(sz.x, sz.y) * 0.08, 16.0, 44.0)
	var layers := 5
	for i in range(layers):
		var frac := 1.0 - float(i) / float(layers)
		var inset := (float(i) / float(layers)) * thickness
		var a := _edge_glow_alpha * frac * frac * 0.42
		var col := Color(base.r, base.g, base.b, a)
		var strip := thickness / float(layers) + 2.0
		# Top, Bottom, Left, Right glowing edge bands
		_edge_glow.draw_rect(Rect2(0.0, inset, sz.x, strip), col)
		_edge_glow.draw_rect(Rect2(0.0, sz.y - inset - strip, sz.x, strip), col)
		_edge_glow.draw_rect(Rect2(inset, 0.0, strip, sz.y), col)
		_edge_glow.draw_rect(Rect2(sz.x - inset - strip, 0.0, strip, sz.y), col)
