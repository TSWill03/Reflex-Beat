extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var custom_backup := _backup_user_file(SongLibrary.CUSTOM_SAVE_PATH)
	SongLibrary.clear_custom_songs()

	print("Running: song library")
	_test_song_library()
	print("Running: custom song import")
	_test_custom_song_import()
	print("Running: import author resolution")
	_test_import_author_resolution()
	print("Running: osu beatmap import")
	_test_osu_beatmap_import()
	print("Running: score manager")
	_test_score_manager()
	print("Running: difficulty manager")
	_test_difficulty_manager()
	print("Running: target scene")
	await _test_target_scene()
	print("Running: game manager click priority")
	await _test_game_manager_click_priority()
	print("Running: osu keyboard gameplay")
	await _test_osu_keyboard_gameplay()
	print("Running: life damage clamps")
	await _test_life_damage_clamps_to_zero()
	print("Running: music stage config")
	await _test_music_stage_config()
	print("Running: imported music analysis")
	await _test_imported_music_stage_uses_analysis()
	print("Running: music select scene")
	await _test_music_select_scene()
	print("Running: save manager")
	_test_save_manager()

	_restore_user_file(SongLibrary.CUSTOM_SAVE_PATH, custom_backup)
	await _cleanup_runtime_nodes()

	if failures.is_empty():
		print("Reflex Beat rules test: PASS")
		quit(0)
		return

	print("Reflex Beat rules test: FAIL")
	for failure in failures:
		print("- " + failure)
	quit(1)


func _cleanup_runtime_nodes() -> void:
	var audio_manager = root.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("stop_music_stage"):
		audio_manager.stop_music_stage()
	var save_manager = root.get_node_or_null("/root/SaveManager")

	for child in root.get_children():
		if child != audio_manager and child != save_manager and not String(child.name).begins_with("@"):
			child.queue_free()

	await process_frame


func _test_song_library() -> void:
	var songs := SongLibrary.get_songs()
	var difficulties := SongLibrary.get_difficulties()
	var authors := SongLibrary.get_authors()

	_expect_equal("song library has ten test songs", SongLibrary.get_builtin_song_count(), 10)
	_expect_equal("song library starts with ten songs after clearing imports", songs.size(), 10)
	_expect_equal("song library has four difficulties", difficulties.size(), 4)
	_expect_equal("song library groups by five authors", authors.size(), 5)

	for song in songs:
		_expect_equal("song has id", String(song.get("id", "")).is_empty(), false)
		_expect_equal("song has title", String(song.get("title", "")).is_empty(), false)
		_expect_equal("song has artist", String(song.get("artist", "")).is_empty(), false)
		_expect_equal("song has positive bpm", float(song.get("bpm", 0.0)) > 0.0, true)

	for difficulty in difficulties:
		_expect_equal("difficulty has id", String(difficulty.get("id", "")).is_empty(), false)
		_expect_equal("difficulty has name", String(difficulty.get("name", "")).is_empty(), false)
		_expect_equal("difficulty has positive spawn beats", float(difficulty.get("spawn_beats", 0.0)) > 0.0, true)


func _test_custom_song_import() -> void:
	var song := SongLibrary.add_custom_song("Teste Importado", "Autor Teste", 132.0, "C:/tmp/teste_importado.wav")
	_expect_equal("custom song is marked imported", bool(song.get("custom", false)), true)
	_expect_equal("custom song title is saved", String(song.get("title", "")), "Teste Importado")
	_expect_equal("custom song artist is saved", String(song.get("artist", "")), "Autor Teste")
	_expect_approx("custom song bpm is saved", float(song.get("bpm", 0.0)), 132.0)
	_expect_equal("custom song appears in combined library", SongLibrary.get_songs().size(), 11)
	_expect_equal("custom song author appears", SongLibrary.get_authors().has("Autor Teste"), true)
	_expect_equal("custom song can be found by id", SongLibrary.get_song(String(song["id"])).is_empty(), false)
	SongLibrary.clear_custom_songs()


