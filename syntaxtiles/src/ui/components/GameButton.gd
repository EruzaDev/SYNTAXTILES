extends TextureButton

const SFX = preload("res://src/ui/components/SfxPlayer.gd")

@export var label := "Continue":
	set(value):
		label = value
		if is_inside_tree(): $Label.text = value


func _ready() -> void:
	$Label.text = label
	pivot_offset = size / 2.0
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	button_down.connect(func() -> void:
		scale = Vector2(0.97, 0.97)
		SFX.play(self, "click", 0.06))
	button_up.connect(func() -> void: scale = Vector2.ONE)
