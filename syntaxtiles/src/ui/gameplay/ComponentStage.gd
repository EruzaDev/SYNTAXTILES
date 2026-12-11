extends VBoxContainer

signal submit_requested(assignments: Array)

const WORKSPACE = preload("res://src/application/ComponentWorkspace.gd")
const TILE = preload("res://src/ui/components/PhysicalTile.tscn")
const BOARD = preload("res://src/ui/components/SentenceBoard.tscn")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const TARGET = preload("res://src/ui/gameplay/TokenTarget.gd")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
const ART := {"S": "res://assets/components/glossy_blue_subject_tile.png", "V": "res://assets/components/glossy_golden_verb_tile.png", "O": "res://assets/components/glossy_purple_object_tile.png", "C": "res://assets/components/glossy_pink_complement_tile.png", "A": "res://assets/components/glossy_teal_adverbial_grammar_tile.png"}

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
	var result: Dictionary = workspace.place(tile.tile_id, target.token_id, str(tile.get_meta("placement_id", "")))
	if is_instance_valid(tile): tile.set_visual_state("resting")
	if result.ok:
		_selected_id = result.id
		_display_assignments = workspace.assignments.duplicate(true)
		_render()
	return result.ok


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
	if workspace.select_token(id): _render()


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
	_scope_picker = OptionButton.new()
	_scope_picker.custom_minimum_size.y = 48
	_scope_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "focus", "disabled"]: _scope_picker.add_theme_stylebox_override(state, STYLE.wood_pill())
	for i in range(_exercise.scopes.size()):
		var scope: Dictionary = _exercise.scopes[i]
		_scope_ids.append(scope.id)
		_scope_picker.add_item("Scope %d: %s" % [i + 1, str(scope.kind).capitalize()])
	_scope_picker.item_selected.connect(_scope_changed)
	scope_row.add_child(_scope_picker)
	_add_segment_button = BUTTON.instantiate()
	_add_segment_button.label = "Add part"
	_add_segment_button.custom_minimum_size = Vector2(88, 48)
	_add_segment_button.get_node("Label").add_theme_font_size_override("font_size", 12)
	_add_segment_button.pressed.connect(_add_segment)
	scope_row.add_child(_add_segment_button)
	var board := PanelContainer.new()
	var viewport_height := get_viewport_rect().size.y
	board.custom_minimum_size.y = 135 if viewport_height < 700 else (200 if viewport_height < 820 else 225)
	board.add_theme_stylebox_override("panel", STYLE.wood(5))
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", STYLE.parchment(10))
	board.add_child(inner)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)
	_scroll = scroll
	_flow = HFlowContainer.new()
	_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow.add_theme_constant_override("h_separation", 2)
	_flow.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_flow)
	add_child(board)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(space)
	var compact := get_viewport_rect().size.y < 700
	_bank = HBoxContainer.new() if compact else HFlowContainer.new()
	_bank.set("alignment", 1)
	_bank.add_theme_constant_override("separation", 3)
	_bank.add_theme_constant_override("h_separation", 6)
	_bank.add_theme_constant_override("v_separation", 4)
	_bank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_bank)
	for role in ART:
		var tile = TILE.instantiate()
		tile.tile_id = role
		tile.artwork = ART[role]
		var tile_size := clampf((get_viewport_rect().size.x - 52.0) / 5.0, 48.0, 58.0) if compact else clampf((get_viewport_rect().size.x - 64.0) / 3.0, 80.0, 100.0)
		tile.custom_minimum_size = Vector2(tile_size, tile_size)
		_bank.add_child(tile)
	_controls = HBoxContainer.new()
	_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	_controls.add_theme_constant_override("separation", 2)
	add_child(_controls)
	for data in [["Undo", _undo], ["Reset", _reset], ["Remove", _remove], ["Submit", _submit]]:
		var button = BUTTON.instantiate()
		button.label = data[0]
		button.custom_minimum_size = Vector2(0, 48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.get_node("Label").add_theme_font_size_override("font_size", 13)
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
	for index in range(_exercise.tokens.size()):
		var token: Dictionary = _exercise.tokens[index]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		_flow.add_child(cell)
		var target = TARGET.new()
		target.token_id = token.id
		target.accepts_tiles = not _locked and workspace.token_in_scope(index)
		target.custom_minimum_size = Vector2(44, 36)
		cell.add_child(target)
		_targets.append(target)
		var word := Button.new()
		word.text = token.text
		word.flat = false
		word.custom_minimum_size = Vector2(44, 32)
		word.add_theme_font_size_override("font_size", 18 if Engine.get_meta("syntaxtiles_large_text", false) else 16)
		word.add_theme_color_override("font_color", Color("231910"))
		word.add_theme_color_override("font_disabled_color", Color("6d5b4b"))
		var word_style := StyleBoxFlat.new()
		word_style.bg_color = Color("fffbf0")
		word_style.border_color = Color("d6ccb4")
		word_style.set_border_width_all(1)
		word_style.set_corner_radius_all(5)
		if _is_covered(index):
			word_style.border_color = Color("d49b2e")
			word_style.border_width_bottom = 2
		for style_name in ["normal", "hover", "pressed", "disabled"]:
			word.add_theme_stylebox_override(style_name, word_style)
		word.disabled = _locked or not workspace.token_in_scope(index)
		for selected in workspace.selected_ranges():
			if index >= selected[0] and index < selected[1]:
				word.add_theme_color_override("font_color", Color("b45309"))
				word.add_theme_color_override("font_hover_color", Color("b45309"))
		word.pressed.connect(_select_token.bind(token.id))
		cell.add_child(word)
		_word_buttons.append(word)
	for index in range(_display_assignments.size()):
		var item: Dictionary = _display_assignments[index]
		if item.get("scope_id") != workspace.scope_id or not ART.has(item.get("role")): continue
		if not item.get("ranges") is Array or item.ranges.is_empty(): continue
		for segment in item.ranges:
			var first := int(segment[0])
			if first < 0 or first >= _targets.size(): continue
			var tile = TILE.instantiate()
			tile.tile_id = item.role
			tile.artwork = ART[item.role]
			tile.interaction_enabled = not _locked
			tile.set_meta("placement_id", item.get("id", ""))
			tile.tooltip_text = "Linked segments" if item.ranges.size() > 1 else ""
			tile.custom_minimum_size = Vector2(34, 32)
			_targets[first].add_child(tile)
			tile.size = Vector2(34, 32)
			if index < _feedback.size(): tile.set_visual_state("correct" if _feedback[index] else "incorrect")
	_restore_scroll.call_deferred(previous_scroll)


func _restore_scroll(value: int) -> void:
	if is_instance_valid(_scroll): _scroll.scroll_vertical = value


func _is_covered(index: int) -> bool:
	for item in _display_assignments:
		if item.get("scope_id") != workspace.scope_id: continue
		for segment in item.get("ranges", []):
			if index >= int(segment[0]) and index < int(segment[1]): return true
	return false