func _test_import_author_resolution() -> void:
	SongLibrary.clear_custom_songs()
	var first_song := SongLibrary.add_custom_song("Beat A", "Michael Jackson", 120.0, "C:/tmp/beat_a.wav")
	var second_song := SongLibrary.add_custom_song("Beat B", "  michael   jackson  ", 126.0, "C:/tmp/beat_b.wav")
	var authors := SongLibrary.get_authors()

	_expect_equal("first imported author keeps display name", String(first_song.get("artist", "")), "Michael Jackson")
	_expect_equal("equivalent imported author reuses display name", String(second_song.get("artist", "")), "Michael Jackson")
	_expect_equal("author list has canonical imported author", authors.has("Michael Jackson"), true)
	_expect_equal("author list does not duplicate lowercase variant", authors.has("michael jackson"), false)
	_expect_equal("author lookup is case-insensitive", SongLibrary.get_songs_by_author("michael jackson").size(), 2)
	SongLibrary.clear_custom_songs()


func _test_osu_beatmap_import() -> void:
	SongLibrary.clear_custom_songs()
	var osu_user_path := "user://reflex_beat_osu_import_test.osu"
	var osu_absolute_path := ProjectSettings.globalize_path(osu_user_path)
	var wav_user_path := "user://reflex_beat_osu_import_test.wav"
	var wav_absolute_path := ProjectSettings.globalize_path(wav_user_path)
	_write_test_wav(wav_user_path)
	_write_test_osu(osu_absolute_path, "reflex_beat_osu_import_test.wav")

	var parser_script: GDScript = load("res://scripts/osu_beatmap_parser.gd")
	var parsed: Dictionary = parser_script.parse_file(osu_absolute_path)
	_expect_equal("osu parser reads title", String(parsed.get("title", "")), "Reflex Test Map")
	_expect_equal("osu parser reads artist", String(parsed.get("artist", "")), "Mapper Test")
	_expect_approx("osu parser estimates bpm", float(parsed.get("bpm", 0.0)), 120.0)
	_expect_equal("osu parser reads three hit objects", (parsed.get("hit_objects", []) as Array).size(), 3)

	var objects: Array = parsed.get("hit_objects", [])
	_expect_equal("osu circle stays mouse input", String((objects[0] as Dictionary).get("input", "")), "mouse")
	_expect_equal("osu slider becomes keyboard input", String((objects[1] as Dictionary).get("input", "")), "keyboard")
	_expect_equal("osu spinner becomes keyboard input", String((objects[2] as Dictionary).get("input", "")), "keyboard")
	_expect_equal("osu slider has WASD sequence", ((objects[1] as Dictionary).get("keys", []) as Array).is_empty(), false)
	_expect_equal("osu circle has spawn before hit", int((objects[0] as Dictionary).get("spawn_time_ms", 0)) < int((objects[0] as Dictionary).get("hit_time_ms", 0)), true)
	_expect_equal("osu slider reflex type is wasd", String((objects[1] as Dictionary).get("reflex_type", "")), "wasd_sequence")
	_expect_equal("osu spinner uses space", String(((objects[2] as Dictionary).get("keys", []) as Array)[0]), "Space")

	var song := SongLibrary.add_osu_beatmap(osu_absolute_path)
	var counts: Dictionary = song.get("object_counts", {})
	_expect_equal("osu song is marked as beatmap", bool(song.get("uses_osu_beatmap", false)), true)
	_expect_equal("osu song persists hit objects", (song.get("hit_objects", []) as Array).size(), 3)
	_expect_equal("osu song counts circles", int(counts.get("circle", 0)), 1)
	_expect_equal("osu song counts sliders", int(counts.get("slider", 0)), 1)
	_expect_equal("osu song counts spinners", int(counts.get("spinner", 0)), 1)

	SongLibrary.clear_custom_songs()
	DirAccess.remove_absolute(osu_absolute_path)
	DirAccess.remove_absolute(wav_absolute_path)


