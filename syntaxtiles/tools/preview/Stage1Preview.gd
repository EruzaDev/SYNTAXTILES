extends Node

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPOSITORY = preload("res://src/infrastructure/LessonRepository.gd")


func _ready() -> void:
	var result: Dictionary = REPOSITORY.new().load_bundled("res://data/lessons/development_fixture.json")
	if not result.ok or not result.diagnostics.is_empty():
		push_error("Development fixture cannot be loaded: " + str(result))
		return
	var board = BOARD.instantiate()
	add_child(board)
	board.exit_requested.connect(func() -> void: get_tree().quit())
	var started: Dictionary = board.start_lesson(result.data, "dev-level-3", "dev-ex-3", "stage1-preview", true)
	if not started.ok: push_error("Preview could not start: " + str(started))
