extends TextureButton

const NEUTRAL = preload("res://assets/justification/reason_neutral.png")
const SELECTED = preload("res://assets/justification/reason_selected.png")
@export_multiline var choice_text := "Reasoning choice":
	set(value):
		choice_text = value
		if is_inside_tree(): $Label.text = value


func _ready() -> void:
	toggle_mode = true
	$Label.text = choice_text
	toggled.connect(_on_toggled)
	_on_toggled(button_pressed)


func _on_toggled(selected: bool) -> void:
	texture_normal = SELECTED if selected else NEUTRAL
