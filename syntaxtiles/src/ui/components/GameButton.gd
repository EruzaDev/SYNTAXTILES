extends TextureButton

const SFX = preload("res://src/ui/components/SfxPlayer.gd")

@export var label := "Continue":
	set(value):
		label = value
		if is_inside_tree(): $Label.text = value

var _bounce_tween: Tween


func _ready() -> void:
	$Label.text = label
	pivot_offset = size / 2.0
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	button_down.connect(_on_down)
	button_up.connect(_on_up)


func _on_down() -> void:
	SFX.play(self, "click", 0.06)
	if Engine.get_meta("syntaxtiles_reduced_motion", false):
		scale = Vector2(0.96, 0.96)
		return
	if _bounce_tween:
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(self, "scale", Vector2(0.93, 0.93), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_up() -> void:
	if Engine.get_meta("syntaxtiles_reduced_motion", false):
		scale = Vector2.ONE
		return
	if _bounce_tween:
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(self, "scale", Vector2(1.045, 1.045), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
