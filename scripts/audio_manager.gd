extends Node

signal music_beat(energy: float)

const MIX_RATE := 44100
const ANALYSIS_BUS_NAME := "MusicAnalysis"
const MIN_BEAT_ENERGY := 0.008

var music_timer: Timer = null
var music_player: AudioStreamPlayer = null
var music_song := {}
var music_difficulty := {}
var music_beat_index := 0
var analysis_bus_index := -1
var spectrum_effect_index := -1
var spectrum_instance: AudioEffectSpectrumAnalyzerInstance = null
var beat_detection_enabled := false
var energy_history: Array[float] = []
var last_detected_beat_time := -10.0
var last_energy := 0.0
var last_music_error := ""


func _ready() -> void:
	_ensure_analysis_bus()
	set_process(false)


func play_hit(rating: String = "BOM") -> void:
	var frequency := 700.0
	match rating:
		"PERFEITO":
			frequency = 980.0
		"ÓTIMO":
			frequency = 850.0
		"BOM":
			frequency = 720.0
		_:
			frequency = 560.0
	_emit_tone(frequency, 0.08, 0.22)


func play_error() -> void:
	_emit_tone(180.0, 0.12, 0.18)


func play_game_over() -> void:
	_emit_tone(120.0, 0.35, 0.25)


func play_menu_blip() -> void:
	_emit_tone(420.0, 0.06, 0.12)


func play_music_stage(song: Dictionary, difficulty: Dictionary) -> bool:
	stop_music_stage()
	last_music_error = ""
	if song.is_empty():
		return false

	music_song = song.duplicate(true)
	music_difficulty = difficulty.duplicate(true)
	music_beat_index = 0

	if String(music_song.get("file_path", "")).strip_edges() != "":
		var use_analysis := not bool(music_song.get("uses_osu_beatmap", false))
		var imported_started := _play_imported_music(music_song, use_analysis)
		if imported_started:
			return use_analysis
		last_music_error = "Nao foi possivel tocar o audio: " + String(music_song.get("file_path", ""))
		if bool(music_song.get("uses_osu_beatmap", false)):
			return false

	music_timer = Timer.new()
	music_timer.one_shot = false
	add_child(music_timer)
	music_timer.timeout.connect(_on_music_beat)
	music_timer.start(SongLibrary.get_beat_interval(music_song))
	_on_music_beat()
	return false


func stop_music_stage() -> void:
	beat_detection_enabled = false
	set_process(false)

	if music_timer != null:
		music_timer.stop()
		music_timer.queue_free()
		music_timer = null

	if music_player != null:
		music_player.stop()
		music_player.queue_free()
		music_player = null

	music_song = {}
	music_difficulty = {}
	music_beat_index = 0
	energy_history.clear()
	last_detected_beat_time = -10.0
	last_energy = 0.0
	last_music_error = ""


func get_music_playback_msec() -> float:
	if music_player != null and music_player.playing:
		return music_player.get_playback_position() * 1000.0
	return -1.0


func _on_music_beat() -> void:
	if music_song.is_empty():
		return

	var scale: Array = music_song.get("scale", [0, 3, 7, 10, 12])
	var root_hz := float(music_song.get("root_hz", 220.0))
	var accent_every := int(music_song.get("accent_every", 4))
	var difficulty_id := String(music_difficulty.get("id", "normal"))
	var note_step := 1

	match difficulty_id:
		"easy":
			note_step = 1
		"normal":
			note_step = 2
		"hard":
			note_step = 3
		"impossible":
			note_step = 5

	var degree_index := int(music_beat_index * note_step) % scale.size()
	var semitones := float(scale[degree_index])
	var frequency := root_hz * pow(2.0, semitones / 12.0)
	var volume := 0.055 if music_beat_index % 2 == 0 else 0.038
	_emit_tone(frequency, 0.055, volume)

	if accent_every > 0 and music_beat_index % accent_every == 0:
		_emit_tone(root_hz * 0.5, 0.08, 0.045)

	music_beat_index += 1


