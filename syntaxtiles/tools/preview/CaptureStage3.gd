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
		board.storage_base = "user://capture-stage05"
		root.add_child(board)
		board.start_lesson(lesson, "dev-level-3", "dev-ex-3", "capture-" + Crypto.new().generate_random_bytes(8).hex_encode(), true)
		board._on_drop(board._tiles[2], board._socket)
		board._on_justification("d3-a1")
		board._submit_components(board._exercise.components)
		board._on_justification("d3-a2")
		for frame in range(5): await process_frame
		root.get_texture().get_image().save_png("user://stage3-%dx%d.png" % [dimensions.x, dimensions.y])
		board._on_drop(board._structure_tiles[2], board._socket)
		board._on_justification("d3-a3")
		for frame in range(5): await process_frame
		root.get_texture().get_image().save_png("user://review-%dx%d.png" % [dimensions.x, dimensions.y])
		board._summary_action("check")
		for frame in range(5): await process_frame
		root.get_texture().get_image().save_png("user://results-%dx%d.png" % [dimensions.x, dimensions.y])
		board.queue_free()
		await process_frame
	quit()
