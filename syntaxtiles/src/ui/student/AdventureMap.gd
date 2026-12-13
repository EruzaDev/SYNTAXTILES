extends Control

signal level_selected(level_id: String)

const NODE := preload("res://src/ui/components/LevelNode.tscn")
const MAP_TEXTURE := preload("res://assets/level_map/background_levels.jpeg")
const MAP_TEXTURES := {
	"emerald-meadows": "res://assets/level_map/background_levels.jpeg",
	"enchanted-forest": "res://assets/level_map/map_enchanted_forest.webp",
	"tropical-ruins": "res://assets/level_map/map_tropical_ruins.webp",
	"frostpeak-kingdom": "res://assets/level_map/map_frostpeak_kingdom.webp",
	"golden-oasis": "res://assets/level_map/map_golden_oasis.webp",
	"sugarshire": "res://assets/level_map/map_sugarshire.webp",
}
const MAP_NODE_THEMES := {
	"emerald-meadows": {"node": Color.WHITE, "locked": Color(0.58, 0.56, 0.54, 0.92), "trail": Color(1.0, 0.92, 0.45, 0.95), "aura": Color(1.0, 0.88, 0.36, 1.0)},
	"enchanted-forest": {"node": Color(0.68, 1.18, 0.80, 1.0), "locked": Color(0.36, 0.58, 0.44, 0.92), "trail": Color(0.65, 0.96, 0.80, 0.95), "aura": Color(0.32, 0.92, 0.55, 1.0)},
	"tropical-ruins": {"node": Color(0.56, 1.12, 1.06, 1.0), "locked": Color(0.34, 0.56, 0.56, 0.92), "trail": Color(0.60, 0.96, 0.90, 0.95), "aura": Color(0.20, 0.88, 0.82, 1.0)},
	"frostpeak-kingdom": {"node": Color(0.72, 0.98, 1.24, 1.0), "locked": Color(0.42, 0.52, 0.66, 0.92), "trail": Color(0.72, 0.90, 1.0, 0.95), "aura": Color(0.38, 0.78, 1.0, 1.0)},
	"golden-oasis": {"node": Color(1.18, 0.98, 0.54, 1.0), "locked": Color(0.64, 0.52, 0.36, 0.92), "trail": Color(1.0, 0.92, 0.54, 0.95), "aura": Color(1.0, 0.78, 0.24, 1.0)},
	"sugarshire": {"node": Color(1.20, 0.78, 0.98, 1.0), "locked": Color(0.66, 0.46, 0.58, 0.92), "trail": Color(1.0, 0.82, 0.92, 0.95), "aura": Color(0.96, 0.46, 0.72, 1.0)},
}
const MAP_SHADER := preload("res://src/ui/student/map_idle.gdshader")
const STYLE := preload("res://src/ui/components/GameStyle.gd")
const IDLE_MOTION := preload("res://src/ui/components/IdleMotion.gd")
const MAP_AVATAR := preload("res://src/ui/components/MapAvatar.gd")
const SFX := preload("res://src/ui/components/SfxPlayer.gd")
const MUSIC := preload("res://src/ui/components/MusicPlayer.gd")
const CURATED := preload("res://src/infrastructure/CuratedLessonStore.gd")

const TOTAL_MAP_LEVELS := 30

# 30 hand-traced waypoints centered on the cobblestone road in background_levels.jpeg
# from the village entrance at the bottom (Level 1) to the summit castle courtyard (Level 30).
const PATH_ANCHORS: Array[Vector2] = [
	Vector2(0.53, 0.968), # 1  Village entrance
	Vector2(0.54, 0.946), # 2  First wooden footbridge
	Vector2(0.42, 0.926), # 3  Past footbridge toward well
	Vector2(0.44, 0.905), # 4  Red-roof cottage & wishing well
	Vector2(0.61, 0.888), # 5  Garden patch curve
	Vector2(0.39, 0.862), # 6  Smoking thatch cottage bend
	Vector2(0.56, 0.842), # 7  Village square house
	Vector2(0.65, 0.818), # 8  Stream bend
	Vector2(0.52, 0.798), # 9  Second wooden bridge
	Vector2(0.40, 0.768), # 10 Wooden cart & watchtower
	Vector2(0.60, 0.742), # 11 Watchtower overlook
	Vector2(0.62, 0.714), # 12 Golden wheat field curve
	Vector2(0.42, 0.688), # 13 Meadow cottage
	Vector2(0.43, 0.658), # 14 Apple orchard path
	Vector2(0.66, 0.638), # 15 Carrot garden curve
	Vector2(0.79, 0.614), # 16 Grazing sheep bend
	Vector2(0.44, 0.594), # 17 Wooden archway gate
	Vector2(0.27, 0.572), # 18 Lower waterfall bend
	Vector2(0.45, 0.548), # 19 Third wooden bridge exit
	Vector2(0.61, 0.520), # 20 Upper wishing well
	Vector2(0.32, 0.484), # 21 Twin cottages bend
	Vector2(0.52, 0.456), # 22 Windmill hillside
	Vector2(0.65, 0.428), # 23 Orchard cliff bend
	Vector2(0.32, 0.402), # 24 Stone bridge approach
	Vector2(0.40, 0.376), # 25 Stone arch bridge
	Vector2(0.68, 0.348), # 26 Mountain waterfall overlook
	Vector2(0.60, 0.305), # 27 Fourth wooden bridge
	Vector2(0.29, 0.264), # 28 Pine ridge
	Vector2(0.70, 0.214), # 29 Ruin archway & waterfall cliff
	Vector2(0.34, 0.132), # 30 Castle courtyard fountain
]

