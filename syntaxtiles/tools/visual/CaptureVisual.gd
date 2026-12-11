extends SceneTree

## Development-only screenshots of the real controls with synthetic content.
const MAIN = preload("res://src/bootstrap/Main.tscn")
const BOARD = preload("res://src/ui/gameplay/GameplayBoard.tscn")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const SERVICE = preload("res://src/application/StudentService.gd")
const DIALOG = preload("res://src/ui/gameplay/JustificationDialog.tscn")
const MAP = preload("res://src/ui/student/AdventureMap.tscn")
const NAV = preload("res://src/core/navigation/NavigationState.gd")
var destination := "user://visual-audit-before"

func _initialize() -> void:
	var requested := OS.get_environment("SYNTAXTILES_VISUAL_PASS")
	if requested in ["before", "after"]: destination = "user://visual-audit-" + requested
	call_deferred("capture")


func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
	var lesson: Dictionary = REPO.new().load_bundled("res://data/lessons/development_fixture.json").data
	for dimensions in [Vector2i(390, 884), Vector2i(320, 568), Vector2i(360, 800), Vector2i(390, 844), Vector2i(412, 915)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		var app = MAIN.instantiate()
		root.add_child(app)
		await _settle()
		_save("splash", dimensions)
		app.screen_router.close_splash()
		app.student = SERVICE.new("user://visual-audit-synthetic")
		app.student.load_all()
		app.student.enable_development_fixture()
		app.screen_router.setup(app.student)
		for entry in [["welcome", NAV.Route.WELCOME], ["tutorial", NAV.Route.HOW_TO_PLAY], ["map", NAV.Route.LEVEL_MAP], ["lessons", NAV.Route.LESSONS], ["progress", NAV.Route.PROGRESS], ["settings", NAV.Route.SETTINGS]]:
			app._on_route_requested(entry[1])
			await _settle()
			_save(entry[0], dimensions)
			if entry[0] == "map":
				app.screen_router._preview_level("dev-level-1")
				await _settle()
				_save("level_preview", dimensions)
				app.screen_router.close_modal()
		app._start_level("")
		if is_instance_valid(app._gameplay):
			app._gameplay._toggle_pause()
			await _settle()
			_save("pause", dimensions)
			app._gameplay._overlay_action("exit")
			await _settle()
			_save("exit", dimensions)
			app._gameplay._overlay_action("stay")
			app._gameplay._overlay_action("resume")
			app._gameplay._timeout()
			await _settle()
			_save("timeout", dimensions)
		app.queue_free()
		await process_frame
		var map = MAP.instantiate()
		map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(map)
		var map_states := [
			{"level_id":"dev-level-1", "unlocked":true, "completed":true, "mastered":true, "stars":3, "current":false},
			{"level_id":"dev-level-2", "unlocked":true, "completed":true, "mastered":false, "stars":2, "current":false},
			{"level_id":"dev-level-3", "unlocked":true, "completed":false, "mastered":false, "stars":0, "current":true},
			{"level_id":"dev-level-4", "unlocked":false, "completed":false, "mastered":false, "stars":0, "current":false}]
		map.setup(lesson, map_states)
		await _settle()
		_save("map_progress_states", dimensions)
		map.queue_free()
		await process_frame
		var board = BOARD.instantiate()
		board.feedback_delay = 0
		board.storage_base = "user://visual-audit-gameplay"
		root.add_child(board)
		board.start_lesson(lesson, "dev-level-3", "dev-ex-3", "capture-" + Crypto.new().generate_random_bytes(8).hex_encode(), true)
		await _settle()
		_save("stage1", dimensions)
		var original_sentence: String = board._sentence.text
		board._sentence.text = "A deliberately long synthetic sentence for responsive wrapping and scrolling. ".repeat(6)
		await _settle()
		_save("long_sentence", dimensions)
		board._sentence.text = original_sentence
		board._on_drop(board._tiles[2], board._socket)
		await _settle()
		_save("justification_default", dimensions)
		board._dialog._choice_nodes["d3-b1"].button_pressed = true
		await _settle()
		_save("justification_selected", dimensions)
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		_save("justification_retry", dimensions)
		board._dialog._choice_nodes["d3-a1"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		_save("stage2", dimensions)
		var component = board._component_stage
		component._select_token("d3-t1")
		component.handle_drop(component._bank.get_child(0), component._targets[0])
		component._select_token("d3-t2")
		component.handle_drop(component._bank.get_child(1), component._targets[1])
		await _settle()
		_save("stage2_placed", dimensions)
		board._submit_components(board._exercise.components)
		board._dialog._choice_nodes["d3-a2"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		_save("stage3", dimensions)
		board._on_drop(board._structure_tiles[2], board._socket)
		board._dialog._choice_nodes["d3-a3"].button_pressed = true
		board._dialog._submit.emit_signal("pressed")
		await _settle()
		_save("final_review", dimensions)
		board._summary_action("check")
		await _settle()
		_save("reward_animation", dimensions)
		await create_timer(1.0).timeout
		_save("results", dimensions)
		board.queue_free()
		await process_frame
		var modal = DIALOG.instantiate()
		root.add_child(modal)
		var success_question := {"question": "Choose the matching development explanation.", "choices": [{"id": "ok", "text": "An example explanation."}, {"id": "no", "text": "Another example."}]}
		modal.present(success_question, true, {"stage": 1, "original": "both", "correction": "both"})
		modal._choice_nodes["ok"].button_pressed = true
		modal.show_feedback(true, "")
		await _settle()
		_save("justification_success", dimensions)
		var question := {"question": "Why is this a useful explanation for the selected analysis?", "choices": [{"id": "long-a", "text": "This deliberately long teacher-authored development choice demonstrates readable wrapping. ".repeat(5)}, {"id": "long-b", "text": "Another long development choice remains independently selectable. ".repeat(4)}]}
		modal.present(question, true, {"stage": 2, "original": [], "correction": [], "sentence": "A deliberately long synthetic sentence for responsive layout review."})
		await _settle()
		_save("long_justification", dimensions)
		modal.queue_free()
		await process_frame
		var wrong = BOARD.instantiate()
		wrong.feedback_delay = 0
		wrong.storage_base = "user://visual-audit-gameplay"
		root.add_child(wrong)
		wrong.start_lesson(lesson, "dev-level-3", "dev-ex-3", "capture-" + Crypto.new().generate_random_bytes(8).hex_encode(), true)
		wrong._on_drop(wrong._tiles[0], wrong._socket)
		await _settle()
		_save("justification_incorrect_answer", dimensions)
		wrong.queue_free()
		await process_frame
	quit()


func _settle() -> void:
	for frame in range(8): await process_frame


func _save(name: String, dimensions: Vector2i) -> void:
	var path := destination.path_join("%s-%dx%d.png" % [name, dimensions.x, dimensions.y])
	var err := root.get_texture().get_image().save_png(path)
	if err != OK: push_error("Capture failed: " + path)
