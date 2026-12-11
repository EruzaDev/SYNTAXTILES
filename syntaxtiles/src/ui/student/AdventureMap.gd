extends Control

signal level_selected(level_id: String)
const NODE = preload("res://src/ui/components/LevelNode.tscn")
const MAPS := [preload("res://assets/level_map/level_bg1.png"), preload("res://assets/level_map/level_bg2.png")]
const ANCHORS := [Vector2(0.47, 0.90), Vector2(0.52, 0.73), Vector2(0.40, 0.56), Vector2(0.60, 0.39), Vector2(0.43, 0.20)]
var _scroll: ScrollContainer
var _canvas: Control
var nodes := {}
var _focus_y := 0.0


func setup(lesson: Dictionary, states: Array) -> void:
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_canvas = Control.new()
	var width := maxf(280, get_viewport_rect().size.x - 32)
	var section_height := width * 1024.0 / 426.0
	var sections := maxi(1, ceili(float(states.size()) / 5.0))
	_canvas.custom_minimum_size = Vector2(width, sections * section_height)
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_canvas)
	var authored: Variant = lesson.settings.get("map_anchor_points", [])
	for section in range(sections):
		var background := TextureRect.new()
		background.texture = MAPS[section % MAPS.size()]
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background.size = Vector2(width, section_height)
		background.position = Vector2(0, (sections - section - 1) * section_height)
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(background)
	for i in range(states.size()):
		var state: Dictionary = states[i]
		var section := i / 5
		var anchor: Vector2 = ANCHORS[i % ANCHORS.size()]
		if authored is Array and i < authored.size() and authored[i] is Array and authored[i].size() == 2:
			anchor = Vector2(clampf(float(authored[i][0]), 0.1, 0.9), clampf(float(authored[i][1]), 0.08, 0.92))
		var position := Vector2(anchor.x * width - 37, (sections - section - 1) * section_height + anchor.y * section_height - 32)
		var button = NODE.instantiate()
		button.name = "Level%d" % (i + 1)
		button.label = str(i + 1) if state.unlocked else "LOCK"
		button.position = position
		button.size = Vector2(74, 64)
		button.modulate = Color.WHITE if state.unlocked else Color(0.45, 0.45, 0.45)
		button.pressed.connect(func() -> void: level_selected.emit(state.level_id))
		_canvas.add_child(button)
		if not state.unlocked: button.get_node("Label").add_theme_font_size_override("font_size", 14)
		nodes[state.level_id] = button
		var stars := Label.new()
		stars.text = "★".repeat(int(state.stars)) + "☆".repeat(3 - int(state.stars))
		stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stars.add_theme_font_size_override("font_size", 15)
		stars.add_theme_color_override("font_color", Color("ffe66d"))
		stars.add_theme_constant_override("outline_size", 3)
		stars.add_theme_color_override("font_outline_color", Color("583715"))
		stars.position = position + Vector2(-5, 55)
		stars.size = Vector2(84, 24)
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(stars)
		if state.completed and not state.current:
			var completion := Label.new()
			completion.text = "MASTERED" if state.mastered else "COMPLETE"
			completion.position = position + Vector2(-10, -22)
			completion.size = Vector2(94, 20)
			completion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			completion.add_theme_font_size_override("font_size", 11)
			completion.add_theme_constant_override("outline_size", 3)
			completion.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_canvas.add_child(completion)
		if state.current:
			_focus_y = position.y
			var flag := Label.new()
			flag.text = "CURRENT"
			flag.position = position + Vector2(-6, -24)
			flag.size = Vector2(86, 22)
			flag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			flag.add_theme_font_size_override("font_size", 12)
			flag.add_theme_constant_override("outline_size", 3)
			flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_canvas.add_child(flag)
	call_deferred("_focus_current")


func _focus_current() -> void:
	_scroll.scroll_vertical = maxi(0, int(_focus_y - _scroll.size.y * 0.5))