# Intermediate road centerpoints between anchor[i] and anchor[i + 1] so the dotted
# trail hugs every cobblestone curve, bridge, and cliff switchback without cutting corners.
const SEGMENT_WAYPOINTS := {
	0: [Vector2(0.55, 0.958)],
	1: [Vector2(0.46, 0.936)],
	2: [Vector2(0.39, 0.914)],
	3: [Vector2(0.55, 0.900), Vector2(0.62, 0.894)],
	4: [Vector2(0.49, 0.882), Vector2(0.37, 0.872)],
	5: [Vector2(0.48, 0.854)],
	6: [Vector2(0.64, 0.832)],
	7: [Vector2(0.60, 0.808)],
	8: [Vector2(0.43, 0.788), Vector2(0.38, 0.778)],
	9: [Vector2(0.49, 0.758)],
	10: [Vector2(0.65, 0.728)],
	11: [Vector2(0.51, 0.703)],
	12: [Vector2(0.39, 0.674)],
	13: [Vector2(0.55, 0.649)],
	14: [Vector2(0.76, 0.630), Vector2(0.81, 0.622)],
	15: [Vector2(0.68, 0.602), Vector2(0.56, 0.597)],
	16: [Vector2(0.33, 0.591), Vector2(0.26, 0.582)],
	17: [Vector2(0.36, 0.558)],
	18: [Vector2(0.56, 0.538), Vector2(0.62, 0.529)],
	19: [Vector2(0.51, 0.506), Vector2(0.39, 0.496)],
	20: [Vector2(0.36, 0.468), Vector2(0.44, 0.461)],
	21: [Vector2(0.61, 0.446), Vector2(0.67, 0.436)],
	22: [Vector2(0.52, 0.418), Vector2(0.40, 0.411)],
	23: [Vector2(0.26, 0.391), Vector2(0.31, 0.382)],
	24: [Vector2(0.56, 0.367), Vector2(0.67, 0.358)],
	25: [Vector2(0.67, 0.334), Vector2(0.62, 0.322), Vector2(0.63, 0.314)],
	26: [Vector2(0.49, 0.292), Vector2(0.35, 0.282)],
	27: [Vector2(0.30, 0.248), Vector2(0.44, 0.237), Vector2(0.62, 0.227)],
	28: [
		Vector2(0.74, 0.203),
		Vector2(0.67, 0.194),
		Vector2(0.60, 0.186),
		Vector2(0.44, 0.178),
		Vector2(0.24, 0.172),
		Vector2(0.15, 0.163),
		Vector2(0.27, 0.154),
		Vector2(0.39, 0.145),
	],
}

# Ambient landmark coordinates on background_levels.jpeg
const CHIMNEYS: Array[Vector2] = [
	Vector2(0.26, 0.895),
	Vector2(0.24, 0.862),
	Vector2(0.68, 0.462),
	Vector2(0.80, 0.476),
]

const WATERFALLS: Array[Vector2] = [
	Vector2(0.23, 0.634),
	Vector2(0.76, 0.542),
	Vector2(0.25, 0.356),
	Vector2(0.52, 0.208),
	Vector2(0.87, 0.136),
]

const LANTERN_POS := Vector2(0.555, 0.172)

var _scroll: ScrollContainer
var _canvas: Control
var _backdrop: TextureRect
var _shader_mat: ShaderMaterial
var _atmosphere: Control
var _current_ring_pos: Vector2 = Vector2(-1000.0, -1000.0)
var _node_centers: Array[Vector2] = []
var _node_items: Array[Dictionary] = []
var _unlocked_count: int = 1
var _current_index: int = 0
var _elapsed: float = 0.0
var _focus_y: float = 0.0
var _focus_ratio: float = 0.94
var _map_width: float = 358.0
var _map_height: float = 2864.0
var _has_focused: bool = false
var _dragging: bool = false
var _drag_last_y: float = 0.0
var _avatar: MapAvatar
var _avatar_level_index: int = 0
var _profile: Dictionary = {}
var _walk_path: Array[Vector2] = []
var _walk_total_len: float = 0.0
var _walk_dist: float = 0.0
var _walk_speed: float = 140.0
var _walking_active: bool = false
var _walk_target_index: int = 0
var _walk_on_arrived: Callable = Callable()
var _travel_mode: String = "none" # "none", "bird", "teleport"
var _travel_t: float = 0.0
var _travel_dur: float = 1.45
var _travel_from: Vector2 = Vector2.ZERO
var _travel_to: Vector2 = Vector2.ZERO
var _zone_music: String = ""
var _active_map_tex: Texture2D = MAP_TEXTURE
var _active_map_id: String = "emerald-meadows"
var _is_curated_map: bool = false
var nodes := {}


func _ready() -> void:
	resized.connect(_relayout)