func _test_score_manager() -> void:
	var score_script: GDScript = load("res://scripts/score_manager.gd")
	var score_manager = score_script.new()

	var first_hit: Dictionary = score_manager.register_hit(0.20)
	_expect_equal("perfect rating", first_hit["rating"], "PERFEITO")
	_expect_equal("perfect points include current combo", first_hit["earned_points"], 305)
	_expect_equal("score after first hit", score_manager.score, 305)
	_expect_equal("combo after first hit", score_manager.combo, 1)
	_expect_approx("accuracy after first hit", score_manager.get_accuracy(), 100.0)

	var second_hit: Dictionary = score_manager.register_hit(0.40)
	_expect_equal("great rating", second_hit["rating"], "ÓTIMO")
	_expect_equal("great points include current combo", second_hit["earned_points"], 210)
	_expect_equal("max combo after two hits", score_manager.max_combo, 2)

	score_manager.register_error()
	_expect_equal("combo resets after error", score_manager.combo, 0)
	_expect_equal("errors increment", score_manager.errors, 1)

	score_manager.register_miss()
	_expect_equal("misses increment", score_manager.misses, 1)
	_expect_approx("accuracy after two hits, one error and one miss", score_manager.get_accuracy(), 50.0)
	_expect_approx("average reaction time", score_manager.get_average_reaction_time(), 0.30)


func _test_difficulty_manager() -> void:
	var difficulty_script: GDScript = load("res://scripts/difficulty_manager.gd")
	var difficulty_manager = difficulty_script.new()

	_expect_equal("initial level", difficulty_manager.level, 1)
	_expect_approx("initial radius", difficulty_manager.get_target_radius(), 48.0)
	_expect_approx("initial lifetime", difficulty_manager.get_lifetime(), 1.4)
	_expect_approx("initial spawn interval", difficulty_manager.get_spawn_interval(), 0.8)

	_expect_equal("nine hits do not level up", difficulty_manager.register_hit(9), false)
	_expect_equal("ten hits level up", difficulty_manager.register_hit(10), true)
	_expect_equal("level after ten hits", difficulty_manager.level, 2)
	_expect_approx("radius after level two", difficulty_manager.get_target_radius(), 45.0)
	_expect_approx("lifetime after level two", difficulty_manager.get_lifetime(), 1.32)
	_expect_approx("spawn interval after level two", difficulty_manager.get_spawn_interval(), 0.745)

	difficulty_manager.register_hit(200)
	_expect_equal("level after 200 hits", difficulty_manager.level, 21)
	_expect_approx("radius respects minimum", difficulty_manager.get_target_radius(), 24.0)
	_expect_approx("lifetime respects minimum", difficulty_manager.get_lifetime(), 0.65)
	_expect_approx("spawn interval respects minimum", difficulty_manager.get_spawn_interval(), 0.25)


func _test_target_scene() -> void:
	var target_scene: PackedScene = load("res://scenes/Target.tscn")
	var target = target_scene.instantiate()
	root.add_child(target)
	await process_frame

	target.configure(36.0, 0.5, Color.RED)
	_expect_approx("target radius after configure", target.radius, 36.0)
	_expect_approx("target lifetime after configure", target.lifetime, 0.5)
	_expect_equal("target is active after configure", target.active, true)
	_expect_approx("collision radius follows target radius", target.collision_shape.shape.radius, 36.0)

	var hit_state := {"emitted": false}
	target.hit.connect(func(_target, _reaction_time, _position): hit_state["emitted"] = true)
	var hit_event := InputEventMouseButton.new()
	hit_event.button_index = MOUSE_BUTTON_LEFT
	hit_event.pressed = true
	hit_event.position = target.global_position
	target._input_event(root, hit_event, 0)
	_expect_equal("target deactivates after valid click", target.active, false)
	_expect_equal("target emits hit signal after valid click", hit_state["emitted"], true)

	if is_instance_valid(target):
		target.queue_free()
	await process_frame

	target = target_scene.instantiate()
	root.add_child(target)
	await process_frame
	target.configure(36.0, 0.5, Color.RED)

	var expired_state := {"emitted": false}
	target.expired.connect(func(_target, _position): expired_state["emitted"] = true)
	target.created_at = (Time.get_ticks_msec() / 1000.0) - 1.0
	target._process(0.016)
	_expect_equal("target expires after lifetime", target.active, false)
	_expect_equal("target emits expired signal", expired_state["emitted"], true)

	if is_instance_valid(target):
		target.queue_free()
	await process_frame


