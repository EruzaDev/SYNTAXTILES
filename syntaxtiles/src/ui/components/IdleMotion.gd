class_name IdleMotion
extends Node

const LOGO_SHADER := preload("res://src/ui/components/logo_idle.gdshader")

@export var bob_amplitude: float = 0.0
@export var scale_amplitude: float = 0.01
@export var tilt_radians: float = 0.0
@export var speed: float = 1.4
@export var phase_offset: float = 0.0
@export var animate_position: bool = false
@export var use_logo_shader: bool = false

var _target: Control
var _shader_mat: ShaderMaterial
var _base_pos: Vector2 = Vector2.ZERO
var _captured_base: bool = false
var _elapsed: float = 0.0


static func attach(
	target: Control,
	bob: float = 0.0,
	pulse: float = 0.012,
	tilt: float = 0.0,
	rate: float = 1.4,
	phase: float = 0.0,
	move_pos: bool = false
) -> Node:
	var motion := new()
	motion.name = "IdleMotion"
	motion.bob_amplitude = bob
	motion.scale_amplitude = pulse
	motion.tilt_radians = tilt
	motion.speed = rate
	motion.phase_offset = phase
	motion.animate_position = move_pos
	target.add_child(motion)
	return motion


static func attach_logo(target: Control) -> Node:
	var motion := new()
	motion.name = "IdleMotion"
	motion.bob_amplitude = 0.0
	motion.scale_amplitude = 0.0
	motion.tilt_radians = 0.0
	motion.speed = 1.35
	motion.animate_position = false
	motion.use_logo_shader = true
	target.add_child(motion)
	return motion


func _ready() -> void:
	_target = get_parent() as Control
	if _target == null:
		set_process(false)
		return
	if use_logo_shader:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = LOGO_SHADER
		_target.material = _shader_mat
	_target.resized.connect(_sync_pivot)
	_sync_pivot()


func _sync_pivot() -> void:
	if is_instance_valid(_target):
		_target.pivot_offset = _target.size * 0.5


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_sync_pivot()
	if not _captured_base and _target.size.x > 0.0:
		_base_pos = _target.position
		_captured_base = true

	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("motion_scale", 0.0 if reduced else 1.0)

	if reduced:
		_target.scale = Vector2.ONE
		_target.rotation = 0.0
		if animate_position and _captured_base:
			_target.position = _base_pos
		return

	_elapsed += delta
	if _elapsed > 6283.185:
		_elapsed = fmod(_elapsed, 6283.185)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("time_sec", _elapsed)

	var t := _elapsed * speed + phase_offset
	var s := 1.0 + sin(t) * scale_amplitude
	_target.scale = Vector2(s, s)
	_target.rotation = sin(t * 0.72 + 0.6) * tilt_radians
	if animate_position and _captured_base and bob_amplitude > 0.0:
		_target.position = _base_pos + Vector2(0.0, sin(t) * bob_amplitude)