func _process(_delta: float) -> void:
	if not beat_detection_enabled or music_player == null or not music_player.playing:
		return

	var energy: float = _read_music_energy()
	var average: float = _get_average_energy()
	var now: float = Time.get_ticks_msec() / 1000.0
	var cooldown: float = _get_analysis_cooldown()
	var max_wait: float = _get_analysis_max_wait()
	var energy_jump: bool = energy > max(MIN_BEAT_ENERGY, average * 1.45) and energy > last_energy * 1.18
	var silence_guard: bool = now - last_detected_beat_time >= max_wait and energy > MIN_BEAT_ENERGY

	energy_history.append(energy)
	if energy_history.size() > 42:
		energy_history.pop_front()

	if now - last_detected_beat_time >= cooldown and (energy_jump or silence_guard):
		last_detected_beat_time = now
		music_beat.emit(energy)

	last_energy = lerpf(last_energy, energy, 0.35)


func _play_imported_music(song: Dictionary, use_analysis: bool = true) -> bool:
	var file_path := String(song.get("file_path", "")).strip_edges()
	var stream := _load_audio_stream(file_path)
	if stream == null:
		return false

	_ensure_analysis_bus()
	music_player = AudioStreamPlayer.new()
	music_player.stream = stream
	music_player.bus = ANALYSIS_BUS_NAME
	add_child(music_player)
	music_player.play()

	beat_detection_enabled = use_analysis
	energy_history.clear()
	last_detected_beat_time = -10.0
	last_energy = 0.0
	set_process(use_analysis)
	return true


func _load_audio_stream(file_path: String) -> AudioStream:
	if not FileAccess.file_exists(file_path):
		return null

	match file_path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(file_path)
		"ogg", "oga":
			return AudioStreamOggVorbis.load_from_file(file_path)
		"wav":
			return AudioStreamWAV.load_from_file(file_path)
		_:
			return null


func _ensure_analysis_bus() -> void:
	analysis_bus_index = AudioServer.get_bus_index(ANALYSIS_BUS_NAME)
	if analysis_bus_index == -1:
		AudioServer.add_bus()
		analysis_bus_index = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(analysis_bus_index, ANALYSIS_BUS_NAME)

	if spectrum_effect_index == -1:
		var analyzer := AudioEffectSpectrumAnalyzer.new()
		analyzer.buffer_length = 1.6
		spectrum_effect_index = AudioServer.get_bus_effect_count(analysis_bus_index)
		AudioServer.add_bus_effect(analysis_bus_index, analyzer)

	spectrum_instance = AudioServer.get_bus_effect_instance(analysis_bus_index, spectrum_effect_index) as AudioEffectSpectrumAnalyzerInstance


func _read_music_energy() -> float:
	if spectrum_instance == null:
		return 0.0

	var bass := spectrum_instance.get_magnitude_for_frequency_range(40.0, 180.0, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX).length()
	var low_mid := spectrum_instance.get_magnitude_for_frequency_range(180.0, 900.0, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE).length()
	var high_mid := spectrum_instance.get_magnitude_for_frequency_range(900.0, 3200.0, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE).length()
	return bass * 1.8 + low_mid * 0.9 + high_mid * 0.45


func _get_average_energy() -> float:
	if energy_history.is_empty():
		return MIN_BEAT_ENERGY

	var total := 0.0
	for energy in energy_history:
		total += energy
	return max(MIN_BEAT_ENERGY, total / float(energy_history.size()))


func _get_analysis_cooldown() -> float:
	match String(music_difficulty.get("id", "normal")):
		"easy":
			return 0.48
		"normal":
			return 0.34
		"hard":
			return 0.24
		"impossible":
			return 0.16
	return 0.34


func _get_analysis_max_wait() -> float:
	match String(music_difficulty.get("id", "normal")):
		"easy":
			return 1.10
		"normal":
			return 0.82
		"hard":
			return 0.62
		"impossible":
			return 0.48
	return 0.82


func _emit_tone(frequency: float, duration: float, volume: float) -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = duration + 0.05

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	add_child(player)
	player.play()

	# Os sons são sintetizados em tempo real para evitar assets externos.
	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback != null:
		var frames := int(MIX_RATE * duration)
		for i in range(frames):
			var t := float(i) / float(MIX_RATE)
			var envelope := 1.0 - (t / duration)
			var sample := sin(TAU * frequency * t) * envelope
			playback.push_frame(Vector2(sample, sample))

	await get_tree().create_timer(duration + 0.05).timeout
	if is_instance_valid(player):
		player.queue_free()
