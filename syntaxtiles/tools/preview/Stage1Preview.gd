extends Node

signal exit_requested

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPOSITORY = preload("res://src/infrastructure/LessonRepository.gd")


func _ready() -> void:
	if not OS.is_debug_build():
		push_error("The unapproved development preview is disabled in release builds.")
		return
	var result: Dictionary = REPOSITORY.new().load_bundled("res://data/lessons/development_fixture.json")
	if not result.ok or not result.diagnostics.is_empty():
		push_error("Development fixture cannot be loaded: " + str(result))
		return
	var board = BOARD.instantiate()
	add_child(board)
	board.exit_requested.connect(_exit_preview)
	var started: Dictionary = board.start_lesson(result.data, "dev-level-3", "dev-ex-3", "stage1-preview", true)
	if not started.ok: push_error("Preview could not start: " + str(started))


func _exit_preview() -> void:
	if get_parent() == get_tree().root: get_tree().quit()
	else: exit_requested.emit()
