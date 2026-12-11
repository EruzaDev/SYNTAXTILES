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
	shade.color = Color(0, 0, 0, 0.72)
	shade.theme = STYLE.app_theme()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", -14)
	center.add_child(wrap)
	var head_center := CenterContainer.new()
	head_center.z_index = 2
	wrap.add_child(head_center)
	var head_sign := PanelContainer.new()
	head_sign.add_theme_stylebox_override("panel", STYLE.svg_plaque_header(24, 8))
	head_center.add_child(head_sign)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("fff6dc"))
	heading.add_theme_color_override("font_outline_color", Color("1f0b03"))
	heading.add_theme_constant_override("outline_size", 4)
	heading.add_theme_font_size_override("font_size", 16)
	head_sign.add_child(heading)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", STYLE.svg_plaque(28, 22))
	panel.custom_minimum_size = Vector2(300, 260)
	wrap.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var body := Label.new()
	body.text = message
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_override("font", STYLE.body_font())
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_constant_override("line_spacing", 4)
	body.add_theme_color_override("font_color", Color("261005"))
	box.add_child(body)
	for i in range(actions.size()):
		var action = actions[i]
		var button = BUTTON.instantiate()
		button.label = action[0]
		button.custom_minimum_size = Vector2(0, 48)
		var variant := "emerald" if i == 0 else ("gold" if i == 1 else "wood")
		STYLE.style_texture_button(button, variant)
		button.get_node("Label").add_theme_font_size_override("font_size", 15)
		button.pressed.connect(func() -> void: action_selected.emit(action[1]))
		box.add_child(button)


func dismiss() -> void:
	visible = false
	kind = ""
