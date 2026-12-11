extends Control

signal activated(tile: Control)

@export_file("*.png") var artwork: String = "":
	set(value):
		artwork = value
		if is_inside_tree(): _refresh_texture()
@export var tile_id := "tile"
@export var interaction_enabled := true

@onready var texture: TextureRect = $Texture
var visual_state := "resting"
var _motion: Tween


func _ready() -> void:
	add_to_group("physical_tiles")
	_refresh_texture()


func _refresh_texture() -> void:
	if not artwork.is_empty(): texture.texture = load(artwork)


func set_visual_state(state: String) -> void:
	if state not in ["resting", "pressed", "lifted", "dragging", "hovering", "snapped", "correct", "incorrect", "disabled", "locked"]:
		return
	visual_state = state
	queue_redraw()
	if not is_inside_tree(): return
	if _motion: _motion.kill()
	var tint := Color.WHITE
	var target := Vector2.ONE
	match state:
		"pressed": target = Vector2(0.97, 0.97)
		"lifted", "dragging", "hovering": target = Vector2(1.08, 1.08)
		"correct": tint = Color(0.65, 1.0, 0.70)
		"incorrect": tint = Color(1.0, 0.55, 0.55)
		"disabled", "locked": tint = Color(0.55, 0.55, 0.55)
	pivot_offset = size / 2.0
	if Engine.get_meta("syntaxtiles_reduced_motion", false):
		scale = target
		modulate = tint
		texture.position.x = 0
		return
	_motion = create_tween().set_parallel(true)
	_motion.tween_property(self, "scale", target, 0.12)
	_motion.tween_property(self, "modulate", tint, 0.12)
	if state == "snapped":
		_motion.chain().tween_property(self, "scale", Vector2(1.04, 1.04), 0.06)
		_motion.chain().tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if state == "incorrect":
		_motion.chain().tween_property(texture, "position:x", 6.0, 0.05)
		_motion.chain().tween_property(texture, "position:x", -6.0, 0.05)
		_motion.chain().tween_property(texture, "position:x", 0.0, 0.05)


func _draw() -> void:
	if visual_state not in ["correct", "incorrect"]: return
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(0.1, 0.8, 0.2, 0.2) if visual_state == "correct" else Color(0.9, 0.1, 0.1, 0.2)
	glow.shadow_color = Color(0.2, 1.0, 0.3, 0.8) if visual_state == "correct" else Color(1.0, 0.15, 0.15, 0.8)
	glow.shadow_size = 12
	glow.set_corner_radius_all(20)
	draw_style_box(glow, Rect2(Vector2(4, 4), size - Vector2(8, 8)))
