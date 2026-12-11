class_name LoadingScreen
extends CanvasLayer

signal finished

const ANIMATED_BG := preload("res://src/ui/components/AnimatedMeadowBackground.tscn")
const IDLE_MOTION := preload("res://src/ui/components/IdleMotion.gd")
const MENU_FONT := preload("res://assets/fonts/MatchaBlock.otf")
const DEV_FONTS := preload("res://src/ui/components/DevFontCatalog.gd")
const LOGO := preload("res://assets/branding/glossy_syntaxtiles_puzzle_logo.png")
const STYLE := preload("res://src/ui/components/GameStyle.gd")
const DEFAULT_MESSAGES := [
	"Preparing Emerald Meadows...",
	"Polishing grammar tiles...",
	"Setting up your adventure...",
	"Ready!",
]

var _root: Control
var _margin: MarginContainer
var _column: VBoxContainer
var _tiles_row: HBoxContainer
var _tile_holders: Array[Control] = []
var _logo_holder: Control
var _loading_card: PanelContainer
var _progress_bar: ProgressBar
var _status_label: Label
var _percent_label: Label
var _tile_nodes: Array[Control] = []
var _logo_node: Control

var _duration: float = 1.8
var _elapsed: float = 0.0
var _progress: float = 0.0
var _messages: Array[String] = []
var _active: bool = false
var _closing: bool = false


func _ready() -> void:
	layer = 140
	_build()
	_root.resized.connect(_apply_responsive_layout)
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if not is_instance_valid(_root) or not is_instance_valid(_margin):
		return
	var view_size := _root.size
	if view_size.x <= 1.0 or view_size.y <= 1.0:
		view_size = _root.get_viewport_rect().size
	var compact_h := view_size.y < 640.0
	var compact_w := view_size.x < 350.0
	# Keep content centered and capped at 420px on wide/tablet/desktop screens
	var max_content_w := 420.0
	var h_margin := 16 if compact_w else 22
	if view_size.x > max_content_w + 44.0:
		h_margin = int(round((view_size.x - max_content_w) * 0.5))
	var v_margin := 16 if compact_h else 34
	_margin.add_theme_constant_override("margin_left", h_margin)
	_margin.add_theme_constant_override("margin_right", h_margin)
	_margin.add_theme_constant_override("margin_top", v_margin)
	_margin.add_theme_constant_override("margin_bottom", v_margin)
	if is_instance_valid(_column):
		_column.add_theme_constant_override("separation", 8 if compact_h else 14)
	var tile_dim := 40.0 if (compact_h or compact_w) else 48.0
	if is_instance_valid(_tiles_row):
		_tiles_row.custom_minimum_size.y = tile_dim + 10.0
		_tiles_row.add_theme_constant_override("separation", 16 if compact_w else 24)
	for i in range(_tile_holders.size()):
		if is_instance_valid(_tile_holders[i]):
			_tile_holders[i].custom_minimum_size = Vector2(tile_dim, tile_dim)
		if i < _tile_nodes.size() and is_instance_valid(_tile_nodes[i]):
			_tile_nodes[i].size = Vector2(tile_dim, tile_dim)
	if is_instance_valid(_logo_holder):
		_logo_holder.custom_minimum_size.y = 84.0 if compact_h else 118.0


func start(duration: float = 1.8, custom_messages: Array[String] = []) -> void:
	_duration = maxf(0.15, duration)
	_elapsed = 0.0
	_progress = 0.0
	_closing = false
	_active = true
	_messages.clear()
	if custom_messages.is_empty():
		for msg in DEFAULT_MESSAGES:
			_messages.append(msg)
	else:
		for msg in custom_messages:
			_messages.append(msg)
	_apply_progress(0.0)


func set_progress(ratio: float, message: String = "") -> void:
	_progress = clampf(ratio, 0.0, 1.0)
	_apply_progress(_progress, message)


func dismiss() -> void:
	if _closing:
		return
	_closing = true
	_active = false
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if not _active or _closing:
		return
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	_elapsed += delta
	var raw_t := clampf(_elapsed / _duration, 0.0, 1.0)
	# Smooth ease-out-in feel so the bar accelerates naturally and finishes crisply
	_progress = raw_t * raw_t * (3.0 - 2.0 * raw_t)
	_apply_progress(_progress)

	if not reduced:
		for i in range(_tile_nodes.size()):
			var tile := _tile_nodes[i]
			if is_instance_valid(tile):
				tile.position.y = sin(_elapsed * 4.2 + float(i) * 0.9) * 5.0

	if raw_t >= 1.0:
		_finish_transition()


