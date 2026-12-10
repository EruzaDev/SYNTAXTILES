extends Control

signal exit_requested
signal stage_two_entered
signal stage_three_entered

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
const BACKGROUND = preload("res://assets/backgrounds/emerald_meadows_at_morning_light.png")
const ART := {"independent": "res://assets/clauses/glossy_independent_clause_tile.png", "dependent": "res://assets/clauses/glossy_purple_dependent_clause_tile.png", "both": "res://assets/clauses/ic_dc_both_tile.png"}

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


func _ready() -> void:
	_build()


func start_lesson(lesson: Dictionary, level_id: String, exercise_id: String, attempt_id: String, preview: bool = false) -> Dictionary:
	var result: Dictionary = session.start(lesson, level_id, exercise_id, attempt_id, preview)
	if not result.ok: return result
	_exercise = session.snapshot().exercise
	_sentence.text = _exercise.sentence
	var scoring: Variant = lesson.settings.get("scoring", {})
	if scoring is Dictionary:
		if scoring.get("stage_points", 20) is int or scoring.get("stage_points", 20) is float: _stage_points = maxi(0, int(scoring.get("stage_points", 20)))
		if scoring.get("justification_points", 10) is int or scoring.get("justification_points", 10) is float: _justification_points = maxi(0, int(scoring.get("justification_points", 10)))
	for index in range(lesson.levels.size()):
		if lesson.levels[index].level_id == level_id: _level_label.text = "LEVEL %d\nROUND 1 / 3" % (index + 1)
	_preview_badge.visible = preview
	_notice.text = "Lift a tile into the clause slot."
	_deadline = Time.get_ticks_msec() + int(lesson.settings.round_seconds * 1000)
	_timer_running = true
	_active = true
	_drag.set_interaction_enabled(true)
	return result


func _unhandled_key_input(event: InputEvent) -> void:
	if _dialog.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _timer_running: return
	var remaining := maxi(0, ceili(float(_deadline - Time.get_ticks_msec()) / 1000.0))
	_timer_label.text = "%02d:%02d" % [remaining / 60, remaining % 60]
	if remaining == 0:
		_timeout()


func _timeout() -> void:
	_timer_running = false
	_active = false
	_epoch += 1
	session.interrupt("timed_out")
	_drag.set_interaction_enabled(false)
	_dialog.visible = false
	if is_instance_valid(_component_stage): _component_stage.set_locked(true)
	_notice.text = "Time is up. This attempt is incomplete."


func _on_drop(tile: Control, target: Control) -> void:
	if _timer_running and Time.get_ticks_msec() >= _deadline:
		_timeout()
		return
	if _stage_index == 2:
		if _active and not _stage2_locked and is_instance_valid(_component_stage): _component_stage.handle_drop(tile, target)
		return
	if not _active or _locked or target != _socket or not _socket.accepts_tiles: return
	var result: Dictionary = session.submit_answer(tile.tile_id)
	if not result.ok: return
	_active = false
	_epoch += 1
	var expected_epoch := _epoch
	_socket.accepts_tiles = false
	_drag.set_interaction_enabled(false)
	for item in _tiles: item.interaction_enabled = false
	_show_slot(tile.tile_id, "correct" if result.feedback.correct else "incorrect")
	_notice.text = "Correct!" if result.feedback.correct else "Not quite. The correct tile is shown."
	if result.feedback.correct:
		_score += _stage_points
		_update_score()
	if feedback_delay > 0: await get_tree().create_timer(feedback_delay).timeout
	if expected_epoch != _epoch: return
	_show_slot(str(result.feedback.correction), "correct")
	var question: Dictionary = {}
	for entry in _exercise.justifications:
		if int(entry.stage) == 1: question = entry
	_dialog.present(question, result.feedback.correct)


func _on_justification(choice_id: String) -> void:
	if _timer_running and Time.get_ticks_msec() >= _deadline:
		_timeout()
		return
	if not _dialog.visible or (_stage_index == 1 and _locked) or (_stage_index == 2 and _stage2_locked): return
	var current_stage := _stage_index
	var result: Dictionary = session.submit_justification(choice_id)
	if not result.ok: return
	_dialog.show_feedback(result.feedback.correct, result.feedback.hint)
	if not result.feedback.correct: return
	var attempts: Array = session.snapshot().attempt.stages[current_stage - 1].justification_attempts
	if attempts.size() == 1:
		_score += _justification_points
		_update_score()
	var expected_epoch := _epoch
	if feedback_delay > 0: await get_tree().create_timer(feedback_delay).timeout
	if expected_epoch != _epoch: return
	_dialog.visible = false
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
	_progress_labels[0].text = "1. CLAUSES\nLOCKED"
	_progress_labels[1].text = "2. PARTS\nACTIVE"
	_board.visible = false
	_socket.visible = false
	_clause_bank.visible = false
	_notice.text = "Select words, then drag a tile. Add part links spans."
	_component_stage = COMPONENT_STAGE.new()
	_stack.add_child(_component_stage)
	_component_stage.setup(_exercise)
	_component_stage.submit_requested.connect(_submit_components)
	_active = true
	_drag.set_interaction_enabled(true)
	stage_two_entered.emit()


func _submit_components(assignments: Array) -> void:
	if _timer_running and Time.get_ticks_msec() >= _deadline:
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
	_notice.text = "Correct!" if result.feedback.correct else "Review the corrected labels."
	if result.feedback.correct:
		_score += _stage_points
		_update_score()
	if feedback_delay > 0: await get_tree().create_timer(feedback_delay).timeout
	if expected_epoch != _epoch: return
	_component_stage.show_correction(result.feedback.correction)
	var question: Dictionary = {}
	for entry in _exercise.justifications:
		if int(entry.stage) == 2: question = entry
	_dialog.present(question, result.feedback.correct)