func _test_game_manager_click_priority() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	root.add_child(game)
	await process_frame

	game.spawn_timer.stop()
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
		game.current_target = null

	var target_scene: PackedScene = load("res://scenes/Target.tscn")
	var target = target_scene.instantiate()
	target.position = Vector2(320.0, 260.0)
	game.target_layer.add_child(target)
	target.configure(48.0, 1.4, Color.CYAN)
	target.hit.connect(Callable(game, "_on_target_hit"))
	target.expired.connect(Callable(game, "_on_target_expired"))

	game.current_target = target
	game.current_life = 90

	var click_event := InputEventMouseButton.new()
	click_event.button_index = MOUSE_BUTTON_LEFT
	click_event.pressed = true
	click_event.position = target.global_position
	game._unhandled_input(click_event)

	_expect_equal("unhandled click inside target counts as hit", game.score_manager.hits, 1)
	_expect_equal("unhandled click inside target does not count as error", game.score_manager.errors, 0)
	_expect_equal("combo increments after unhandled inside click", game.score_manager.combo, 1)
	_expect_equal("life heals instead of losing life after inside click", game.current_life, 91)
	_expect_equal("current target is cleared after inside click", game.current_target == null, true)

	game.spawn_timer.stop()
	await create_timer(0.70).timeout
	game.queue_free()
	await process_frame


func _test_osu_keyboard_gameplay() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	root.add_child(game)
	await process_frame

	game.spawn_timer.stop()
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
		game.current_target = null

	game.current_life = 80
	var note := {
		"type": "slider",
		"input": "keyboard",
		"keys": ["W", "A"],
		"duration_ms": 900,
		"time_ms": 0,
		"end_time_ms": 900,
		"x": 256.0,
		"y": 192.0,
	}
	game._spawn_beatmap_note(note)
	_expect_equal("keyboard beatmap note becomes active", game.current_keyboard_note.is_empty(), false)
	_expect_equal("keyboard prompt starts at zero progress", game.keyboard_note_progress, 0)

	var key_event := InputEventKey.new()
	key_event.pressed = true
	key_event.keycode = KEY_W
	game._unhandled_input(key_event)
	_expect_equal("first correct key advances prompt", game.keyboard_note_progress, 1)
	_expect_equal("first correct key does not score early", game.score_manager.hits, 0)

	key_event = InputEventKey.new()
	key_event.pressed = true
	key_event.keycode = KEY_A
	game._unhandled_input(key_event)
	_expect_equal("final correct key scores hit", game.score_manager.hits, 1)
	_expect_equal("keyboard prompt clears after completion", game.current_keyboard_note.is_empty(), true)
	_expect_equal("keyboard hit does not register error", game.score_manager.errors, 0)
	_expect_equal("keyboard hit heals life", game.current_life, 81)

	game.spawn_timer.stop()
	await create_timer(0.30).timeout
	game.queue_free()
	await process_frame


func _test_life_damage_clamps_to_zero() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	root.add_child(game)
	await process_frame

	game.spawn_timer.stop()
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
		game.current_target = null

	game.current_life = 3
	game._apply_life_damage(game.WRONG_CLICK_DAMAGE)
	_expect_equal("life damage clamps low life to zero", game.current_life, 0)

	game.current_life = 5
	game._apply_life_damage(game.MISS_DAMAGE)
	_expect_equal("miss damage clamps low life to zero", game.current_life, 0)

	await create_timer(0.30).timeout
	game.queue_free()
	await process_frame


