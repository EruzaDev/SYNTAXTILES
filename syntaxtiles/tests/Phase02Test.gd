extends SceneTree

const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const SOCKET = preload("res://src/ui/components/TileSocket.tscn")
const DRAG = preload("res://src/ui/interaction/DragController.tscn")
const GALLERY = preload("res://tools/gallery/ComponentGallery.tscn")
const COMPONENTS := ["GameButton", "IconButton", "PhysicalTile", "ClauseTile", "GrammarTile", "StructureTile", "TileSocket", "TileBank", "SentenceBoard", "SelectableWordSpan", "StageProgressTray", "GameHUD", "CountdownDisplay", "GameDialog", "ReasoningChoiceTile", "RewardStar", "LevelNode"]
var failures: Array[String] = []
var checks := 0
var drops := 0
var cancels := 0


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	for name in COMPONENTS:
		var scene: PackedScene = load("res://src/ui/components/" + name + ".tscn")
		check(scene != null, name + " loads")
		if scene:
			var node := scene.instantiate()
			root.add_child(node)
			node.queue_free()
	var canvas := Control.new()
	root.add_child(canvas)
	var tile = TILE.instantiate()
	tile.artwork = "res://assets/clauses/glossy_independent_clause_tile.png"
	tile.position = Vector2(10, 10)
	tile.size = Vector2(100, 100)
	canvas.add_child(tile)
	var socket = SOCKET.instantiate()
	socket.position = Vector2(180, 10)
	socket.size = Vector2(100, 100)
	canvas.add_child(socket)
	var drag = DRAG.instantiate()
	canvas.add_child(drag)
	drag.drop_requested.connect(func(_tile: Control, _socket: Control) -> void: drops += 1)
	drag.drag_cancelled.connect(func(_tile: Control) -> void: cancels += 1)
	await process_frame
	check(tile.get_node("Texture").texture != null, "physical artwork loads")
	check(drag._preview.get_parent() == drag, "preview sits in canvas layer")
	for state in ["resting", "pressed", "lifted", "dragging", "hovering", "snapped", "correct", "incorrect", "disabled", "locked"]:
		tile.set_visual_state(state)
		check(tile.visual_state == state, "state " + state)
	_mouse(drag, Vector2(30, 30), true)
	_mouse(drag, Vector2(30, 30), false)
	check(drag._selected == null, "locked tile cannot be selected")
	tile.set_visual_state("resting")
	_mouse(drag, Vector2(30, 30), true)
	_mouse(drag, Vector2(30, 30), false)
	_mouse(drag, Vector2(200, 30), true)
	_mouse(drag, Vector2(200, 30), false)
	check(drops == 1, "tap select and tap place")
	_mouse(drag, Vector2(30, 30), true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(200, 30)
	motion.device = 0
	drag._input(motion)
	check(socket.highlighted and drag._preview.visible, "drag preview and target highlight")
	_mouse(drag, Vector2(200, 30), false)
	check(drops == 2 and not socket.highlighted, "drag and drop")
	_mouse(drag, Vector2(30, 30), true)
	motion.position = Vector2(350, 30)
	drag._input(motion)
	_mouse(drag, Vector2(350, 30), false)
	check(cancels == 1, "invalid drag cancels")
	_touch(drag, 0, Vector2(30, 30), true)
	_touch(drag, 1, Vector2(40, 40), true)
	_touch(drag, 0, Vector2(30, 30), false)
	_touch(drag, 1, Vector2(40, 40), false)
	check(cancels == 2 and drag._touch_id == -1, "multitouch interrupts and resets")
	_mouse(drag, Vector2(30, 30), true, -1)
	_mouse(drag, Vector2(30, 30), false, -1)
	check(drag._selected == null, "emulated mouse ignored")
	tile.set_visual_state("resting")
	_touch(drag, 3, Vector2(30, 30), true)
	var touch_motion := InputEventScreenDrag.new()
	touch_motion.index = 3
	touch_motion.position = Vector2(200, 98)
	drag._input(touch_motion)
	check(socket.highlighted and drag._preview.visible, "touch offset highlights visible target")
	_touch(drag, 3, Vector2(200, 98), false)
	check(drops == 3, "touch drag emits one placement")
	canvas.queue_free()
	for viewport in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(360, 800)]:
		root.size = viewport
		root.content_scale_size = viewport
		var gallery = GALLERY.instantiate()
		root.add_child(gallery)
		await process_frame
		check(gallery._tiles.size() == 12, "gallery contains 12 artworks at " + str(viewport))
		check(gallery.get_node("Scroll").size.x <= viewport.x, "gallery scroll container fits " + str(viewport))
		gallery.queue_free()
		await process_frame
	for failure in failures: push_error("FAIL: " + failure)
	print("Phase 02: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func _mouse(drag: CanvasLayer, point: Vector2, pressed: bool, device: int = 0) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	event.device = device
	drag._input(event)


func _touch(drag: CanvasLayer, index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	drag._input(event)


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures.append(label)
