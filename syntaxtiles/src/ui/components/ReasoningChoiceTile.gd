extends TextureButton

const STYLE = preload("res://src/ui/components/GameStyle.gd")

@export_multiline var choice_text := "Reasoning choice":
	set(value):
		choice_text = value
		if is_inside_tree(): $Label.text = value

@export var choice_letter := "A":
	set(value):
		choice_letter = value
		if is_instance_valid(_badge_label):
			_badge_label.text = value

var _badge: PanelContainer
var _badge_label: Label


func _ready() -> void:
	toggle_mode = true
	$Label.text = choice_text
	_build_letter_badge()
	toggled.connect(_on_toggled)
	_on_toggled(button_pressed)


func _build_letter_badge() -> void:
	if is_instance_valid(_badge):
		return
	_badge = PanelContainer.new()
	_badge.name = "LetterBadge"
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.anchor_left = 0.0
	_badge.anchor_right = 0.0
	_badge.anchor_top = 0.5
	_badge.anchor_bottom = 0.5
	_badge.offset_left = 10.0
	_badge.offset_right = 44.0
	_badge.offset_top = -19.0
	_badge.offset_bottom = 15.0
	add_child(_badge)

	_badge_label = Label.new()
	_badge_label.text = choice_letter
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_label.add_theme_font_override("font", STYLE.TITLE_FONT)
	_badge_label.add_theme_font_size_override("font_size", 16)
	_badge.add_child(_badge_label)


func _on_toggled(selected: bool) -> void:
	$Frame.add_theme_stylebox_override("panel", STYLE.reasoning(selected))
	if is_instance_valid(_badge):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f59e0b") if selected else Color("6e4423")
		sb.border_color = Color("b45309") if selected else Color("4a2b13")
		sb.set_border_width_all(1)
		sb.border_width_bottom = 3
		sb.set_corner_radius_all(17)
		_badge.add_theme_stylebox_override("panel", sb)
		_badge_label.add_theme_color_override("font_color", Color("231910") if selected else Color("fff6dc"))