func _enter_stage_three() -> void:
	_stage2_locked = true
	_stage_index = 3
	_timer_running = false
	_active = false
	_component_stage.allow_scope_review()
	_stage_label.text = "STAGE 3 • SENTENCE STRUCTURE"
	_level_label.text = _level_label.text.replace("ROUND 2 / 3", "ROUND 3 / 3")
	_progress_labels[1].text = "2. PARTS\nLOCKED"
	_progress_labels[2].text = "3. STRUCTURE\nACTIVE"
	_notice.text = "Stage 2 complete and locked. Stage 3 is the next milestone."
	stage_three_entered.emit()


func _on_tile_selected(tile: Control) -> void:
	if _stage_index == 2 and is_instance_valid(_component_stage): _component_stage.select_placement(tile)


func _show_slot(id: String, state: String) -> void:
	if not ART.has(id): return
	_slot_tile.artwork = ART[id]
	_slot_tile.set_visual_state(state)
	_slot_tile.visible = true


func _update_score() -> void:
	_score_label.text = "★ %d" % _score


func _exit() -> void:
	if _dialog.visible: return
	_epoch += 1
	_timer_running = false
	_drag.set_interaction_enabled(false)
	if session.snapshot().attempt.get("status") == "active": session.interrupt("abandoned")
	exit_requested.emit()


func _build() -> void:
	var background := TextureRect.new()
	background.texture = BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right"]: margin.add_theme_constant_override(key, 16)
	for key in ["margin_top", "margin_bottom"]: margin.add_theme_constant_override(key, 12)
	add_child(margin)
	var stack := VBoxContainer.new()
	_stack = stack
	stack.add_theme_constant_override("separation", 8)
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
	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 8)
	stack.add_child(hud)
	var back = ICON.instantiate()
	back.label = "‹"
	back.pressed.connect(_exit)
	hud.add_child(back)
	_level_label = Label.new()
	_level_label.text = "LEVEL\nROUND 1 / 3"
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_label.add_theme_color_override("font_color", Color("ffffff"))
	_level_label.add_theme_color_override("font_shadow_color", Color("231910"))
	_level_label.add_theme_constant_override("shadow_offset_x", 2)
	_level_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(_level_label)
	_timer_label = Label.new()
	_timer_label.text = "02:00"
	_timer_label.add_theme_font_size_override("font_size", 20)
	_timer_label.add_theme_constant_override("outline_size", 4)
	_timer_label.add_theme_color_override("font_outline_color", Color("231910"))
	hud.add_child(_timer_label)
	_score_label = Label.new()
	_score_label.text = "★ 0"
	_score_label.add_theme_font_size_override("font_size", 20)
	_score_label.add_theme_constant_override("outline_size", 4)
	_score_label.add_theme_color_override("font_outline_color", Color("231910"))
	hud.add_child(_score_label)
	_stage_label = Label.new()
	_stage_label.text = "STAGE 1 • IDENTIFY THE CLAUSES"
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_label.add_theme_color_override("font_color", Color("ffffff"))
	_stage_label.add_theme_color_override("font_shadow_color", Color("231910"))
	_stage_label.add_theme_constant_override("shadow_offset_x", 2)
	_stage_label.add_theme_constant_override("shadow_offset_y", 2)
	stack.add_child(_stage_label)
	var tray = PROGRESS_TRAY.instantiate()
	stack.add_child(tray)
	for i in range(3):
		var badge := Label.new()
		badge.text = ["1. CLAUSES\nACTIVE", "2. PARTS\nLOCKED", "3. STRUCTURE\nLOCKED"][i]
		badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size", 10)
		badge.add_theme_color_override("font_color", Color("ffffff"))
		tray.get_child(i).add_child(badge)
		_progress_labels.append(badge)
	var board = BOARD.instantiate()
	_board = board
	board.custom_minimum_size.y = 150
	stack.add_child(board)
	_sentence = board.get_node("Margin/Scroll/Sentence")
	_socket = SOCKET.instantiate()
	_socket.socket_id = "clause"
	_socket.custom_minimum_size = Vector2(88, 88)
	_socket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_socket)
	_slot_tile = TILE.instantiate()
	_slot_tile.interaction_enabled = false
	_slot_tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slot_tile.visible = false
	_socket.add_child(_slot_tile)
	_notice = Label.new()
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_theme_color_override("font_color", Color("ffffff"))
	_notice.add_theme_color_override("font_shadow_color", Color("231910"))
	_notice.add_theme_constant_override("shadow_offset_x", 2)
	_notice.add_theme_constant_override("shadow_offset_y", 2)
	stack.add_child(_notice)
	var bank := HBoxContainer.new()
	_clause_bank = bank
	bank.alignment = BoxContainer.ALIGNMENT_CENTER
	bank.add_theme_constant_override("separation", 8)
	stack.add_child(bank)
	for id in ["independent", "dependent", "both"]:
		var tile = TILE.instantiate()
		tile.tile_id = id
		tile.artwork = ART[id]
		tile.custom_minimum_size = Vector2(72, 72)
		bank.add_child(tile)
		_tiles.append(tile)
	_drag = DRAG.instantiate()
	add_child(_drag)
	_drag.set_interaction_enabled(false)
	_drag.drop_requested.connect(_on_drop)
	_drag.tile_selected.connect(_on_tile_selected)
	_dialog = DIALOG.instantiate()
	add_child(_dialog)
	_dialog.choice_submitted.connect(_on_justification)