func setup(lesson: Dictionary, states: Array, profile: Dictionary = {}) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	nodes.clear()
	_node_centers.clear()
	_node_items.clear()
	_unlocked_count = 1
	_current_index = 0
	_current_ring_pos = Vector2(-1000.0, -1000.0)
	_has_focused = false
	_walking_active = false
	_travel_mode = "none"
	_zone_music = ""
	_walk_path.clear()
	_profile = profile.duplicate(true) if profile is Dictionary else {}
	var map_id := str(lesson.get("settings", {}).get("map_id", lesson.get("mapId", "emerald-meadows"))) if lesson is Dictionary else "emerald-meadows"
	_active_map_id = map_id
	var map_path: String = str(MAP_TEXTURES.get(map_id, "res://assets/level_map/background_levels.jpeg"))
	var loaded_tex: Variant = load(map_path) if ResourceLoader.exists(map_path) else MAP_TEXTURE
	_active_map_tex = loaded_tex if loaded_tex is Texture2D else MAP_TEXTURE
	var is_classic_fmt := lesson is Dictionary and str(lesson.get("format", "")) == "syntaxtiles_classic_lesson"
	_is_curated_map = lesson is Dictionary and not is_classic_fmt and (str(lesson.get("format", "")) == "syntaxtiles_curated_lesson" or lesson.has("mapId"))

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)

	_canvas = Control.new()
	var view_w := size.x if size.x > 1.0 else maxf(280.0, get_viewport_rect().size.x - 32.0)
	_map_width = maxf(280.0, view_w)
	var tex_size := _active_map_tex.get_size()
	var aspect := tex_size.y / maxf(tex_size.x, 1.0)
	_map_height = _map_width * aspect
	_canvas.custom_minimum_size = Vector2(_map_width, _map_height)
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_canvas)

	_backdrop = TextureRect.new()
	_backdrop.name = "MapBackdrop"
	_backdrop.texture = _active_map_tex
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.size = Vector2(_map_width, _map_height)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_PASS
	_backdrop.gui_input.connect(_on_map_gui_input)
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = MAP_SHADER
	_backdrop.material = _shader_mat
	_canvas.add_child(_backdrop)

	_atmosphere = Control.new()
	_atmosphere.name = "MapAtmosphere"
	_atmosphere.size = Vector2(_map_width, _map_height)
	_atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmosphere.draw.connect(_draw_atmosphere)
	_canvas.add_child(_atmosphere)

	var authored: Variant = lesson.get("settings", {}).get("map_anchor_points", []) if lesson is Dictionary else []
	var total_nodes := maxi(1, states.size()) if (_is_curated_map and not states.is_empty()) else maxi(TOTAL_MAP_LEVELS, states.size())
	var node_w := 44.0
	var node_h := 40.0
	_focus_y = _map_height * 0.94

	for i in range(total_nodes):
		var anchor := _anchor_for_index(i, authored)
		var center := Vector2(anchor.x * _map_width, anchor.y * _map_height)
		_node_centers.append(center)
		var pos := center - Vector2(node_w * 0.5, node_h * 0.5)

		var is_real := i < states.size()
		var state: Dictionary = states[i] if is_real else {
			"level_id": "upcoming-%d" % (i + 1),
			"unlocked": false,
			"completed": false,
			"mastered": false,
			"current": (states.is_empty() and i == 0),
			"stars": 0,
		}
		if bool(state.unlocked):
			_unlocked_count = maxi(_unlocked_count, i + 1)

		var button = NODE.instantiate()
		button.name = "Level%d" % (i + 1)
		button.label = str(i + 1)
		button.position = pos
		button.size = Vector2(node_w, node_h)
		button.custom_minimum_size = Vector2(node_w, node_h)

		var lbl: Label = button.get_node("Label")
		lbl.add_theme_font_override("font", STYLE.TITLE_FONT)
		lbl.add_theme_font_size_override("font_size", 15)

		var map_theme: Dictionary = MAP_NODE_THEMES.get(_active_map_id, MAP_NODE_THEMES["emerald-meadows"])
		var stars_count := int(state.stars)
		if stars_count >= 3:
			# 3 Stars — Gleaming Gold podium
			button.modulate = Color(1.22, 1.04, 0.36, 1.0)
			lbl.add_theme_color_override("font_color", Color("3b1d05"))
			lbl.add_theme_constant_override("outline_size", 0)
		elif stars_count == 2:
			# 2 Stars — Bright Silver podium
			button.modulate = Color(0.92, 0.98, 1.12, 1.0)
			lbl.add_theme_color_override("font_color", Color("1e293b"))
			lbl.add_theme_constant_override("outline_size", 0)
		elif stars_count == 1:
			# 1 Star — Warm Bronze podium
			button.modulate = Color(1.04, 0.62, 0.34, 1.0)
			lbl.add_theme_color_override("font_color", Color("2b1205"))
			lbl.add_theme_constant_override("outline_size", 0)
		elif bool(state.unlocked) or bool(state.current):
			button.modulate = map_theme["node"]
			lbl.add_theme_color_override("font_color", Color("261005"))
			lbl.add_theme_constant_override("outline_size", 0)
		else:
			button.modulate = map_theme["locked"]
			lbl.add_theme_color_override("font_color", Color("fff6dc"))
			lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
			lbl.add_theme_constant_override("outline_size", 3)

		var level_id := str(state.level_id)
		button.pressed.connect(func() -> void: level_selected.emit(level_id))
		_canvas.add_child(button)
		if is_real:
			nodes[level_id] = button

		var stars_lbl: Label = null
		# Stars beneath real or unlocked levels
		if is_real or bool(state.unlocked):
			var stars := Label.new()
			stars.text = "★".repeat(int(state.stars)) + "☆".repeat(3 - int(state.stars))
			stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stars.add_theme_font_size_override("font_size", 11)
			stars.add_theme_color_override("font_color", Color("ffe66d"))
			stars.add_theme_constant_override("outline_size", 3)
			stars.add_theme_color_override("font_outline_color", Color("3b1a08"))
			stars.position = pos + Vector2(-10, node_h)
			stars.size = Vector2(node_w + 20, 15)
			stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_canvas.add_child(stars)
			stars_lbl = stars

		var badge_lbl: Label = null
		if bool(state.completed) and not bool(state.current):
			var completion := Label.new()
			completion.text = "MASTERED" if bool(state.mastered) else "CLEAR"
			completion.position = pos + Vector2(node_w + 4, (node_h - 16.0) * 0.5)
			completion.size = Vector2(68, 16)
			completion.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			completion.add_theme_font_override("font", STYLE.TITLE_FONT)
			completion.add_theme_font_size_override("font_size", 10)
			completion.add_theme_color_override("font_color", Color("c8ffda"))
			completion.add_theme_color_override("font_outline_color", Color("0b3b1e"))
			completion.add_theme_constant_override("outline_size", 3)
			completion.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_canvas.add_child(completion)
			badge_lbl = completion

		var flag_lbl: Label = null
		if bool(state.current):
			_current_index = i
			_focus_y = center.y
			_focus_ratio = anchor.y
			_current_ring_pos = center
			IDLE_MOTION.attach(button, 0.0, 0.045, 0.0, 2.2, 0.0, false)
			var flag := Label.new()
			flag.text = "CURRENT" if is_real else "START"
			flag.position = pos + Vector2(node_w + 4, (node_h - 18.0) * 0.5)
			flag.size = Vector2(68, 18)
			flag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			flag.add_theme_font_override("font", STYLE.TITLE_FONT)
			flag.add_theme_font_size_override("font_size", 11)
			flag.add_theme_color_override("font_color", Color("ffe7a0"))
			flag.add_theme_color_override("font_outline_color", Color("2b1207"))
			flag.add_theme_constant_override("outline_size", 4)
			flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_canvas.add_child(flag)
			IDLE_MOTION.attach(flag, 3.0, 0.0, 0.0, 2.2, 0.0, true)
			flag_lbl = flag

		_node_items.append({
			"anchor": anchor,
			"button": button,
			"stars": stars_lbl,
			"badge": badge_lbl,
			"flag": flag_lbl,
			"is_current": bool(state.current),
			"completed": bool(state.completed),
			"star_count": stars_count,
			"level_id": level_id,
		})

	# Place the player's avatar on the previous level they played (or current level)
	var saved_idx := int(_profile.get("last_map_level_index", -1))
	if saved_idx >= 0 and saved_idx < total_nodes:
		_avatar_level_index = saved_idx
	else:
		_avatar_level_index = clampi(_current_index, 0, total_nodes - 1)
	_avatar = MAP_AVATAR.new()
	_avatar.name = "PlayerAvatar"
	_avatar.z_index = 10
	var p_gender := str(_profile.get("player_gender", "male"))
	var p_name := str(_profile.get("player_name", ""))
	_avatar.set_avatar(p_gender, p_name)
	_canvas.add_child(_avatar)
	_update_zone_music_for_index(_avatar_level_index)

	call_deferred("_relayout")


