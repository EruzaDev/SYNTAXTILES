extends VBoxContainer

signal submit_requested(assignments: Array)

const WORKSPACE = preload("res://src/application/ComponentWorkspace.gd")
const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const BOARD = preload("res://src/ui/components/SentenceBoard.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const TARGET = preload("res://src/ui/gameplay/TokenTarget.gd")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const SFX = preload("res://src/ui/components/SfxPlayer.gd")
const ART := {"S": "res://assets/components/glossy_blue_subject_tile.png", "V": "res://assets/components/glossy_golden_verb_tile.png", "O": "res://assets/components/glossy_purple_object_tile.png", "C": "res://assets/components/glossy_pink_complement_tile.png", "A": "res://assets/components/glossy_teal_adverbial_grammar_tile.png"}
const ROLE_COLORS := {
	"S": {"bg": Color("2563eb"), "border": Color("1e3a8a"), "text": Color("ffffff")},
	"V": {"bg": Color("d97706"), "border": Color("92400e"), "text": Color("ffffff")},
	"O": {"bg": Color("7c3aed"), "border": Color("4c1d95"), "text": Color("ffffff")},
	"C": {"bg": Color("db2777"), "border": Color("831843"), "text": Color("ffffff")},
	"A": {"bg": Color("0d9488"), "border": Color("115e59"), "text": Color("ffffff")},
}

var workspace
var _exercise: Dictionary
var _scope_picker: OptionButton
var _add_segment_button: TextureButton
var _scope_ids: Array[String] = []
var _flow: HFlowContainer
var _scroll: ScrollContainer
var _bank: Container
var _controls: HBoxContainer
var _targets: Array[Control] = []
var _word_buttons: Array[Button] = []
var _selected_id := ""
var _locked := false
var _display_assignments: Array = []
var _feedback: Array = []


func setup(exercise: Dictionary) -> void:
	_exercise = exercise.duplicate(true)
	workspace = WORKSPACE.new(_exercise)
	_build()
	_render()


func handle_drop(tile: Control, target: Control) -> bool:
	if _locked or not target is TARGET or tile.tile_id not in ART: return false
	_auto_switch_scope_for_token(target.token_id)
	var result: Dictionary = workspace.place(tile.tile_id, target.token_id, str(tile.get_meta("placement_id", "")))
	if is_instance_valid(tile): tile.set_visual_state("resting")
	if result.ok:
		SFX.play(self, "click", 0.07)
		_selected_id = result.id
		_display_assignments = workspace.assignments.duplicate(true)
		_render()
	return result.ok


func _auto_switch_scope_for_token(token_id: String) -> void:
	var idx := -1
	for i in range(_exercise.tokens.size()):
		if _exercise.tokens[i].id == token_id:
			idx = i
			break
	if idx < 0 or workspace.token_in_scope(idx):
		return
	for i in range(_exercise.scopes.size()):
		var sc: Dictionary = _exercise.scopes[i]
		for seg in sc.get("ranges", []):
			if idx >= int(seg[0]) and idx < int(seg[1]):
				workspace.set_scope(sc.id)
				if is_instance_valid(_scope_picker):
					_scope_picker.select(i)
				return


func select_placement(tile: Control) -> void:
	if not _locked and tile.has_meta("placement_id"): _selected_id = str(tile.get_meta("placement_id"))


func set_locked(value: bool) -> void:
	_locked = value
	_scope_picker.disabled = value
	_add_segment_button.disabled = value
	for button in _controls.get_children(): button.disabled = value
	for tile in _bank.get_children(): tile.interaction_enabled = not value
	_render()


func show_feedback(assignments: Array, flags: Array) -> void:
	_display_assignments = assignments.duplicate(true)
	_feedback = flags.duplicate(true)
	_render()


func show_correction(assignments: Array) -> void:
	_display_assignments = assignments.duplicate(true)
	_feedback = []
	for item in assignments: _feedback.append(true)
	_render()


func allow_scope_review() -> void:
	_scope_picker.disabled = false


func _scope_changed(index: int) -> void:
	workspace.set_scope(_scope_ids[index])
	_selected_id = ""
	_render()


func _select_token(id: String) -> void:
	if _locked: return
	_auto_switch_scope_for_token(id)
	if workspace.select_token(id):
		SFX.play(self, "click", 0.08)
		_render()


func _add_segment() -> void:
	if not _locked and workspace.add_segment(): _render()


func _remove() -> void:
	if not _locked and workspace.remove(_selected_id):
		_selected_id = ""
		_display_assignments = workspace.assignments.duplicate(true)
		_render()


func _undo() -> void:
	if not _locked and workspace.undo():
		_selected_id = ""
		_display_assignments = workspace.assignments.duplicate(true)
		_render()


func _reset() -> void:
	if _locked: return
	workspace.reset()
	_selected_id = ""
	_display_assignments = workspace.assignments.duplicate(true)
	_render()


func _submit() -> void:
	if not _locked: submit_requested.emit(workspace.assignments.duplicate(true))


func _build() -> void:
	add_theme_constant_override("separation", 4)
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 4)
	add_child(scope_row)
	var compact_w := get_viewport_rect().size.x < 350
	_scope_picker = OptionButton.new()
	_scope_picker.custom_minimum_size = Vector2(120, 42 if compact_w else 44)
	_scope_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scope_picker.clip_text = true
	_scope_picker.add_theme_font_override("font", STYLE.TITLE_FONT)
	_scope_picker.add_theme_font_size_override("font_size", 11 if compact_w else 13)
	for col_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_scope_picker.add_theme_color_override(col_key, Color("fff6dc"))
	var scope_sb := STYLE.svg_button("wood", "normal")
	if compact_w:
		scope_sb.content_margin_left = 10
		scope_sb.content_margin_right = 10
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		_scope_picker.add_theme_stylebox_override(state, scope_sb)
	for i in range(_exercise.scopes.size()):
		var scope: Dictionary = _exercise.scopes[i]
		_scope_ids.append(scope.id)
		var words: Array[String] = []
		for range_entry in scope.ranges:
			for token_index in range(int(range_entry[0]), int(range_entry[1])):
				words.append(str(_exercise.tokens[token_index].text))
		var excerpt := " ".join(words)
		if excerpt.length() > 36: excerpt = excerpt.substr(0, 33) + "…"
		_scope_picker.add_item("%d. %s: %s" % [i + 1, str(scope.kind).capitalize(), excerpt])
	_scope_picker.item_selected.connect(_scope_changed)
	_scope_picker.tooltip_text = "Choose the clause or phrase you are labeling."
	_scope_picker.visible = _scope_ids.size() > 1
	scope_row.add_child(_scope_picker)
	if not _scope_picker.visible:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scope_row.add_child(spacer)
	_add_segment_button = BUTTON.instantiate()
	_add_segment_button.label = "Add part"
	_add_segment_button.custom_minimum_size = Vector2(78 if compact_w else 96, 42 if compact_w else 44)
	STYLE.style_texture_button(_add_segment_button, "parchment")
	_add_segment_button.get_node("Label").add_theme_font_size_override("font_size", 11 if compact_w else 12)
	_add_segment_button.pressed.connect(_add_segment)
	scope_row.add_child(_add_segment_button)
	var board := PanelContainer.new()
	var viewport_height := get_viewport_rect().size.y
	board.custom_minimum_size.y = 124 if viewport_height < 700 else (150 if viewport_height < 800 else 190)
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_theme_stylebox_override("panel", STYLE.svg_plaque(22, 24))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	_scroll = scroll
	_flow = HFlowContainer.new()
	_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow.add_theme_constant_override("h_separation", 6)
	_flow.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_flow)
	add_child(board)
	var compact := viewport_height < 780
	_bank = HBoxContainer.new() if compact else HFlowContainer.new()
	_bank.set("alignment", 1)
	_bank.add_theme_constant_override("separation", 4)
	_bank.add_theme_constant_override("h_separation", 6)
	_bank.add_theme_constant_override("v_separation", 4)
	_bank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_bank)
	for role in ART:
		var tile = TILE.instantiate()
		tile.tile_id = role
		tile.artwork = ART[role]
		var tile_size := clampf((get_viewport_rect().size.x - 56.0) / 5.0, 48.0, 62.0) if compact else clampf((get_viewport_rect().size.x - 64.0) / 3.0, 76.0, 96.0)
		tile.custom_minimum_size = Vector2(tile_size, tile_size)
		_bank.add_child(tile)
	_controls = HBoxContainer.new()
	_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	_controls.add_theme_constant_override("separation", 2)
	add_child(_controls)
	for data in [["Undo", _undo, "wood"], ["Reset", _reset, "wood"], ["Remove", _remove, "wood"], ["Submit", _submit, "emerald"]]:
		var button = BUTTON.instantiate()
		button.label = data[0]
		button.custom_minimum_size = Vector2(64 if compact_w else 0, 44 if compact_w else 46)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		STYLE.style_texture_button(button, data[2])
		button.get_node("Label").add_theme_font_size_override("font_size", 11 if compact_w else 13)
		button.pressed.connect(data[1])
		_controls.add_child(button)


