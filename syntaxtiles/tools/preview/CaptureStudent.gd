extends SceneTree

const MAIN = preload("res://src/bootstrap/Main.tscn")
const NAV = preload("res://src/core/navigation/NavigationState.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		var app = MAIN.instantiate()
		root.add_child(app)
		for frame in range(3): await process_frame
		_save("splash", dimensions)
		app.screen_router.close_splash()
		app._open_development_student()
		for entry in [["welcome", NAV.Route.WELCOME], ["tutorial", NAV.Route.HOW_TO_PLAY], ["map", NAV.Route.LEVEL_MAP], ["lessons", NAV.Route.LESSONS], ["progress", NAV.Route.PROGRESS], ["settings", NAV.Route.SETTINGS]]:
			app._on_route_requested(entry[1])
			for frame in range(5): await process_frame
			_save(entry[0], dimensions)
			if entry[0] == "map":
				app.screen_router._preview_level("dev-level-1")
				for frame in range(3): await process_frame
				_save("level-preview", dimensions)
				app.screen_router.close_modal()
		app._start_level("")
		if is_instance_valid(app._gameplay):
			app._gameplay._toggle_pause()
			for frame in range(3): await process_frame
			_save("pause", dimensions)
			app._gameplay._overlay_action("exit")
			for frame in range(3): await process_frame
			_save("exit", dimensions)
			app._gameplay._overlay_action("stay")
			app._gameplay._overlay_action("resume")
			app._gameplay._timeout()
			for frame in range(3): await process_frame
			_save("timeout", dimensions)
		app.queue_free()
		await process_frame
	quit()


func _save(name: String, dimensions: Vector2i) -> void:
	root.get_texture().get_image().save_png("user://student-%s-%dx%d.png" % [name, dimensions.x, dimensions.y])