func _relayout() -> void:
	if not is_instance_valid(_scroll) or not is_instance_valid(_canvas):
		return
	var target_w := size.x
	if target_w <= 1.0:
		target_w = _scroll.size.x
	if target_w <= 1.0:
		return
	var tex_size := _active_map_tex.get_size()
	var aspect := tex_size.y / maxf(tex_size.x, 1.0)
	_map_width = target_w
	_map_height = _map_width * aspect
	_canvas.custom_minimum_size = Vector2(_map_width, _map_height)
	_canvas.size = Vector2(_map_width, _map_height)
	if is_instance_valid(_backdrop):
		_backdrop.size = Vector2(_map_width, _map_height)
	if is_instance_valid(_atmosphere):
		_atmosphere.size = Vector2(_map_width, _map_height)
		_atmosphere.queue_redraw()
	var node_scale := clampf(_map_width / 360.0, 0.80, 1.55)
	var node_w := 42.0 * node_scale
	var node_h := 38.0 * node_scale
	var font_sz := int(round(15.0 * node_scale))
	_node_centers.clear()
	for entry in _node_items:
		var anchor: Vector2 = entry.anchor
		var center := Vector2(anchor.x * _map_width, anchor.y * _map_height)
		_node_centers.append(center)
		var pos := center - Vector2(node_w * 0.5, node_h * 0.5)
		var btn: Control = entry.button
		if is_instance_valid(btn):
			btn.custom_minimum_size = Vector2(node_w, node_h)
			btn.position = pos
			btn.size = Vector2(node_w, node_h)
			var btn_lbl: Label = btn.get_node_or_null("Label")
			if is_instance_valid(btn_lbl):
				btn_lbl.add_theme_font_size_override("font_size", font_sz)
		var place_left := anchor.x > 0.56
		var side_w := 68.0 * node_scale
		var side_gap := 5.0 * node_scale
		if entry.stars != null and is_instance_valid(entry.stars):
			var stars_h := 13.0 * node_scale
			entry.stars.add_theme_font_size_override("font_size", maxi(8, int(round(10.0 * node_scale))))
			entry.stars.position = pos + Vector2(-10.0 * node_scale, node_h + 0.5)
			entry.stars.size = Vector2(node_w + 20.0 * node_scale, stars_h)
		if entry.badge != null and is_instance_valid(entry.badge):
			var bh := 16.0 * node_scale
			entry.badge.size = Vector2(side_w, bh)
			entry.badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if place_left else HORIZONTAL_ALIGNMENT_LEFT
			entry.badge.position = Vector2(pos.x - side_w - side_gap if place_left else pos.x + node_w + side_gap, pos.y + (node_h - bh) * 0.5)
		if entry.flag != null and is_instance_valid(entry.flag):
			var fh := 18.0 * node_scale
			entry.flag.size = Vector2(side_w, fh)
			entry.flag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if place_left else HORIZONTAL_ALIGNMENT_LEFT
			entry.flag.position = Vector2(pos.x - side_w - side_gap if place_left else pos.x + node_w + side_gap, pos.y + (node_h - fh) * 0.5)
		if bool(entry.is_current):
			_current_ring_pos = center
			_focus_y = center.y
	if is_instance_valid(_avatar) and not _node_centers.is_empty():
		var av_dim := 66.0 * node_scale
		_avatar.set_avatar_size(av_dim)
		var av_idx := clampi(_avatar_level_index, 0, _node_centers.size() - 1)
		if not _walking_active:
			_position_avatar_at(_node_centers[av_idx])
	if not _has_focused:
		_has_focused = true
		_focus_current()
		call_deferred("_focus_current")


func _position_avatar_at(road_pos: Vector2) -> void:
	if not is_instance_valid(_avatar):
		return
	var sz := _avatar.size
	_avatar.position = Vector2(road_pos.x - sz.x * 0.5, road_pos.y - sz.y * 0.92)


func index_for_level_id(level_id: String) -> int:
	for i in range(_node_items.size()):
		if str(_node_items[i].get("level_id", "")) == level_id:
			return i
	if level_id.begins_with("upcoming-"):
		var n := int(level_id.trim_prefix("upcoming-")) - 1
		if n >= 0 and n < _node_items.size():
			return n
	return _avatar_level_index


