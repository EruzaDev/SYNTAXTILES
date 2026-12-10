extends SceneTree

const GALLERY = preload("res://tools/gallery/ComponentGallery.tscn")


func _initialize() -> void:
	call_deferred("capture")


func capture() -> void:
	var gallery := GALLERY.instantiate()
	root.add_child(gallery)
	for dimensions in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(360, 800)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		for frame in range(5): await process_frame
		var image := root.get_texture().get_image()
		var file := "user://gallery-%dx%d.png" % [dimensions.x, dimensions.y]
		var result := image.save_png(file)
		if result != OK:
			push_error("Capture failed: " + file)
			quit(1)
			return
		print("Captured: " + ProjectSettings.globalize_path(file))
	quit()
