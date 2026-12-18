extends Node
## Procedural, self-generated sound effects. No external audio assets or network access.

const SAMPLE_RATE: int = 22050
const SETTINGS_PATH: String = "user://audio_settings.cfg"

var master_volume: float = 0.85
var effects_volume: float = 0.9
var music_volume: float = 0.35
var muted: bool = false
var ambience_player: AudioStreamPlayer
var _random := RandomNumberGenerator.new()

func _ready() -> void:
	_random.seed = 882731
	_load_settings()

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		master_volume = float(config.get_value("audio", "master", master_volume))
		effects_volume = float(config.get_value("audio", "effects", effects_volume))
		music_volume = float(config.get_value("audio", "music", music_volume))
		muted = bool(config.get_value("audio", "muted", muted))
	_apply_volumes()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "effects", effects_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "muted", muted)
	config.save(SETTINGS_PATH)
	_apply_volumes()

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	save_settings()

func set_effects_volume(value: float) -> void:
	effects_volume = clampf(value, 0.0, 1.0)
	save_settings()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	save_settings()
	if ambience_player != null and is_instance_valid(ambience_player):
		ambience_player.volume_db = linear_to_db(maxf(0.001, music_volume))

func set_muted(value: bool) -> void:
	muted = value
	save_settings()

func _apply_volumes() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, muted)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.001, master_volume)))
	if ambience_player != null and is_instance_valid(ambience_player):
		ambience_player.volume_db = linear_to_db(maxf(0.001, music_volume))
		if muted:
			ambience_player.stop()
		elif not ambience_player.playing:
			ambience_player.play()

func _play(stream: AudioStream, volume: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or muted or stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(0.001, effects_volume * volume))
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func play_bat_hit() -> void:
	_play(_make_tone(0.075, 185.0, 0.55, 1), 1.0)

func play_ball_bounce() -> void:
	_play(_make_tone(0.055, 115.0, 0.48, 2), 0.8)

func play_stumps_hit() -> void:
	_play(_make_tone(0.22, 720.0, 0.42, 3), 0.9)

func play_boundary_cheer() -> void:
	_play(_make_tone(0.8, 460.0, 0.28, 4), 0.8)

func play_wicket() -> void:
	_play(_make_tone(0.36, 245.0, 0.38, 5), 0.95)

func start_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if ambience_player != null and is_instance_valid(ambience_player):
		return
	ambience_player = AudioStreamPlayer.new()
	ambience_player.stream = _make_ambience()
	ambience_player.volume_db = linear_to_db(maxf(0.001, music_volume))
	add_child(ambience_player)
	if not muted:
		ambience_player.play()

func stop_ambience() -> void:
	if ambience_player != null and is_instance_valid(ambience_player):
		ambience_player.stop()
		ambience_player.queue_free()
		ambience_player = null

func _make_tone(duration: float, frequency: float, amplitude: float, kind: int) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var progress: float = float(i) / float(maxi(1, count - 1))
		var envelope: float = pow(1.0 - progress, 2.2)
		var wave: float = sin(TAU * frequency * t)
		if kind == 1:
			wave = sin(TAU * frequency * t) * 0.75 + sin(TAU * frequency * 2.73 * t) * 0.25
		elif kind == 3:
			wave = sin(TAU * frequency * t) * 0.5 + sin(TAU * frequency * 1.61 * t) * 0.5
		elif kind == 4:
			wave = sin(TAU * frequency * t) * 0.4 + _random.randf_range(-0.6, 0.6)
		elif kind == 5:
			wave = sin(TAU * frequency * t) * 0.65 + _random.randf_range(-0.35, 0.35)
		var sample: int = int(clampf(wave * envelope * amplitude, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream

func _make_ambience() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 4
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var crowd: float = sin(TAU * 0.22 * t) * 0.10 + sin(TAU * 0.37 * t) * 0.08
		crowd += _random.randf_range(-0.10, 0.10)
		var fade: float = minf(1.0, minf(float(i) / 500.0, float(count - i) / 500.0))
		data.encode_s16(i * 2, int(clampf(crowd * fade, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	stream.data = data
	return stream
