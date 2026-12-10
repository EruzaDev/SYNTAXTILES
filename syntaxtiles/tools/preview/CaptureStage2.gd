extends SceneTree

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")


func _initialize() -> void:
	call_deferred("capture")


func capture() -> void:
	var lesson: Dictionary = REPO.new().load_bundled("res://data/lessons/development_fixture.json").data
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		var board = BOARD.instantiate()
		board.feedback_delay = 0
		root.add_child(board)
		board.start_lesson(lesson, "dev-level-3", "dev-ex-3", "stage2-capture", true)
		board._on_drop(board._tiles[2], board._socket)
		board._dialog._choice_nodes["d3-a1"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		for frame in range(5): await process_frame
		var stage = board._component_stage
		stage.handle_drop(stage._bank.get_child(0), stage._targets[0])
		for frame in range(5): await process_frame
		root.get_texture().get_image().save_png("user://stage2-%dx%d.png" % [dimensions.x, dimensions.y])
		stage._submit()
		for frame in range(5): await process_frame
		root.get_texture().get_image().save_png("user://stage2-%dx%d-dialog.png" % [dimensions.x, dimensions.y])
		board.queue_free()
		await process_frame
	quit()
