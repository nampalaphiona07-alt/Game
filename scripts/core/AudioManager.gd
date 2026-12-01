extends Node
## Manages background music loop and UI/world sound effects with accessibility controls.

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _streams: Dictionary = {}
var _current_music_key: String = "music"


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SfxPlayer"
	add_child(_sfx_player)

	_engine_player = AudioStreamPlayer.new()
	_engine_player.name = "EnginePlayer"
	add_child(_engine_player)

	_load_streams()
	EventBus.settings_changed.connect(apply_settings)
	apply_settings()


func _load_streams() -> void:
	var paths: Dictionary = {
		"click": "res://assets/audio/ui_click.wav",
		"cash": "res://assets/audio/cash_chime.wav",
		"milestone": "res://assets/audio/milestone_fanfare.wav",
		"alert": "res://assets/audio/alert_pop.wav",
		"music": "res://assets/audio/city_ambient_loop.wav",
		"synth_fm": "res://assets/audio/synth_coast_fm.wav",
		"engine": "res://assets/audio/engine_hum.wav",
		"horn": "res://assets/audio/car_horn.wav",
	}
	for k in paths.keys():
		var p: String = paths[k]
		if ResourceLoader.exists(p):
			var stream: AudioStream = load(p)
			if stream != null:
				_streams[k] = stream


func start_music(stream_key: String = "music") -> void:
	if DisplayServer.get_name() == "headless":
		return
	_current_music_key = stream_key
	if _streams.has(stream_key) and _music_player != null:
		var music_stream: AudioStream = _streams[stream_key]
		if music_stream is AudioStreamWAV:
			(music_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		if _music_player.stream != music_stream:
			_music_player.stream = music_stream
		if not _music_player.playing:
			_music_player.play()


func set_radio_mode(station_idx: int) -> void:
	if station_idx == 1:
		start_music("synth_fm")
	else:
		start_music("music")


func play_sfx(sfx_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if bool(GameState.settings.get("muted", false)):
		return
	if _streams.has(sfx_name) and _sfx_player != null:
		_sfx_player.stream = _streams[sfx_name]
		_sfx_player.play()


func apply_settings() -> void:
	var muted: bool = bool(GameState.settings.get("muted", false))
	var mus_vol: float = float(GameState.settings.get("music_volume", 0.45))
	var sfx_vol: float = float(GameState.settings.get("sfx_volume", 0.70))
	if _music_player != null:
		_music_player.volume_db = -80.0 if (muted or mus_vol <= 0.01) else linear_to_db(mus_vol)
	if _sfx_player != null:
		_sfx_player.volume_db = -80.0 if (muted or sfx_vol <= 0.01) else linear_to_db(sfx_vol)
	if _engine_player != null:
		_engine_player.volume_db = -80.0 if (muted or sfx_vol <= 0.01) else linear_to_db(sfx_vol * 0.35)


func set_engine_sound(active: bool, speed_ratio: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless" or _engine_player == null:
		return
	if not active or bool(GameState.settings.get("muted", false)):
		if _engine_player.playing:
			_engine_player.stop()
		return
	if _streams.has("engine"):
		var eng_stream: AudioStream = _streams["engine"]
		if eng_stream is AudioStreamWAV:
			(eng_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		if _engine_player.stream != eng_stream:
			_engine_player.stream = eng_stream
		_engine_player.pitch_scale = clampf(0.75 + speed_ratio * 1.15, 0.7, 2.1)
		if not _engine_player.playing:
			_engine_player.play()
