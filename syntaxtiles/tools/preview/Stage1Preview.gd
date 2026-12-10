extends Node

signal exit_requested

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPOSITORY = preload("res://src/infrastructure/LessonRepository.gd")
var _lesson: Dictionary
var _board: Control


func _ready() -> void:
	if not OS.is_debug_build():
		push_error("The unapproved development preview is disabled in release builds.")
		return
	var result: Dictionary = REPOSITORY.new().load_bundled("res://data/lessons/development_fixture.json")
	if not result.ok or not result.diagnostics.is_empty():
		push_error("Development fixture cannot be loaded: " + str(result))
		return
	_lesson = result.data
	_start_level("dev-level-3")


func _start_level(level_id: String) -> void:
	if is_instance_valid(_board):
		remove_child(_board)
		_board.queue_free()
	_board = BOARD.instantiate()
	add_child(_board)
	_board.exit_requested.connect(_exit_preview)
	_board.restart_requested.connect(_start_level)
	var exercise_id := ""
	for level in _lesson.levels:
		if level.level_id == level_id and not level.exercises.is_empty(): exercise_id = level.exercises[0].exercise_id
	var attempt_id := "dev-" + Crypto.new().generate_random_bytes(16).hex_encode()
	var started: Dictionary = _board.start_lesson(_lesson, level_id, exercise_id, attempt_id, true)
	if not started.ok: push_error("Preview could not start: " + str(started))


func _exit_preview() -> void:
	if get_parent() == get_tree().root: get_tree().quit()
	else: exit_requested.emit()