func build_road_path(from_idx: int, to_idx: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if _node_centers.is_empty():
		return pts
	var a := clampi(from_idx, 0, _node_centers.size() - 1)
	var b := clampi(to_idx, 0, _node_centers.size() - 1)
	pts.append(_node_centers[a])
	if a == b:
		return pts
	var step := 1 if b > a else -1
	var cur := a
	while cur != b:
		var nxt := cur + step
		var seg_key := cur if step > 0 else nxt
		var wps: Array = []
		if _is_curated_map:
			wps = CURATED.road_subpath(_active_map_id, _node_centers.size(), seg_key)
		elif SEGMENT_WAYPOINTS.has(seg_key):
			wps = SEGMENT_WAYPOINTS[seg_key]
		if not wps.is_empty():
			if step > 0:
				for wp in wps:
					pts.append(Vector2(wp.x * _map_width, wp.y * _map_height))
			else:
				for k in range(wps.size() - 1, -1, -1):
					var wp: Vector2 = wps[k]
					pts.append(Vector2(wp.x * _map_width, wp.y * _map_height))
		pts.append(_node_centers[nxt])
		cur = nxt
	return pts


func walk_to_level(target_idx: int, on_arrived: Callable = Callable()) -> void:
	if _node_centers.is_empty():
		if on_arrived.is_valid():
			on_arrived.call()
		return
	var clamped := clampi(target_idx, 0, _node_centers.size() - 1)
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	if DisplayServer.get_name() == "headless" or reduced or clamped == _avatar_level_index or not is_instance_valid(_avatar):
		_avatar_level_index = clamped
		_position_avatar_at(_node_centers[clamped])
		if is_instance_valid(_avatar):
			_avatar.set_walking(false)
			_avatar.modulate.a = 1.0
			_avatar.scale = Vector2.ONE
		if on_arrived.is_valid():
			on_arrived.call()
		return

	# Long-distance travel (3+ levels away): Bird shadow pickup for Boy, Star teleport for Girl!
	if absi(clamped - _avatar_level_index) >= 3:
		_walking_active = false
		_walk_target_index = clamped
		_walk_on_arrived = on_arrived
		_travel_from = _node_centers[_avatar_level_index]
		_travel_to = _node_centers[clamped]
		_travel_t = 0.0
		var is_female := str(_profile.get("player_gender", "male")).to_lower() == "female"
		_travel_mode = "teleport" if is_female else "bird"
		_travel_dur = 1.25 if is_female else 1.65
		SFX.play(self, "teleport" if is_female else "fly_swoosh")
		_avatar.set_walking(false, _travel_to.x - _travel_from.x)
		return

	_travel_mode = "none"
	_walk_path = build_road_path(_avatar_level_index, clamped)
	_walk_total_len = _polyline_length(_walk_path)
	if _walk_total_len < 4.0:
		_avatar_level_index = clamped
		_position_avatar_at(_node_centers[clamped])
		if on_arrived.is_valid():
			on_arrived.call()
		return
	_walk_target_index = clamped
	_walk_dist = 0.0
	var s := clampf(_map_width / 360.0, 0.80, 1.55)
	# Keep walk lively (~0.7s for 1 level, capped at ~2.0s for multi-level jumps)
	var desired_dur := clampf(_walk_total_len / (145.0 * s), 0.65, 2.0)
	_walk_speed = _walk_total_len / desired_dur
	_walk_on_arrived = on_arrived
	_walking_active = true
	var initial := _sample_polyline_at(_walk_path, 2.0)
	_avatar.set_walking(true, Vector2(initial.dir).x)


func _anchor_for_index(i: int, authored: Variant) -> Vector2:
	if authored is Array and i < authored.size() and authored[i] is Array and authored[i].size() == 2:
		return Vector2(clampf(float(authored[i][0]), 0.06, 0.94), clampf(float(authored[i][1]), 0.05, 0.985))
	if i < PATH_ANCHORS.size():
		return PATH_ANCHORS[i]
	return PATH_ANCHORS[PATH_ANCHORS.size() - 1]


func _process(delta: float) -> void:
	if _travel_mode != "none" and is_instance_valid(_avatar):
		_update_special_travel(delta)
	elif _walking_active and is_instance_valid(_avatar):
		_walk_dist += _walk_speed * delta
		if _walk_dist >= _walk_total_len:
			_walking_active = false
			_avatar_level_index = _walk_target_index
			_position_avatar_at(_node_centers[_avatar_level_index])
			_avatar.set_walking(false)
			_update_zone_music_for_index(_avatar_level_index)
			var cb := _walk_on_arrived
			_walk_on_arrived = Callable()
			if cb.is_valid():
				cb.call()
		else:
			var sample := _sample_polyline_at(_walk_path, _walk_dist)
			var pos: Vector2 = sample.pos
			var dir: Vector2 = sample.dir
			_position_avatar_at(pos)
			_avatar.set_walking(true, dir.x)
			if is_instance_valid(_scroll):
				var target_scroll := maxi(0, int(pos.y - _scroll.size.y * 0.52))
				_scroll.scroll_vertical = int(lerpf(float(_scroll.scroll_vertical), float(target_scroll), clampf(delta * 7.5, 0.0, 1.0)))
	elif is_instance_valid(_scroll) and _map_height > 10.0:
		# Progressing map music as player scrolls through Village -> Forest -> Deep Cavern/Summit
		var center_ratio := clampf((float(_scroll.scroll_vertical) + _scroll.size.y * 0.5) / _map_height, 0.0, 1.0)
		var zone := "village" if center_ratio > 0.66 else ("forest" if center_ratio > 0.34 else "cavern")
		if zone != _zone_music:
			_zone_music = zone
			MUSIC.play_track(self, zone)
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("motion_scale", 0.0 if reduced else 1.0)
	if reduced:
		return
	_elapsed += delta
	if _elapsed > 6283.185:
		_elapsed = fmod(_elapsed, 6283.185)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("time_sec", _elapsed)
	if is_instance_valid(_atmosphere):
		_atmosphere.queue_redraw()


func _update_zone_music_for_index(level_idx: int) -> void:
	var zone := "village" if level_idx < 10 else ("forest" if level_idx < 20 else "cavern")
	if zone != _zone_music:
		_zone_music = zone
		MUSIC.play_track(self, zone)


func _update_special_travel(delta: float) -> void:
	_travel_t += delta
	var u := clampf(_travel_t / maxf(_travel_dur, 0.1), 0.0, 1.0)
	if u >= 1.0:
		_travel_mode = "none"
		_avatar_level_index = _walk_target_index
		_avatar.modulate.a = 1.0
		_avatar.scale = Vector2.ONE
		_avatar.rotation = 0.0
		_avatar.set_walking(false)
		_position_avatar_at(_travel_to)
		var cb := _walk_on_arrived
		_walk_on_arrived = Callable()
		if cb.is_valid():
			cb.call()
		return

	var focus_y := _travel_from.y
	if _travel_mode == "bird":
		# 0.00..0.22: bird shadow swoops in; 0.22..0.78: lifts & carries knight; 0.78..1.00: sets down & flies off
		var s := clampf(_map_width / 360.0, 0.80, 1.55)
		if u < 0.22:
			_position_avatar_at(_travel_from)
			_avatar.rotation = 0.0
			focus_y = _travel_from.y
		elif u < 0.78:
			var fu := (u - 0.22) / 0.56
			var eased := fu * fu * (3.0 - 2.0 * fu)
			var ground_pos := _travel_from.lerp(_travel_to, eased)
			var lift := sin(fu * PI) * 58.0 * s
			_position_avatar_at(ground_pos + Vector2(0.0, -lift))
			_avatar.rotation = sin(fu * PI * 4.0) * 0.12
			focus_y = ground_pos.y
		else:
			var lu := (u - 0.78) / 0.22
			var bounce := sin(lu * PI) * 6.0 * s
			_position_avatar_at(_travel_to + Vector2(0.0, -bounce))
			_avatar.rotation = 0.0
			focus_y = _travel_to.y
	elif _travel_mode == "teleport":
		# 0.00..0.34: shrink & vanish in magic starlight; 0.34..0.66: streak to target; 0.66..1.00: materialize!
		var sz := _avatar.size
		_avatar.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.85)
		if u < 0.34:
			var vu := u / 0.34
			_position_avatar_at(_travel_from)
			_avatar.modulate.a = 1.0 - vu
			var sc := 1.0 - vu * 0.65
			_avatar.scale = Vector2(sc, 1.0 + vu * 0.35)
			focus_y = _travel_from.y
		elif u < 0.66:
			var su := (u - 0.34) / 0.32
			var eased := su * su * (3.0 - 2.0 * su)
			_avatar.modulate.a = 0.0
			focus_y = lerpf(_travel_from.y, _travel_to.y, eased)
		else:
			var ru := (u - 0.66) / 0.34
			_position_avatar_at(_travel_to)
			_avatar.modulate.a = ru
			var sc := 0.35 + ru * 0.65
			_avatar.scale = Vector2(sc, 1.35 - ru * 0.35)
			focus_y = _travel_to.y

	if is_instance_valid(_scroll):
		var target_scroll := maxi(0, int(focus_y - _scroll.size.y * 0.52))
		_scroll.scroll_vertical = int(lerpf(float(_scroll.scroll_vertical), float(target_scroll), clampf(delta * 8.5, 0.0, 1.0)))


