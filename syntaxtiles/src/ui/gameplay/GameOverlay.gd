extends CanvasLayer

signal action_selected(action: String)
const PANEL = preload("res://assets/boards/board.png")
const BUTTON = preload("res://src/ui/components/GameButton.tscn")
const STYLE = preload("res://src/ui/components/GameStyle.gd")
var kind := ""

func present(type: String, title: String, message: String, actions: Array) -> void:
	kind = type
	layer = 120
	visible = true
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.wood(5))
	panel.custom_minimum_size = Vector2(300, 320)
	center.add_child(panel)
	var margin := PanelContainer.new()
	margin.add_theme_stylebox_override("panel", STYLE.parchment(18))
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("006030"))
	heading.add_theme_font_size_override("font_size", 20)
	box.add_child(heading)
	var body := Label.new()
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("font_color", Color("231910"))
	box.add_child(body)
	for action in actions:
		var button = BUTTON.instantiate()
		button.label = action[0]
		button.custom_minimum_size = Vector2(0, 48)
		button.get_node("Label").add_theme_font_size_override("font_size", 15)
		button.pressed.connect(func() -> void: action_selected.emit(action[1]))
		box.add_child(button)


func dismiss() -> void:
	visible = false
	kind = ""
