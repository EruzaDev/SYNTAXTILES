extends SceneTree

const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const MAIN = preload("res://src/bootstrap/Main.tscn")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const NAV = preload("res://src/core/navigation/NavigationState.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var lesson: Dictionary = REPO.new().load_bundled("res://data/lessons/development_fixture.json").data
	for dimensions in [Vector2i(320, 568), Vector2i(360, 720), Vector2i(360, 800), Vector2i(390, 844), Vector2i(390, 884), Vector2i(412, 915)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		var bounds := Rect2(Vector2.ZERO, Vector2(dimensions))
		var app = MAIN.instantiate()
		root.add_child(app)
		await _settle()
		if is_instance_valid(app.screen_router._loading):
			check(_inside(app.screen_router._loading._loading_card, bounds), "%s loading card visible" % dimensions)
			check(_inside(app.screen_router._loading._progress_bar, bounds), "%s loading bar visible" % dimensions)
		app.screen_router.close_splash()
		app._on_route_requested(NAV.Route.WELCOME)
		await _settle()
		check(_inside(app.screen_router.start_game_button, bounds), "%s welcome Start visible" % dimensions)
		var how: Control
		for item in app.screen_router._content.find_children("*", "TextureButton", true, false):
			if item.get("label") == "How to Play": how = item
		check(is_instance_valid(how) and _inside(how, bounds), "%s welcome tutorial visible" % dimensions)
		app.queue_free()
		await process_frame
		var board = BOARD.instantiate()
		board.feedback_delay = 0
		board.storage_base = "user://visual-layout-tests"
		root.add_child(board)
		board.start_lesson(lesson, "dev-level-3", "dev-ex-3", "layout-" + Crypto.new().generate_random_bytes(8).hex_encode(), true)
		await _settle()
		for tile in board._tiles:
			check(_inside(tile, bounds), "%s stage 1 %s visible" % [dimensions, tile.tile_id])
		check(board._sentence.get_visible_line_count() >= board._sentence.get_line_count(), "%s stage 1 sentence text fits its board" % dimensions)
		var original_sentence: String = board._sentence.text
		board._sentence.text = "A deliberately long synthetic sentence for responsive wrapping and scrolling. ".repeat(6)
		await _settle()
		var sentence_scroll: ScrollContainer = board._sentence.get_parent()
		check(sentence_scroll.get_v_scroll_bar().max_value > sentence_scroll.get_v_scroll_bar().page, "%s long sentence scrolls" % dimensions)
		board._sentence.text = original_sentence
		await _settle()
		check(_inside(board._socket, bounds) and not board._socket.get_global_rect().intersects(board._clause_bank.get_global_rect()), "%s stage 1 socket separate" % dimensions)
		board._on_drop(board._tiles[2], board._socket)
		await _settle()
		for tile in board._tiles:
			board._show_slot(tile.tile_id, "correct")
			check(board._slot_tile.texture.texture != null and board._slot_tile.get_rect().is_equal_approx(board._socket.tile_content_rect()), "%s stage 1 %s fits socket inset" % [dimensions, tile.tile_id])
		check(_inside(board._dialog._submit, bounds), "%s justification submit visible" % dimensions)
		for choice in board._dialog._choice_nodes.values(): check(choice.size.y <= 160, "%s short justification choice stays compact" % dimensions)
		board._dialog._choice_nodes["d3-a1"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		var stage = board._component_stage
		check(_inside(stage._scope_picker, bounds) and _inside(stage._add_segment_button, bounds), "%s stage 2 scope controls visible" % dimensions)
		for control in stage._controls.get_children(): check(_inside(control, bounds), "%s stage 2 %s visible" % [dimensions, control.label])
		for tile in stage._bank.get_children(): check(_inside(tile, bounds), "%s stage 2 %s visible" % [dimensions, tile.tile_id])
		check(not stage._bank.get_global_rect().intersects(stage._controls.get_global_rect()), "%s stage 2 bank does not overlap controls" % dimensions)
		board._submit_components(board._exercise.components)
		board._dialog._choice_nodes["d3-a2"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		for tile in board._structure_tiles: check(_inside(tile, bounds), "%s stage 3 %s visible" % [dimensions, tile.tile_id])
		check(_inside(board._socket, bounds) and not board._socket.get_global_rect().intersects(board._structure_bank.get_global_rect()), "%s stage 3 socket separate" % dimensions)
		board._on_drop(board._structure_tiles[2], board._socket)
		await _settle()
		for tile in board._structure_tiles:
			board._show_slot(tile.tile_id, "correct")
			check(board._slot_tile.texture.texture != null and board._slot_tile.get_rect().is_equal_approx(board._socket.tile_content_rect()), "%s stage 3 %s fits socket inset" % [dimensions, tile.tile_id])
		board._dialog._choice_nodes["d3-a3"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		check(_inside(board._summary, bounds) and _inside(board._stage_label, bounds), "%s final review fits inside viewport without horizontal overflow" % dimensions)
		for child in board._summary.get_children():
			if child is TextureButton: check(_inside(child, bounds), "%s final review action visible" % dimensions)
		board._summary_action("check")
		await _settle()
		for child in board._summary.get_children():
			if child is TextureButton: check(_inside(child, bounds), "%s results action visible" % dimensions)
		var long_question := {"question": "A long development question. ".repeat(8), "choices": [{"id":"a", "text":"A long development answer. ".repeat(18)}, {"id":"b", "text":"Another answer. ".repeat(16)}]}
		board._dialog.present(long_question, true, {"stage": 3, "original": "complex", "correction": "complex", "sentence": "A long synthetic sentence. ".repeat(4)})
		await _settle()
		check(_inside(board._dialog._submit, bounds), "%s long justification submit visible" % dimensions)
		for choice in board._dialog._choice_nodes.values():
			var label: Label = choice.get_node("Label")
			check(label.get_visible_line_count() >= label.get_line_count(), "%s long choice text fits its tile" % dimensions)
			check(choice.get_global_rect().encloses(label.get_global_rect()), "%s long choice text stays inside its tile" % dimensions)
		var scroll: ScrollContainer = board._dialog._choices.get_parent()
		check(scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page, "%s long justification scrolls" % dimensions)
		board.queue_free()
		await process_frame
	for failure in failures: push_error("FAIL: " + failure)
	print("Visual layouts: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func _settle() -> void:
	for frame in range(5): await process_frame


func _inside(control: Control, viewport: Rect2) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree(): return false
	var rect := control.get_global_rect()
	return rect.size.x > 0 and rect.size.y > 0 and viewport.encloses(rect.grow(-0.5))


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)