func _sample_polyline_at(pts: Array[Vector2], target_dist: float) -> Dictionary:
	var run := 0.0
	for k in range(pts.size() - 1):
		var a := pts[k]
		var b := pts[k + 1]
		var seg := a.distance_to(b)
		if run + seg >= target_dist and seg > 0.001:
			var u := (target_dist - run) / seg
			return {"pos": a.lerp(b, u), "dir": (b - a).normalized()}
		run += seg
	var last_a := pts[maxi(0, pts.size() - 2)]
	var last_b := pts[pts.size() - 1]
	return {"pos": last_b, "dir": (last_b - last_a).normalized()}


func _polyline_length(pts: Array[Vector2]) -> float:
	var total := 0.0
	for k in range(pts.size() - 1):
		total += pts[k].distance_to(pts[k + 1])
	return total


func _draw_chevron(pos: Vector2, dir: Vector2, radius: float, fill: Color, outline: Color) -> void:
	var fwd := dir.normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tip := pos + fwd * radius * 1.15
	var left_wing := pos - fwd * radius * 0.75 - right * radius * 0.95
	var right_wing := pos - fwd * radius * 0.75 + right * radius * 0.95
	var notch := pos - fwd * radius * 0.25
	var poly := PackedVector2Array([tip, right_wing, notch, left_wing])
	_atmosphere.draw_colored_polygon(poly, fill)
	var closed := PackedVector2Array([tip, right_wing, notch, left_wing, tip])
	_atmosphere.draw_polyline(closed, outline, maxf(1.2, radius * 0.22), true)