func _finish_transition() -> void:
	if _closing:
		return
	_closing = true
	_active = false
	_apply_progress(1.0, _messages[_messages.size() - 1] if not _messages.is_empty() else "Ready!")
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	if reduced or not is_inside_tree():
		finished.emit()
		queue_free()
		return
	var tw := create_tween()
	tw.tween_interval(0.18)
	tw.tween_property(_root, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _apply_progress(ratio: float, explicit_message: String = "") -> void:
	var pct := int(round(clampf(ratio, 0.0, 1.0) * 100.0))
	if is_instance_valid(_progress_bar):
		_progress_bar.value = ratio * 100.0
	if is_instance_valid(_percent_label):
		_percent_label.text = "%d%%" % pct
	if is_instance_valid(_status_label):
		if not explicit_message.is_empty():
			_status_label.text = explicit_message
		elif not _messages.is_empty():
			var idx := mini(_messages.size() - 1, int(floor(ratio * float(_messages.size() - 1) + 0.001)))
			if ratio >= 0.99:
				idx = _messages.size() - 1
			_status_label.text = _messages[idx]


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	var loading_theme := Theme.new()
	loading_theme.default_font = MENU_FONT
	_root.theme = loading_theme
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var bg := ANIMATED_BG.instantiate()
	bg.name = "Background"
	_root.add_child(bg)

	var margin := MarginContainer.new()
	_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 22)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	_root.add_child(margin)

	var column := VBoxContainer.new()
	_column = column
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	# Top carved cedar banner matching Welcome header plaque
	var top_center := CenterContainer.new()
	column.add_child(top_center)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(22, 7))
	top_center.add_child(pill)
	var pill_label := Label.new()
	pill_label.text = "Emerald Meadows Adventure"
	pill_label.add_theme_font_size_override("font_size", 14)
	pill_label.add_theme_color_override("font_color", Color("ffe7a0"))
	pill_label.add_theme_constant_override("outline_size", 4)
	pill_label.add_theme_color_override("font_outline_color", Color("2b1207"))
	pill.add_child(pill_label)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(top_spacer)

	# Decorative bobbing S / V / O tiles
	var tiles_row := HBoxContainer.new()
	_tiles_row = tiles_row
	tiles_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tiles_row.add_theme_constant_override("separation", 24)
	tiles_row.custom_minimum_size.y = 58
	column.add_child(tiles_row)

	_tile_nodes.clear()
	_tile_holders.clear()
	for item in [
		["welcome_subject_blank.png", "S", "1e40af"],
		["welcome_verb_blank.png", "V", "a16207"],
		["welcome_object_blank.png", "O", "6b21a8"],
	]:
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(48, 48)
		tiles_row.add_child(holder)
		_tile_holders.append(holder)

		var tile := TextureRect.new()
		tile.texture = load("res://assets/branding/" + item[0])
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.size = Vector2(48, 48)
		holder.add_child(tile)
		_tile_nodes.append(tile)

		var letter := Label.new()
		letter.text = item[1]
		letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 17)
		letter.add_theme_color_override("font_color", Color(item[2]))
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(letter)

	# Official glossy logo
	var logo_holder := Control.new()
	_logo_holder = logo_holder
	logo_holder.custom_minimum_size = Vector2(0, 118)
	column.add_child(logo_holder)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo_holder.add_child(logo)
	_logo_node = logo
	IDLE_MOTION.attach_logo(logo)

	var tagline := Label.new()
	tagline.text = "Build. Analyze. Justify."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 18)
	tagline.add_theme_constant_override("outline_size", 5)
	tagline.add_theme_color_override("font_color", Color("ffe7a0"))
	tagline.add_theme_color_override("font_outline_color", Color("2b1207"))
	column.add_child(tagline)

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom_spacer)

	# Bottom illustrated birch wooden loading panel (keep height >= 104 so 9-slice corners never fold)
	var wood_frame := PanelContainer.new()
	_loading_card = wood_frame
	wood_frame.custom_minimum_size = Vector2(0, 104)
	wood_frame.add_theme_stylebox_override("panel", STYLE.svg_plaque(28, 22))
	column.add_child(wood_frame)

	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 8)
	wood_frame.add_child(card_box)

	var header_row := HBoxContainer.new()
	card_box.add_child(header_row)

	_status_label = Label.new()
	_status_label.text = DEFAULT_MESSAGES[0]
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.clip_text = true
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.add_theme_font_override("font", DEV_FONTS.current_body_font())
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color("231910"))
	header_row.add_child(_status_label)

	_percent_label = Label.new()
	_percent_label.text = "0%"
	_percent_label.add_theme_font_size_override("font_size", 14)
	_percent_label.add_theme_color_override("font_color", Color("006030"))
	header_row.add_child(_percent_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.name = "LoadingBar"
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 18)

	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color("1f2d3d")
	track_style.border_color = Color("141f2b")
	track_style.set_border_width_all(2)
	track_style.set_corner_radius_all(9)
	_progress_bar.add_theme_stylebox_override("background", track_style)

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color("15803d")
	fill_style.border_color = Color("f59e0b")
	fill_style.border_width_top = 2
	fill_style.border_width_bottom = 2
	fill_style.set_corner_radius_all(7)
	_progress_bar.add_theme_stylebox_override("fill", fill_style)

	card_box.add_child(_progress_bar)
