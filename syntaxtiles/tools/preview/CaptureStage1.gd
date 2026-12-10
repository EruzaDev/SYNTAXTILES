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
		board.start_lesson(lesson, "dev-level-3", "dev-ex-3", "capture-preview", true)
		for frame in range(5): await process_frame
		var base := "user://stage1-%dx%d" % [dimensions.x, dimensions.y]
		root.get_texture().get_image().save_png(base + ".png")
		board._on_drop(board._tiles[0], board._socket)
		for frame in range(5): await process_frame
		root.get_texture().get_image().save_png(base + "-dialog.png")
		board.queue_free()
		await process_frame
	quit()
