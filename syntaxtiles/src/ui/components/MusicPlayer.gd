class_name MusicPlayer
extends Node

const TRACKS := {
	"menu": preload("res://assets/audio/music/menu.wav"),
	"village": preload("res://assets/audio/music/village.wav"),
	"forest": preload("res://assets/audio/music/forest.wav"),
	"cavern": preload("res://assets/audio/music/cavern.wav"),
	"gameplay": preload("res://assets/audio/music/gameplay.mp3"),
}

const TRACK_VOLUMES := {
	"menu": -10.0,
	"village": -10.0,
	"forest": -10.0,
	"cavern": -10.0,
	"gameplay": -12.0,
}

const NODE_NAME := "_SyntaxTilesMusicManager"

var _player: AudioStreamPlayer
var _current_track: String = ""
var _base_db: float = -10.0
var _fade_tween: Tween
var _duck_tween: Tween
var _duck_offset_db: float = 0.0


static func _manager(host: Node) -> MusicPlayer:
	if DisplayServer.get_name() == "headless":
		return null
	if not is_instance_valid(host) or not host.is_inside_tree():
		return null
	var root := host.get_tree().root
	if not is_instance_valid(root):
		return null
	var existing := root.get_node_or_null(NODE_NAME)
	if existing is MusicPlayer:
		return existing
	if Engine.has_meta("_syntaxtiles_music_mgr_pending"):
		var pending: Variant = Engine.get_meta("_syntaxtiles_music_mgr_pending")
		if is_instance_valid(pending) and pending is MusicPlayer:
			return pending
	var mgr := MusicPlayer.new()
	mgr.name = NODE_NAME
	Engine.set_meta("_syntaxtiles_music_mgr_pending", mgr)
	root.call_deferred("add_child", mgr)
	return mgr


static func play_track(host: Node, track_name: String) -> void:
	var mgr := _manager(host)
	if mgr != null:
		mgr._switch_to(track_name)


static func set_enabled(host: Node, enabled: bool) -> void:
	Engine.set_meta("syntaxtiles_music_enabled", enabled)
	var mgr := _manager(host)
	if mgr != null:
		mgr._apply_enabled(enabled)


static func duck(host: Node, hold_sec: float = 0.75, drop_db: float = -11.0) -> void:
	var mgr := _manager(host)
	if mgr != null:
		mgr._do_duck(hold_sec, drop_db)


static func set_volume(host: Node, linear: float) -> void:
	var clamped := clampf(linear, 0.0, 1.0)
	Engine.set_meta("syntaxtiles_music_volume", clamped)
	var mgr := _manager(host)
	if mgr != null:
		mgr._apply_volume()


func _target_db() -> float:
	var vol := clampf(float(Engine.get_meta("syntaxtiles_music_volume", 0.8)), 0.0, 1.0)
	if vol <= 0.01:
		return -80.0
	return _base_db + linear_to_db(vol) + _duck_offset_db


func _apply_volume() -> void:
	if not is_instance_valid(_player):
		return
	var vol := clampf(float(Engine.get_meta("syntaxtiles_music_volume", 0.8)), 0.0, 1.0)
	var enabled := bool(Engine.get_meta("syntaxtiles_music_enabled", true))
	if not enabled or vol <= 0.01:
		_player.volume_db = -80.0
	else:
		_player.volume_db = _target_db()


func _ready() -> void:
	if Engine.has_meta("_syntaxtiles_music_mgr_pending"):
		Engine.remove_meta("_syntaxtiles_music_mgr_pending")
	_player = AudioStreamPlayer.new()
	_player.name = "BgmStream"
	if AudioServer.get_bus_index("Music") >= 0:
		_player.bus = "Music"
	_player.finished.connect(_on_finished)
	add_child(_player)
	if not _current_track.is_empty():
		var queued := _current_track
		_current_track = ""
		_switch_to(queued)


func _on_finished() -> void:
	# Fallback seamless loop even if a WAV/MP3 import loop flag wasn't set
	if not _current_track.is_empty() and bool(Engine.get_meta("syntaxtiles_music_enabled", true)):
		if is_instance_valid(_player) and _player.stream != null:
			_player.play()


func _switch_to(track_name: String) -> void:
	if not TRACKS.has(track_name):
		return
	if not is_instance_valid(_player):
		_current_track = track_name
		_base_db = float(TRACK_VOLUMES.get(track_name, -10.0))
		return
	var enabled := bool(Engine.get_meta("syntaxtiles_music_enabled", true))
	if _current_track == track_name:
		if enabled and is_instance_valid(_player) and not _player.playing:
			_player.volume_db = _target_db()
			_player.play()
		return
	_current_track = track_name
	_base_db = float(TRACK_VOLUMES.get(track_name, -10.0))
	if _fade_tween:
		_fade_tween.kill()
	if not enabled:
		_player.stream = TRACKS[track_name]
		_player.stop()
		return
	if _player.playing:
		_fade_tween = create_tween()
		_fade_tween.tween_property(_player, "volume_db", -34.0, 0.28)
		_fade_tween.tween_callback(func() -> void:
			_player.stream = TRACKS[track_name]
			_player.volume_db = -30.0
			_player.play()
			var up := create_tween()
			up.tween_property(_player, "volume_db", _target_db(), 0.35))
	else:
		_player.stream = TRACKS[track_name]
		_player.volume_db = -28.0
		_player.play()
		_fade_tween = create_tween()
		_fade_tween.tween_property(_player, "volume_db", _target_db(), 0.45)


func _apply_enabled(enabled: bool) -> void:
	if not is_instance_valid(_player):
		return
	if not enabled:
		if _fade_tween:
			_fade_tween.kill()
		_player.stop()
	elif not _current_track.is_empty():
		if _player.stream == null and TRACKS.has(_current_track):
			_player.stream = TRACKS[_current_track]
		_player.volume_db = _target_db()
		if not _player.playing:
			_player.play()


func _do_duck(hold_sec: float, drop_db: float) -> void:
	if not is_instance_valid(_player) or not _player.playing:
		return
	if _duck_tween:
		_duck_tween.kill()
	_duck_offset_db = drop_db
	_duck_tween = create_tween()
	_duck_tween.tween_property(_player, "volume_db", _target_db(), 0.08)
	_duck_tween.tween_interval(hold_sec)
	_duck_tween.tween_callback(func() -> void: _duck_offset_db = 0.0)
	_duck_tween.tween_property(_player, "volume_db", _target_db(), 0.45)