func _draw_atmosphere() -> void:
	if _atmosphere == null:
		return
	var w := _map_width
	var h := _map_height
	var t := _elapsed
	var s := clampf(w / 360.0, 0.78, 1.85)

	# 1. Exact road-hugging dotted trail along the cobblestone path
	var count := _node_centers.size()
	var outline_col := Color(0.18, 0.08, 0.02, 0.78)
	var node_clearance := 21.0 * s
	var dot_spacing := 12.0 * s
	for i in range(count - 1):
		var pts: Array[Vector2] = [_node_centers[i]]
		if _is_curated_map:
			for wp in CURATED.road_subpath(_active_map_id, count, i):
				pts.append(Vector2(wp.x * w, wp.y * h))
		elif SEGMENT_WAYPOINTS.has(i):
			for wp in SEGMENT_WAYPOINTS[i]:
				pts.append(Vector2(wp.x * w, wp.y * h))
		pts.append(_node_centers[i + 1])
		var total_len := _polyline_length(pts)
		if total_len <= node_clearance * 2.0:
			continue
		var is_unlocked := (i + 1) < _unlocked_count
		var is_next := (i == _current_index)
		var usable_len := total_len - node_clearance * 2.0
		var dot_count := maxi(2, int(floor(usable_len / maxf(dot_spacing, 1.0))))
		var phase := fmod(t * 22.0 * s, dot_spacing) if is_next else 0.0
		for d in range(dot_count + 1):
			var dist := node_clearance + float(d) * (usable_len / float(dot_count)) + phase
			if dist < node_clearance or dist > total_len - node_clearance:
				continue
			var sample := _sample_polyline_at(pts, dist)
			var pt: Vector2 = sample.pos
			var dot_r := (4.1 if is_next else (3.5 if is_unlocked else 3.1)) * s
			var map_theme: Dictionary = MAP_NODE_THEMES.get(_active_map_id, MAP_NODE_THEMES["emerald-meadows"])
			var t_col: Color = map_theme["trail"]
			var fill_col: Color
			if is_next:
				var glow := 0.74 + 0.26 * sin(t * 5.0 - dist * 0.04)
				fill_col = Color(t_col.r, t_col.g, t_col.b, glow)
			elif is_unlocked:
				fill_col = Color(t_col.r, t_col.g, t_col.b, 0.95)
			else:
				fill_col = Color(t_col.r, t_col.g, t_col.b, 0.72)
			_atmosphere.draw_circle(pt + Vector2(0.0, 1.4 * s), dot_r + 1.2 * s, outline_col)
			_atmosphere.draw_circle(pt, dot_r, fill_col)

		# Directional arrow chevron along the road showing where to go next
		var arrow_dist := total_len * 0.52
		if is_next:
			arrow_dist = node_clearance + fmod(t * 36.0 * s, usable_len)
		var arrow_sample := _sample_polyline_at(pts, clampf(arrow_dist, node_clearance, total_len - node_clearance))
		if is_next:
			_draw_chevron(arrow_sample.pos, arrow_sample.dir, 7.2 * s, Color(1.0, 0.90, 0.32, 0.98), outline_col)
		elif is_unlocked or (i % 2 == 0):
			_draw_chevron(arrow_sample.pos, arrow_sample.dir, 5.2 * s, Color(1.0, 0.96, 0.80, 0.86), outline_col)

	# 2. Gold (3★), Silver (2★), and Bronze (1★) metallic podium rings under starred levels
	for idx in range(mini(_node_centers.size(), _node_items.size())):
		var item: Dictionary = _node_items[idx]
		var sc := int(item.get("star_count", 0))
		if sc <= 0:
			continue
		var center := _node_centers[idx]
		var rim_col := Color(1.0, 0.84, 0.16, 0.96) if sc >= 3 else (Color(0.82, 0.90, 0.98, 0.94) if sc == 2 else Color(0.86, 0.50, 0.24, 0.94))
		var fill_col := Color(rim_col.r, rim_col.g, rim_col.b, 0.36)
		_atmosphere.draw_circle(center, 29.0 * s, fill_col)
		_atmosphere.draw_arc(center, 27.0 * s, 0.0, TAU, 32, rim_col, 3.4 * s)

	# 2b. Pulsing golden aura ring under the current level
	if _current_ring_pos.x > 0.0:
		var pulse := 0.5 + 0.5 * sin(t * 2.6)
		_atmosphere.draw_circle(_current_ring_pos, (27.0 + pulse * 6.0) * s, Color(1.0, 0.88, 0.36, 0.20 + pulse * 0.16))
		_atmosphere.draw_arc(_current_ring_pos, (24.0 + pulse * 5.0) * s, 0.0, TAU, 32, Color(1.0, 0.94, 0.60, 0.75 - pulse * 0.35), 2.2 * s)

	# 3. Gentle rising chimney smoke puffs from village cottages
	for idx in range(CHIMNEYS.size()):
		var origin := Vector2(CHIMNEYS[idx].x * w, CHIMNEYS[idx].y * h)
		for puff in range(3):
			var p := fmod(t * 0.28 + float(puff) * 0.33 + float(idx) * 0.19, 1.0)
			var drift_x := sin(t * 1.1 + float(puff) * 2.0 + float(idx)) * (6.0 + p * 10.0) * s
			var pos := origin + Vector2(drift_x, -p * 42.0 * s)
			var alpha := smoothstep(0.0, 0.15, p) * (1.0 - smoothstep(0.55, 1.0, p)) * 0.38
			_atmosphere.draw_circle(pos, (4.0 + p * 9.0) * s, Color(0.96, 0.97, 0.98, alpha))

	# 4. Waterfall mist & sparkling spray
	for idx in range(WATERFALLS.size()):
		var wf := Vector2(WATERFALLS[idx].x * w, WATERFALLS[idx].y * h)
		for drop in range(4):
			var p := fmod(t * 0.65 + float(drop) * 0.25 + float(idx) * 0.31, 1.0)
			var ox := (float(drop) - 1.5) * 6.0 * s + sin(t * 2.0 + float(drop)) * 3.0 * s
			var oy := -p * 14.0 * s
			var alpha := smoothstep(0.0, 0.2, p) * (1.0 - smoothstep(0.6, 1.0, p)) * 0.55
			_atmosphere.draw_circle(wf + Vector2(ox, oy), (2.2 + p * 3.5) * s, Color(0.88, 0.98, 1.0, alpha))

	# 5. Warm glowing bridge lantern near the castle cliff
	var lpos := Vector2(LANTERN_POS.x * w, LANTERN_POS.y * h)
	var lpulse := 0.78 + 0.22 * sin(t * 3.1)
	_atmosphere.draw_circle(lpos, 18.0 * s * lpulse, Color(1.0, 0.85, 0.38, 0.20))
	_atmosphere.draw_circle(lpos, 7.0 * s * lpulse, Color(1.0, 0.94, 0.65, 0.45))

	# 6. Drifting clouds around the castle summit
	for ci in range(3):
		var cx := fmod(0.15 + float(ci) * 0.34 + t * (0.008 + float(ci) * 0.002), 1.3) - 0.15
		var cy := (0.025 + float(ci) * 0.022) * h
		var cp := Vector2(cx * w, cy)
		var cc := Color(1.0, 0.99, 0.96, 0.22)
		_atmosphere.draw_circle(cp, 16.0 * s, cc)
		_atmosphere.draw_circle(cp + Vector2(-14.0 * s, 3.0 * s), 11.0 * s, cc)
		_atmosphere.draw_circle(cp + Vector2(14.0 * s, 2.0 * s), 12.0 * s, cc)

	# 7. Fluttering butterflies & sunlit pollen motes along the journey
	for bi in range(6):
		var fbi := float(bi)
		var bt := t * (0.35 + fmod(fbi * 0.07, 0.18)) + fbi * 1.4
		var bx := (0.22 + fmod(fbi * 0.23, 0.56) + sin(bt) * 0.11) * w
		var by := (0.20 + fbi * 0.13 + sin(bt * 2.0) * 0.012) * h
		var spread := 0.30 + 0.70 * absf(sin(t * (9.0 + fbi) + fbi))
		var bs := 4.8 * s
		var bcol := Color(1.0, 0.90, 0.42, 0.86) if (bi % 2 == 0) else Color(0.98, 0.72, 0.86, 0.84)
		var bp := Vector2(bx, by)
		for side in [-1.0, 1.0]:
			var wing := PackedVector2Array([
				bp,
				bp + Vector2(side * bs * 1.2 * spread, -bs * 0.8),
				bp + Vector2(side * bs * 0.9 * spread, bs * 0.6),
			])
			_atmosphere.draw_colored_polygon(wing, bcol)
		_atmosphere.draw_circle(bp, 1.2 * s, Color(0.24, 0.14, 0.06, 0.9))

	# 8. Long-distance travel FX (giant bird shadow pickup for Boy / star teleport for Girl)
	if _travel_mode == "bird":
		_draw_bird_shadow_fx(s)
	elif _travel_mode == "teleport":
		_draw_teleport_fx(s)


