class_name SfxPlayer
extends RefCounted

const STREAMS := {
	"click": preload("res://assets/audio/sfx/click.wav"),
	"walk_step": preload("res://assets/audio/sfx/walk_step.wav"),
	"fly_swoosh": preload("res://assets/audio/sfx/fly_swoosh.wav"),
	"teleport": preload("res://assets/audio/sfx/teleport.wav"),
	"correct": preload("res://assets/audio/sfx/correct.wav"),
	"wrong": preload("res://assets/audio/sfx/wrong.wav"),
	"cloud_whoosh": preload("res://assets/audio/sfx/cloud_whoosh.wav"),
	"game_loss": preload("res://assets/audio/sfx/game-loss_retry.mp3"),
	"game_finish": preload("res://assets/audio/sfx/game_finish.mp3"),
}

const DEFAULT_VOLUMES := {
	"click": -6.0,
	"walk_step": -10.0,
	"fly_swoosh": -4.0,
	"teleport": -4.0,
	"correct": -3.0,
	"wrong": -4.0,
	"cloud_whoosh": -6.0,
	"game_loss": -4.0,
	"game_finish": -4.0,
}


static func play(host: Node, sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not bool(Engine.get_meta("syntaxtiles_sfx_enabled", true)):
		return
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	if not STREAMS.has(sfx_name):
		return
	var root := host.get_tree().root
	if not is_instance_valid(root):
		return
	var sfx_vol := clampf(float(Engine.get_meta("syntaxtiles_sound_volume", 0.85)), 0.0, 1.0)
	if sfx_vol <= 0.01:
		return
	var player := AudioStreamPlayer.new()
	player.stream = STREAMS[sfx_name]
	player.volume_db = float(DEFAULT_VOLUMES.get(sfx_name, -4.0)) + linear_to_db(sfx_vol)
	if pitch_jitter > 0.0:
		player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	if AudioServer.get_bus_index("SFX") >= 0:
		player.bus = "SFX"
	root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