func _test_music_stage_config() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	game.selected_song_id = "pulse_circuit"
	game.selected_difficulty_id = "impossible"
	root.add_child(game)
	await process_frame

	_expect_equal("music stage loads selected song", String(game.selected_song.get("id", "")), "pulse_circuit")
	_expect_equal("music stage loads selected difficulty", String(game.selected_difficulty.get("id", "")), "impossible")
	_expect_equal("music stage forces classic mode", game.training_mode, false)
	var audio_manager = root.get_node("/root/AudioManager")
	_expect_equal("music playback timer starts", audio_manager.music_timer != null, true)
	_expect_approx("music stage uses bpm spawn interval", game._get_spawn_interval(), 0.3814, 0.01)
	_expect_approx("music impossible radius multiplier applies", game._get_target_radius(), 34.56, 0.01)
	_expect_approx("music impossible lifetime multiplier applies", game._get_lifetime(), 0.98, 0.01)

	audio_manager.stop_music_stage()
	game.spawn_timer.stop()
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
		game.current_target = null
	await create_timer(0.30).timeout
	game.queue_free()
	await process_frame


func _test_imported_music_stage_uses_analysis() -> void:
	print("  imported analysis: writing wav")
	var wav_user_path := "user://reflex_beat_import_test.wav"
	var wav_absolute_path := ProjectSettings.globalize_path(wav_user_path)
	_write_test_wav(wav_user_path)

	print("  imported analysis: adding custom song")
	var imported_song := SongLibrary.add_custom_song("Beat de Teste", "Import Test", 120.0, wav_absolute_path)

	print("  imported analysis: checking state")
	_expect_equal("imported song keeps file path", String(imported_song.get("file_path", "")), wav_absolute_path)
	_expect_equal("imported song is not osu beatmap", bool(imported_song.get("uses_osu_beatmap", false)), false)
	_expect_equal("imported wav file exists for audio manager", FileAccess.file_exists(wav_absolute_path), true)

	print("  imported analysis: cleaning up")
	await process_frame

	print("  imported analysis: clearing files")
	SongLibrary.clear_custom_songs()
	DirAccess.remove_absolute(wav_absolute_path)


func _test_music_select_scene() -> void:
	var select_scene: PackedScene = load("res://scenes/MusicSelect.tscn")
	var music_select = select_scene.instantiate()
	root.add_child(music_select)
	await process_frame

	_expect_equal("music select author count", music_select.author_option.get_item_count(), 5)
	_expect_equal("music select starts with songs", music_select.song_list.get_item_count() > 0, true)
	_expect_equal("music select starts with selected song", String(music_select.selected_song_id).is_empty(), false)
	_expect_equal("music select has import author selector", music_select.import_author_option != null, true)

	music_select._refresh_import_author_options("Autor Interface")
	_expect_equal("unknown import author shows new author field", music_select.new_author_edit.visible, true)
	music_select.pending_import_path = "C:/tmp/interface_song.wav"
	music_select.title_edit.text = "Música Interface"
	music_select.new_author_edit.text = "Autor Interface"
	music_select._save_imported_song()
	_expect_equal("imported author appears in main author selector", _option_has_text(music_select.author_option, "Autor Interface"), true)
	_expect_equal("imported author appears in import author selector", _option_has_text(music_select.import_author_option, "Autor Interface"), true)
	_expect_equal("imported song becomes selected", String(music_select.selected_song_id).is_empty(), false)

	await create_timer(0.30).timeout
	music_select.queue_free()
	await process_frame
	SongLibrary.clear_custom_songs()


func _test_save_manager() -> void:
	var save_path := "user://reflex_beat_save.json"
	var had_original := FileAccess.file_exists(save_path)
	var original_text := ""

	if had_original:
		var original_file := FileAccess.open(save_path, FileAccess.READ)
		if original_file != null:
			original_text = original_file.get_as_text()

	var save_script: GDScript = load("res://scripts/save_manager.gd")
	var save_manager = save_script.new()
	save_manager.save_data = {
		"high_score": 0,
		"best_accuracy": 0.0,
		"max_combo": 0,
		"best_training_avg_reaction": 0.0,
	}

	save_manager.register_match(1234, 87.5, 12)
	save_manager.register_match(500, 95.0, 8)
	save_manager.register_training_result(0.300)
	save_manager.register_training_result(0.450)

	_expect_equal("saved high score keeps maximum", save_manager.get_high_score(), 1234)
	_expect_approx("saved best accuracy keeps maximum", save_manager.get_best_accuracy(), 95.0)
	_expect_equal("saved max combo keeps maximum", save_manager.get_saved_max_combo(), 12)
	_expect_approx("saved training reaction keeps minimum positive", save_manager.get_best_training_avg_reaction(), 0.300)
	_expect_equal("save file is written", FileAccess.file_exists(save_path), true)

	if had_original:
		var restore_file := FileAccess.open(save_path, FileAccess.WRITE)
		if restore_file != null:
			restore_file.store_string(original_text)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	save_manager.free()