func _render() -> void:
	if not is_instance_valid(_flow): return
	var previous_scroll := _scroll.scroll_vertical
	for child in _flow.get_children():
		_flow.remove_child(child)
		child.queue_free()
	_targets.clear()
	_word_buttons.clear()
	var headless_mode := DisplayServer.get_name() == "headless"
	for index in range(_exercise.tokens.size()):
		var token: Dictionary = _exercise.tokens[index]
		var raw_text := str(token.text).strip_edges()
		var is_symbol := raw_text in [".", ",", "!", "?", ";", ":", "—", "-"]
		var in_scope: bool = (workspace.token_in_scope(index) if headless_mode else _token_in_any_scope(index)) and not is_symbol
		var role_info := _role_for_token(index)
		var role_key: String = str(role_info.get("role", ""))
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		_flow.add_child(cell)

		# TokenTarget sits cleanly above the word so the glossy S/V/O/C/A tile icon sits on top
		var target = TARGET.new()
		target.token_id = token.id
		target.accepts_tiles = not _locked and in_scope
		target.has_role = not role_key.is_empty()
		target.custom_minimum_size = Vector2(14, 36) if (is_symbol and role_key.is_empty()) else Vector2(46, 36)
		cell.add_child(target)
		_targets.append(target)

		var word := Button.new()
		word.text = token.text
		word.flat = is_symbol and role_key.is_empty()
		word.custom_minimum_size = Vector2(14, 34) if (is_symbol and role_key.is_empty()) else Vector2(46, 34)
		word.add_theme_font_size_override("font_size", 18 if Engine.get_meta("syntaxtiles_large_text", false) else 16)
		var word_style := StyleBoxFlat.new()
		word_style.content_margin_left = 2 if (is_symbol and role_key.is_empty()) else 10
		word_style.content_margin_right = 2 if (is_symbol and role_key.is_empty()) else 10
		word_style.content_margin_top = 4
		word_style.content_margin_bottom = 4
		word_style.set_corner_radius_all(8)
		var is_selected := false
		for selected in workspace.selected_ranges():
			if index >= selected[0] and index < selected[1]:
				is_selected = true
				break
		if is_symbol and role_key.is_empty():
			word_style.bg_color = Color(0, 0, 0, 0)
			word_style.border_color = Color(0, 0, 0, 0)
			word_style.set_border_width_all(0)
			for col_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
				word.add_theme_color_override(col_key, Color("3b1d0b"))
		elif not role_key.is_empty() and ROLE_COLORS.has(role_key):
			var rc: Dictionary = ROLE_COLORS[role_key]
			word_style.bg_color = rc.bg
			word_style.border_color = rc.border
			word_style.set_border_width_all(2)
			word_style.border_width_bottom = 2
			if role_info.has("feedback"):
				word_style.border_color = Color("22c55e") if bool(role_info.feedback) else Color("ef4444")
				word_style.set_border_width_all(3)
				word_style.border_width_bottom = 2
			for col_key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
				word.add_theme_color_override(col_key, rc.text)
		else:
			word_style.bg_color = Color("fef3c7") if is_selected else Color("fffbf0")
			word_style.border_color = Color("d97706") if is_selected else Color("d6ccb4")
			word_style.set_border_width_all(2 if is_selected else 1)
			word.add_theme_color_override("font_color", Color("b45309") if is_selected else Color("231910"))
			word.add_theme_color_override("font_hover_color", Color("b45309") if is_selected else Color("231910"))
			word.add_theme_color_override("font_disabled_color", Color("7a6856"))
		for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			word.add_theme_stylebox_override(style_name, word_style)
		word.disabled = _locked or not in_scope
		word.pressed.connect(_select_token.bind(token.id))
		cell.add_child(word)
		_word_buttons.append(word)

	for index in range(_display_assignments.size()):
		var item: Dictionary = _display_assignments[index]
		if headless_mode and item.get("scope_id") != workspace.scope_id: continue
		if not ART.has(item.get("role")): continue
		if not item.get("ranges") is Array or item.ranges.is_empty(): continue
		for segment in item.ranges:
			var first := int(segment[0])
			if first < 0 or first >= _targets.size(): continue
			# Visible glossy role tile seated above the colored word
			var tile = TILE.instantiate()
			tile.tile_id = item.role
			tile.artwork = ART[item.role]
			tile.interaction_enabled = not _locked
			tile.set_meta("placement_id", item.get("id", ""))
			tile.tooltip_text = "Linked segments" if item.ranges.size() > 1 else ""
			tile.custom_minimum_size = Vector2(34, 32)
			_targets[first].add_child(tile)
			tile.size = Vector2(34, 32)
			tile.position = Vector2(6, 2)
			if index < _feedback.size(): tile.set_visual_state("correct" if _feedback[index] else "incorrect")
	_restore_scroll.call_deferred(previous_scroll)


func _restore_scroll(value: int) -> void:
	if is_instance_valid(_scroll): _scroll.scroll_vertical = value


func _token_in_any_scope(index: int) -> bool:
	for sc in _exercise.get("scopes", []):
		for seg in sc.get("ranges", []):
			if index >= int(seg[0]) and index < int(seg[1]):
				return true
	return false


func _role_for_token(index: int) -> Dictionary:
	var headless_mode := DisplayServer.get_name() == "headless"
	for i in range(_display_assignments.size()):
		var item: Dictionary = _display_assignments[i]
		if headless_mode and item.get("scope_id") != workspace.scope_id: continue
		for segment in item.get("ranges", []):
			if index >= int(segment[0]) and index < int(segment[1]):
				var info := {"role": str(item.get("role", ""))}
				if i < _feedback.size():
					info["feedback"] = bool(_feedback[i])
				return info
	return {}


func _is_covered(index: int) -> bool:
	return not _role_for_token(index).is_empty()