func _draw_bird_shadow_fx(s: float) -> void:
	var u := clampf(_travel_t / maxf(_travel_dur, 0.1), 0.0, 1.0)
	var bird_pos: Vector2
	var bird_scale := 1.0
	var bird_alpha := 0.42
	if u < 0.22:
		var au := u / 0.22
		var start_p := _travel_from + Vector2(-_map_width * 0.65, -90.0 * s)
		bird_pos = start_p.lerp(_travel_from, au * au * (3.0 - 2.0 * au))
		bird_scale = lerpf(1.35, 0.95, au)
		bird_alpha = lerpf(0.18, 0.46, au)
	elif u < 0.78:
		var fu := (u - 0.22) / 0.56
		var eased := fu * fu * (3.0 - 2.0 * fu)
		bird_pos = _travel_from.lerp(_travel_to, eased) + Vector2(0.0, 10.0 * s)
		bird_scale = 0.95 + sin(fu * PI) * 0.35
		bird_alpha = 0.44 - sin(fu * PI) * 0.08
	else:
		var lu := (u - 0.78) / 0.22
		var end_p := _travel_to + Vector2(_map_width * 0.70, -110.0 * s)
		bird_pos = _travel_to.lerp(end_p, lu)
		bird_scale = lerpf(0.95, 1.4, lu)
		bird_alpha = lerpf(0.42, 0.0, lu)
		# Landing dust ring at destination
		var dust_r := (12.0 + lu * 24.0) * s
		_atmosphere.draw_arc(_travel_to, dust_r, 0.0, TAU, 24, Color(0.96, 0.92, 0.80, (1.0 - lu) * 0.65), 3.0 * s)

	var flap := sin(_travel_t * 16.0)
	var bs := 44.0 * s * bird_scale
	var shadow_col := Color(0.08, 0.10, 0.14, bird_alpha)
	# Swept bird-of-prey silhouette (body + tail + flapping left/right wings)
	var body := PackedVector2Array([
		bird_pos + Vector2(0.0, -bs * 0.62),
		bird_pos + Vector2(bs * 0.18, -bs * 0.12),
		bird_pos + Vector2(bs * 0.24, bs * 0.52),
		bird_pos + Vector2(0.0, bs * 0.36),
		bird_pos + Vector2(-bs * 0.24, bs * 0.52),
		bird_pos + Vector2(-bs * 0.18, -bs * 0.12),
	])
	_atmosphere.draw_colored_polygon(body, shadow_col)
	var wing_tip_y := -bs * 0.15 + flap * bs * 0.32
	for side in [-1.0, 1.0]:
		var wing := PackedVector2Array([
			bird_pos + Vector2(side * bs * 0.12, -bs * 0.25),
			bird_pos + Vector2(side * bs * 1.18, wing_tip_y),
			bird_pos + Vector2(side * bs * 0.88, wing_tip_y + bs * 0.34),
			bird_pos + Vector2(side * bs * 0.14, bs * 0.14),
		])
		_atmosphere.draw_colored_polygon(wing, shadow_col)


func _draw_star_sparkle(pos: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -rad),
		pos + Vector2(rad * 0.28, -rad * 0.28),
		pos + Vector2(rad, 0.0),
		pos + Vector2(rad * 0.28, rad * 0.28),
		pos + Vector2(0.0, rad),
		pos + Vector2(-rad * 0.28, rad * 0.28),
		pos + Vector2(-rad, 0.0),
		pos + Vector2(-rad * 0.28, -rad * 0.28),
	])
	_atmosphere.draw_colored_polygon(pts, col)


func _draw_teleport_fx(s: float) -> void:
	var u := clampf(_travel_t / maxf(_travel_dur, 0.1), 0.0, 1.0)
	if u < 0.42:
		var vu := u / 0.42
		var ring_r := (16.0 + vu * 34.0) * s
		var a := (1.0 - vu) * 0.90
		_atmosphere.draw_circle(_travel_from, ring_r * 0.72, Color(0.76, 0.52, 1.0, a * 0.38))
		_atmosphere.draw_arc(_travel_from, ring_r, 0.0, TAU, 32, Color(1.0, 0.92, 0.55, a), 3.0 * s)
		for k in range(7):
			var ang := float(k) * (TAU / 7.0) + vu * 4.5
			var sp_pos := _travel_from + Vector2(cos(ang) * ring_r * 0.9, sin(ang) * ring_r * 0.6 - vu * 28.0 * s)
			_draw_star_sparkle(sp_pos, (6.0 + (1.0 - vu) * 4.0) * s, Color(1.0, 0.96, 0.68, a))
	if u >= 0.28 and u <= 0.74:
		var su := (u - 0.28) / 0.46
		var eased := su * su * (3.0 - 2.0 * su)
		var head_p := _travel_from.lerp(_travel_to, eased)
		for trail in range(6):
			var tu := clampf(eased - float(trail) * 0.055, 0.0, 1.0)
			var tp := _travel_from.lerp(_travel_to, tu) + Vector2(sin(tu * 14.0 + float(trail)) * 8.0 * s, 0.0)
			var ta := (1.0 - float(trail) / 6.0) * 0.85
			_draw_star_sparkle(tp, (9.0 - float(trail) * 1.1) * s, Color(0.85, 0.68, 1.0, ta))
		_draw_star_sparkle(head_p, 12.0 * s, Color(1.0, 0.96, 0.70, 0.95))
	if u > 0.60:
		var ru := (u - 0.60) / 0.40
		var ring_r := (42.0 - ru * 18.0) * s
		var a := (1.0 - ru) * 0.92
		_atmosphere.draw_circle(_travel_to, ring_r * 0.78, Color(0.76, 0.52, 1.0, a * 0.40))
		_atmosphere.draw_arc(_travel_to, ring_r, 0.0, TAU, 32, Color(1.0, 0.92, 0.55, a), 3.2 * s)
		for k in range(8):
			var ang := float(k) * (TAU / 8.0) - ru * 4.0
			var sp_pos := _travel_to + Vector2(cos(ang) * (14.0 + ru * 28.0) * s, sin(ang) * (10.0 + ru * 20.0) * s - ru * 18.0 * s)
			_draw_star_sparkle(sp_pos, (7.5 * (1.0 - ru * 0.5)) * s, Color(1.0, 0.95, 0.65, a))


func _on_map_gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_scroll):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_last_y = event.global_position.y
	elif event is InputEventMouseMotion and _dragging:
		var dy: float = event.global_position.y - _drag_last_y
		_drag_last_y = event.global_position.y
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - int(round(dy)))


func _focus_current() -> void:
	if is_instance_valid(_scroll):
		var target := maxi(0, int(_focus_y - _scroll.size.y * 0.55))
		_scroll.scroll_vertical = target
		if is_inside_tree():
			await get_tree().process_frame
			if is_instance_valid(_scroll):
				_scroll.scroll_vertical = maxi(0, int(_focus_y - _scroll.size.y * 0.55))