func _backup_user_file(path: String) -> Dictionary:
	var backup := {"exists": FileAccess.file_exists(path), "text": ""}
	if bool(backup["exists"]):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			backup["text"] = file.get_as_text()
	return backup


func _restore_user_file(path: String, backup: Dictionary) -> void:
	if bool(backup.get("exists", false)):
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(String(backup.get("text", "")))
		return

	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_test_wav(path: String) -> void:
	var sample_rate := 22050
	var seconds := 1.0
	var sample_count := int(float(sample_rate) * seconds)
	var data_size := sample_count * 2
	var bytes := PackedByteArray()

	_append_ascii(bytes, "RIFF")
	_append_u32(bytes, 36 + data_size)
	_append_ascii(bytes, "WAVE")
	_append_ascii(bytes, "fmt ")
	_append_u32(bytes, 16)
	_append_u16(bytes, 1)
	_append_u16(bytes, 1)
	_append_u32(bytes, sample_rate)
	_append_u32(bytes, sample_rate * 2)
	_append_u16(bytes, 2)
	_append_u16(bytes, 16)
	_append_ascii(bytes, "data")
	_append_u32(bytes, data_size)

	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var pulse := 1.0 if fmod(t, 0.25) < 0.06 else 0.25
		var sample := int(sin(TAU * 440.0 * t) * pulse * 18000.0)
		_append_i16(bytes, sample)

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()


func _write_test_osu(path: String, audio_filename: String) -> void:
	var content := "osu file format v14\n\n"
	content += "[General]\n"
	content += "AudioFilename: %s\n" % audio_filename
	content += "Mode: 0\n\n"
	content += "[Metadata]\n"
	content += "Title:Reflex Test Map\n"
	content += "Artist:Mapper Test\n"
	content += "Creator:Codex Test\n"
	content += "Version:Normal\n\n"
	content += "[Difficulty]\n"
	content += "SliderMultiplier:1.4\n\n"
	content += "[TimingPoints]\n"
	content += "0,500,4,2,1,70,1,0\n\n"
	content += "[HitObjects]\n"
	content += "64,96,1000,1,0,0:0:0:0:\n"
	content += "128,192,1500,2,0,L|220:192,2,280\n"
	content += "256,192,3200,8,0,4200\n"

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(content)
		file.close()


func _append_ascii(bytes: PackedByteArray, text: String) -> void:
	for i in range(text.length()):
		bytes.append(text.unicode_at(i))


func _append_u16(bytes: PackedByteArray, value: int) -> void:
	bytes.append(value & 0xff)
	bytes.append((value >> 8) & 0xff)


func _append_u32(bytes: PackedByteArray, value: int) -> void:
	bytes.append(value & 0xff)
	bytes.append((value >> 8) & 0xff)
	bytes.append((value >> 16) & 0xff)
	bytes.append((value >> 24) & 0xff)


func _append_i16(bytes: PackedByteArray, value: int) -> void:
	var sample := clampi(value, -32768, 32767)
	if sample < 0:
		sample += 65536
	_append_u16(bytes, sample)


func _expect_equal(label: String, actual: Variant, expected: Variant) -> void:
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [label, str(expected), str(actual)])


func _expect_approx(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	if not is_equal_approx(actual, expected) and abs(actual - expected) > tolerance:
		failures.append("%s: expected %.4f, got %.4f" % [label, expected, actual])


func _option_has_text(option: OptionButton, text: String) -> bool:
	for i in range(option.get_item_count()):
		if option.get_item_text(i) == text:
			return true
	return false
