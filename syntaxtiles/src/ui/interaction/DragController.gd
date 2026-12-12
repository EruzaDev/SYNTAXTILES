extends CanvasLayer

## Emits placement intent only. The owning screen decides legality and scoring.
signal drop_requested(tile: Control, socket: Control)
signal drag_cancelled(tile: Control)
signal tile_selected(tile: Control)

@export var finger_offset := Vector2(0, -68)
@export var drag_threshold := 10.0
var _tile: Control
var _socket: Control
var _preview: TextureRect
var _shadow: TextureRect
var _touch_id := -1
var _touches := {}
var _touch_interrupted := false
var _mouse_active := false
var _pressed_at := Vector2.ZERO
var _dragging := false
var _selected: Control
var _return_tween: Tween


func set_interaction_enabled(enabled: bool) -> void:
	if not enabled:
		_cancel()
		_touches.clear()
		_touch_id = -1
		_touch_interrupted = false
		_mouse_active = false
	set_process_input(enabled)


func _ready() -> void:
	layer = 100
	_shadow = TextureRect.new()
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_shadow.modulate = Color(0.05, 0.03, 0.02, 0.35)
	_shadow.visible = false
	add_child(_shadow)
	_preview = TextureRect.new()
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.visible = false
	add_child(_preview)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = true
			if _touches.size() > 1 or _touch_interrupted:
				_cancel()
				_touch_interrupted = true
				return
			_touch_id = event.index
			_begin(event.position)
		else:
			_touches.erase(event.index)
			if not _touch_interrupted and event.index == _touch_id: _end(event.position)
			if _touches.is_empty():
				_touch_id = -1
				_touch_interrupted = false
	elif event is InputEventScreenDrag and event.index == _touch_id:
		_move(event.position, true)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1 and _touch_id == -1:
		if event.pressed:
			_mouse_active = true
			_begin(event.position)
		elif _mouse_active:
			_end(event.position)
			_mouse_active = false
	elif event is InputEventMouseMotion and _mouse_active and event.device != -1:
		_move(event.position, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_cancel()
		_touches.clear()
		_touch_id = -1
		_touch_interrupted = false
		_mouse_active = false


func _begin(position: Vector2) -> void:
	if _return_tween and _return_tween.is_running():
		_return_tween.kill()
		_preview.remove_meta("returning")
		_preview.visible = false
		_shadow.visible = false
	if is_instance_valid(_selected):
		var target := _find_socket(position)
		if target:
			var selected := _selected
			_selected = null
			selected.set_visual_state("snapped")
			drop_requested.emit(selected, target)
			return
		_selected.set_visual_state("resting")
		_selected = null
	else:
		_selected = null
	_tile = _find_tile(position)
	_pressed_at = position
	_dragging = false
	if _tile: _tile.set_visual_state("pressed")


func _move(position: Vector2, touch: bool) -> void:
	if not is_instance_valid(_tile): return
	if not _dragging and position.distance_to(_pressed_at) >= drag_threshold:
		_dragging = true
		_preview.texture = _tile.get_node("Texture").texture
		_preview.size = _tile.size * 1.08
		_preview.visible = true
		_shadow.texture = _preview.texture
		_shadow.size = _preview.size
		_shadow.visible = true
		_tile.set_visual_state("dragging")
		_tile.visible = false
	if _dragging:
		var preview_position := position + (finger_offset if touch else Vector2.ZERO)
		var target := _find_socket(preview_position)
		_set_socket(target)
		if is_instance_valid(target):
			# Magnetically snap preview cleanly into the drop frameholder
			var local_rect := Rect2(Vector2(2, 2), (target.size - Vector2(4, 4)).max(Vector2.ZERO))
			if target.has_method("tile_content_rect"): local_rect = target.tile_content_rect()
			var screen_rect: Rect2 = target.get_global_transform_with_canvas() * local_rect
			_preview.size = screen_rect.size
			_preview.position = screen_rect.position
			_shadow.size = screen_rect.size
			_shadow.position = _preview.position + Vector2(0, 4)
		else:
			_preview.size = _tile.size * 1.08
			_preview.position = preview_position - _preview.size / 2
			_shadow.size = _preview.size
			_shadow.position = _preview.position + Vector2(0, 10)


func _end(position: Vector2) -> void:
	if not is_instance_valid(_tile): return
	if _dragging:
		if is_instance_valid(_socket):
			var dropped := _tile
			var target := _socket
			dropped.set_visual_state("snapped")
			_clear_drag()
			drop_requested.emit(dropped, target)
			return
		else:
			drag_cancelled.emit(_tile)
			_tile.set_visual_state("resting")
			_return_preview(_tile)
	else:
		_selected = _tile
		_selected.set_visual_state("lifted")
		tile_selected.emit(_selected)
	_clear_drag()


func _cancel() -> void:
	if is_instance_valid(_tile):
		drag_cancelled.emit(_tile)
		_tile.set_visual_state("resting")
	if is_instance_valid(_selected): _selected.set_visual_state("resting")
	_selected = null
	_clear_drag()


func _clear_drag() -> void:
	_set_socket(null)
	if is_instance_valid(_tile): _tile.visible = true
	_tile = null
	_dragging = false
	if not _preview.has_meta("returning"):
		_preview.visible = false
		_shadow.visible = false


func _return_preview(tile: Control) -> void:
	if Engine.get_meta("syntaxtiles_reduced_motion", false):
		_preview.visible = false
		_shadow.visible = false
		return
	_preview.set_meta("returning", true)
	var origin := tile.get_global_transform_with_canvas() * Vector2.ZERO
	_return_tween = create_tween()
	_return_tween.tween_property(_preview, "position", origin, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_return_tween.parallel().tween_property(_shadow, "position", origin + Vector2(0, 4), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_return_tween.tween_callback(func() -> void:
		_preview.visible = false
		_shadow.visible = false
		_preview.remove_meta("returning")
	)


func _set_socket(socket: Control) -> void:
	if is_instance_valid(_socket): _socket.set_highlight(false)
	_socket = socket
	if is_instance_valid(_socket): _socket.set_highlight(true)


func _hit(control: Control, position: Vector2) -> bool:
	if not control.is_visible_in_tree() or not Rect2(Vector2.ZERO, control.size).has_point(control.get_global_transform_with_canvas().affine_inverse() * position): return false
	var ancestor := control.get_parent()
	while ancestor is Control:
		if ancestor.clip_contents and not Rect2(Vector2.ZERO, ancestor.size).has_point(ancestor.get_global_transform_with_canvas().affine_inverse() * position): return false
		ancestor = ancestor.get_parent()
	return true


func _find_tile(position: Vector2) -> Control:
	var tiles := get_tree().get_nodes_in_group("physical_tiles")
	tiles.reverse()
	for tile in tiles:
		if tile.interaction_enabled and tile.visual_state not in ["disabled", "locked"] and _hit(tile, position): return tile
	return null


func _find_socket(position: Vector2) -> Control:
	var sockets := get_tree().get_nodes_in_group("tile_sockets")
	sockets.reverse()
	for socket in sockets:
		if socket.accepts_tiles and _hit(socket, position): return socket
	return null
