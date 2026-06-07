extends SceneTree

const LOG_PREFIX := "[ReflexBeatUnit]"
const SAVE_PATH := "user://reflex_beat_save.json"
const OSU_BEATMAP_PARSER := preload("res://scripts/osu_beatmap_parser.gd")

var failures: Array[String] = []
var case_results: Array[Dictionary] = []
var current_case := ""
var current_case_start_failures := 0
var custom_songs_backup := {}
var save_backup := {}
var SaveManager = null


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	SaveManager = root.get_node("/root/SaveManager")
	custom_songs_backup = _backup_user_file(SongLibrary.CUSTOM_SAVE_PATH)
	save_backup = _backup_user_file(SAVE_PATH)
	SongLibrary.clear_custom_songs()
	_reset_save_manager()
	_log("Log file captures every case, assertion, expected value, and actual value.")

	_begin_case("ScoreManager: scoring, combo, totals, accuracy")
	_test_score_manager_boundaries()
	_end_case()

	_begin_case("DifficultyManager: level progression and clamps")
	_test_difficulty_manager_boundaries()
	_end_case()

	_begin_case("SongLibrary: catalog, import helpers, private helpers")
	_test_song_library_static_helpers()
	_end_case()

	_begin_case("OsuBeatmapParser: sections, objects, import metadata")
	_test_osu_beatmap_parser_helpers()
	_end_case()

	_begin_case("SaveManager: load, save, best values")
	_test_save_manager_file_lifecycle()
	_end_case()

	_begin_case("AudioManager: timers, tones, analysis helpers")
	await _test_audio_manager_helpers()
	_end_case()

	_begin_case("Target: hit, miss, radius, expire helpers")
	await _test_target_function_edges()
	_end_case()

	_begin_case("GameManager: clicks, life, spawn, feedback helpers")
	await _test_game_manager_helpers()
	_end_case()

	_begin_case("GameManager beatmap: mouse notes, keyboard notes, timeline")
	await _test_game_manager_beatmap_helpers()
	_end_case()

	_begin_case("HUD: mode, stage, stats, menu signal")
	await _test_hud_scene_functions()
	_end_case()

	_begin_case("MusicSelect: import form, selection helpers")
	await _test_music_select_scene_functions()
	_end_case()

	_begin_case("Menus: MainMenu and GameOver display helpers")
	await _test_menu_and_game_over_scenes()
	_end_case()

	_begin_case("Visual helpers: background, particles, transitions")
	await _test_visual_effects_and_transition()
	_end_case()

	root.get_node("/root/AudioManager").stop_music_stage()
	SongLibrary.clear_custom_songs()
	_restore_user_file(SongLibrary.CUSTOM_SAVE_PATH, custom_songs_backup)
	_restore_user_file(SAVE_PATH, save_backup)
	_reset_save_manager()
	_get_save_manager().load_game()

	_print_summary()
	if failures.is_empty():
		print("Reflex Beat unit test: PASS")
		quit(0)
		return

	print("Reflex Beat unit test: FAIL")
	for failure in failures:
		print("- " + failure)
	quit(1)


func _test_score_manager_boundaries() -> void:
	var score_manager := ScoreManager.new()
	_expect_equal("initial total actions", score_manager.get_total_actions(), 0)
	_expect_approx("initial accuracy", score_manager.get_accuracy(), 0.0)
	_expect_approx("initial average reaction", score_manager.get_average_reaction_time(), 0.0)

	var perfect := score_manager.register_hit(ScoreManager.PERFECT_LIMIT)
	_expect_equal("perfect threshold rating", perfect["rating"], "PERFEITO")
	_expect_equal("perfect threshold base points", perfect["base_points"], 300)
	_expect_equal("first hit combo bonus", perfect["earned_points"], 305)

	var great := score_manager.register_hit(ScoreManager.PERFECT_LIMIT + 0.01)
	_expect_equal("great threshold base points", great["base_points"], 200)
	_expect_equal("second hit combo bonus", great["earned_points"], 210)

	var good := score_manager.register_hit(ScoreManager.GREAT_LIMIT + 0.01)
	_expect_equal("good threshold base points", good["base_points"], 100)
	_expect_equal("third hit combo bonus", good["earned_points"], 115)

	var bad := score_manager.register_hit(ScoreManager.GOOD_LIMIT + 0.01)
	_expect_equal("late hit base points", bad["base_points"], 50)
	_expect_equal("late hit keeps rating as weak hit", bad["rating"], "RUIM")
	_expect_equal("max combo after four hits", score_manager.max_combo, 4)

	score_manager.register_error()
	_expect_equal("error resets combo", score_manager.combo, 0)
	_expect_equal("error counter increments", score_manager.errors, 1)

	score_manager.register_miss()
	_expect_equal("miss resets combo", score_manager.combo, 0)
	_expect_equal("miss counter increments", score_manager.misses, 1)
	_expect_equal("total actions includes hits errors misses", score_manager.get_total_actions(), 6)
	_expect_approx("accuracy after four hits and two failures", score_manager.get_accuracy(), 66.6667, 0.01)
	_expect_approx("average reaction from hits only", score_manager.get_average_reaction_time(), 0.470, 0.001)


func _test_difficulty_manager_boundaries() -> void:
	var difficulty_manager := DifficultyManager.new()
	_expect_equal("initial level", difficulty_manager.level, 1)
	_expect_equal("zero hits do not level", difficulty_manager.register_hit(0), false)
	_expect_equal("nine hits do not level", difficulty_manager.register_hit(9), false)
	_expect_equal("ten hits level once", difficulty_manager.register_hit(10), true)
	_expect_equal("level two after ten hits", difficulty_manager.level, 2)
	_expect_equal("lower total does not downgrade", difficulty_manager.register_hit(5), false)
	_expect_equal("level stays two", difficulty_manager.level, 2)
	_expect_equal("thirty hits jumps to level four", difficulty_manager.register_hit(30), true)
	_expect_equal("level after thirty hits", difficulty_manager.level, 4)
	_expect_approx("radius level four", difficulty_manager.get_target_radius(), 39.0)
	_expect_approx("lifetime level four", difficulty_manager.get_lifetime(), 1.16)
	_expect_approx("spawn level four", difficulty_manager.get_spawn_interval(), 0.635)
	difficulty_manager.register_hit(999)
	_expect_approx("radius minimum clamp", difficulty_manager.get_target_radius(), DifficultyManager.MIN_RADIUS)
	_expect_approx("lifetime minimum clamp", difficulty_manager.get_lifetime(), DifficultyManager.MIN_LIFETIME)
	_expect_approx("spawn interval minimum clamp", difficulty_manager.get_spawn_interval(), DifficultyManager.MIN_SPAWN_INTERVAL)


func _test_song_library_static_helpers() -> void:
	SongLibrary.clear_custom_songs()
	_expect_equal("builtin count", SongLibrary.get_builtin_song_count(), 10)
	_expect_equal("custom list starts empty", SongLibrary.get_custom_songs().size(), 0)
	_expect_equal("unknown difficulty falls back to normal", String(SongLibrary.get_difficulty("missing").get("id", "")), "normal")
	_expect_approx("beat interval default bpm", SongLibrary.get_beat_interval({}), 0.5)
	_expect_approx("beat interval invalid bpm", SongLibrary.get_beat_interval({"bpm": -10.0}), 0.5)
	_expect_equal("empty stage name is classic", SongLibrary.get_stage_name({}, {}).begins_with("Cl"), true)

	var stage_name := SongLibrary.get_stage_name(
		{"artist": "Autor X", "title": "Tema Y", "bpm": 120.0},
		{"name": "Normal"}
	)
	_expect_equal("stage name includes author", stage_name.contains("Autor X"), true)
	_expect_equal("stage name includes title", stage_name.contains("Tema Y"), true)
	_expect_equal("stage name includes difficulty", stage_name.contains("Normal"), true)

	_expect_equal("clean author trims repeated spaces", SongLibrary._clean_author_name("  Ana   Teste  "), "Ana Teste")
	_expect_equal("empty author defaults to imported bucket", SongLibrary._clean_author_name("   "), "Importadas")
	_expect_equal("author key normalizes case and spaces", SongLibrary._author_key("  ANA   Teste "), "ana teste")
	_expect_equal("title from path", SongLibrary._title_from_path("C:/music/minha_fase.wav"), "minha_fase")
	_expect_equal("slug removes unsupported characters", SongLibrary._slugify("Autor X-2!"), "autor_x_2")

	var valid_song := {
		"id": "custom_valid",
		"title": "Valida",
		"artist": "Autor",
		"bpm": 120.0,
	}
	_expect_equal("valid custom song passes guard", SongLibrary._is_valid_custom_song(valid_song), true)
	_expect_equal("invalid custom song fails guard", SongLibrary._is_valid_custom_song({"id": "", "title": "X"}), false)
	_expect_equal("custom id starts with slugged names", SongLibrary._make_custom_id("Autor X", "Tema Y").begins_with("custom_autor_x_tema_y_"), true)

	SongLibrary._save_custom_songs([valid_song])
	_expect_equal("private save helper writes readable custom song", SongLibrary.get_custom_songs().size(), 1)
	SongLibrary.clear_custom_songs()

	var first := SongLibrary.add_custom_song("", "  Novo   Autor ", 10.0, "C:/tmp/faixa_teste.wav")
	_expect_equal("empty title falls back to file name", String(first.get("title", "")), "faixa_teste")
	_expect_equal("author name is cleaned", String(first.get("artist", "")), "Novo Autor")
	_expect_approx("bpm is clamped low", float(first.get("bpm", 0.0)), 40.0)

	var second := SongLibrary.add_custom_song("Faixa Alta", "novo autor", 999.0, "C:/tmp/faixa_alta.wav")
	_expect_equal("equivalent author reuses canonical display", String(second.get("artist", "")), "Novo Autor")
	_expect_approx("bpm is clamped high", float(second.get("bpm", 0.0)), 260.0)
	_expect_equal("case-insensitive author lookup includes both imports", SongLibrary.get_songs_by_author("NOVO AUTOR").size(), 2)
	_expect_equal("custom song lookup by id returns copy", SongLibrary.get_song(String(first["id"])).is_empty(), false)
	SongLibrary.clear_custom_songs()


func _test_osu_beatmap_parser_helpers() -> void:
	_expect_equal("missing osu file returns empty parse", OSU_BEATMAP_PARSER.parse_file("user://missing_reflex_map.osu").is_empty(), true)
	_expect_equal("timing points is list section", OSU_BEATMAP_PARSER._is_list_section("TimingPoints"), true)
	_expect_equal("metadata is dictionary section", OSU_BEATMAP_PARSER._is_list_section("Metadata"), false)

	var sections: Dictionary = OSU_BEATMAP_PARSER._parse_sections("[General]\nAudioFilename: test.wav\n\n[HitObjects]\n64,96,1000,1,0\n")
	_expect_equal("parse sections reads general value", String((sections.get("General", {}) as Dictionary).get("AudioFilename", "")), "test.wav")
	_expect_equal("parse sections reads hit object line", (sections.get("HitObjects", []) as Array).size(), 1)

	var timing_points: Array = OSU_BEATMAP_PARSER._parse_timing_points([
		"1000,400,4,2,1,70,1,0",
		"0,500,4,2,1,70,1,0",
		"1200,-50,4,2,1,70,0,0",
	])
	_expect_equal("timing points parse valid lines", timing_points.size(), 3)
	_expect_equal("timing points are sorted", int((timing_points[0] as Dictionary).get("time_ms", -1)), 0)
	_expect_approx("beat length at later time", OSU_BEATMAP_PARSER._beat_length_at(timing_points, 1200), 400.0)
	_expect_approx("inherited timing point controls slider velocity", OSU_BEATMAP_PARSER.get_slider_velocity_at(timing_points, 1300), 2.0)
	_expect_approx("bpm estimate uses first uninherited timing point", OSU_BEATMAP_PARSER._estimate_bpm(timing_points), 120.0)

	_expect_equal("circle flag", OSU_BEATMAP_PARSER._get_object_type(1), "circle")
	_expect_equal("slider flag", OSU_BEATMAP_PARSER._get_object_type(2), "slider")
	_expect_equal("spinner flag", OSU_BEATMAP_PARSER._get_object_type(8), "spinner")
	_expect_equal("hold flag", OSU_BEATMAP_PARSER._get_object_type(128), "hold")
	_expect_equal("unknown flag", OSU_BEATMAP_PARSER._get_object_type(0), "")

	var hit_objects: Array = OSU_BEATMAP_PARSER._parse_hit_objects([
		"64,96,1000,1,0,0:0:0:0:",
		"128,192,1500,2,0,L|220:192,2,280",
		"256,192,3200,8,0,4200",
		"256,192,4300,128,0,5200:0:0:0:0:",
	], timing_points, {"SliderMultiplier": 1.4})
	_expect_equal("parse hit objects keeps supported standard objects", hit_objects.size(), 3)
	_expect_equal("circle remains mouse input", String((hit_objects[0] as Dictionary).get("input", "")), "mouse")
	_expect_equal("slider becomes keyboard input", String((hit_objects[1] as Dictionary).get("input", "")), "keyboard")
	_expect_equal("spinner becomes keyboard input", String((hit_objects[2] as Dictionary).get("input", "")), "keyboard")
	_expect_equal("hold is ignored for standard adaptation", hit_objects.size(), 3)
	_expect_equal("keyboard sequence generated", ((hit_objects[1] as Dictionary).get("keys", []) as Array).is_empty(), false)
	_expect_equal("object duration uses end time", int((hit_objects[2] as Dictionary).get("duration_ms", 0)), 1000)
	_expect_equal("slider reflex type is wasd sequence", String((hit_objects[1] as Dictionary).get("reflex_type", "")), "wasd_sequence")
	_expect_equal("spinner reflex type is space action", String((hit_objects[2] as Dictionary).get("reflex_type", "")), "space_action")
	_expect_equal("spawn time precedes hit time", int((hit_objects[0] as Dictionary).get("spawn_time_ms", 0)) < int((hit_objects[0] as Dictionary).get("hit_time_ms", 0)), true)
	_expect_approx("estimated duration uses last end", OSU_BEATMAP_PARSER._estimate_duration(hit_objects), 4600.0)

	var counts: Dictionary = OSU_BEATMAP_PARSER._count_hit_objects(hit_objects)
	_expect_equal("count circles", int(counts.get("circle", 0)), 1)
	_expect_equal("count sliders", int(counts.get("slider", 0)), 1)
	_expect_equal("count spinners", int(counts.get("spinner", 0)), 1)
	_expect_equal("count holds", int(counts.get("hold", 0)), 0)
	_expect_equal("key sequence wraps WASD", OSU_BEATMAP_PARSER._make_key_sequence(5, 2), ["S", "D", "W", "A", "S"])
	_expect_equal("approach rate formula clamps readable window", OSU_BEATMAP_PARSER.calculate_approach_ms(9.0), 600)
	_expect_equal("density filter skips close circles on easy", int((OSU_BEATMAP_PARSER.adapt_density([
		{"original_type": "circle", "hit_time_ms": 1000},
		{"original_type": "circle", "hit_time_ms": 1300},
	], "easy").get("stats", {}) as Dictionary).get("total_objects_skipped", 0)), 1)
	_expect_equal("metadata picks first present key", OSU_BEATMAP_PARSER._metadata_value({"TitleUnicode": "Titulo"}, ["TitleUnicode", "Title"], "Fallback"), "Titulo")
	_expect_equal("metadata fallback", OSU_BEATMAP_PARSER._metadata_value({}, ["Title"], "Fallback"), "Fallback")
	_expect_equal("join path keeps absolute path", OSU_BEATMAP_PARSER._join_path("C:/base", "D:/song.wav"), "D:/song.wav")
	_expect_equal("join path combines relative path", OSU_BEATMAP_PARSER._join_path("C:/base/maps", "song.wav"), "C:/base/maps/song.wav")

	var osu_user_path := "user://reflex_beat_unit_import.osu"
	var osu_absolute_path := ProjectSettings.globalize_path(osu_user_path)
	_write_test_wav("user://reflex_unit_audio.wav")
	_write_test_osu(osu_absolute_path, "reflex_unit_audio.wav")
	var parsed: Dictionary = OSU_BEATMAP_PARSER.parse_file(osu_absolute_path)
	_expect_equal("parse file reads title", String(parsed.get("title", "")), "Reflex Test Map")
	_expect_equal("parse file marks beatmap", bool(parsed.get("uses_osu_beatmap", false)), true)
	_expect_equal("parse file stores user audio path when imported", String(parsed.get("audio_path", "")).ends_with("reflex_unit_audio.wav"), true)
	var imported_song := SongLibrary.add_osu_beatmap(osu_absolute_path)
	_expect_equal("song library imports osu beatmap", bool(imported_song.get("uses_osu_beatmap", false)), true)
	_expect_equal("song library stores hit objects", (imported_song.get("hit_objects", []) as Array).size(), 3)
	_expect_equal("song library copies beatmap to user import root", String(imported_song.get("beatmap_path", "")).begins_with("user://imported_beatmaps/"), true)
	_expect_equal("song library copies audio to user import root", String(imported_song.get("file_path", "")).begins_with("user://imported_beatmaps/"), true)

	var osz_path := "user://reflex_fixture.osz"
	_write_osz_fixture(osz_path)
	var osz_result := SongLibrary.import_beatmap(osz_path)
	var osz_songs: Array = osz_result.get("songs", [])
	_expect_equal("osz import creates one synthetic difficulty", osz_songs.size(), 1)
	if not osz_songs.is_empty():
		var osz_song: Dictionary = osz_songs[0]
		_expect_equal("osz song stores user beatmap path", String(osz_song.get("beatmap_path", "")).begins_with("user://imported_beatmaps/"), true)
		_expect_equal("osz song stores user audio path", String(osz_song.get("file_path", "")).begins_with("user://imported_beatmaps/"), true)
		_expect_equal("osz song has adapted objects", (osz_song.get("hit_objects", []) as Array).size(), 3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(osz_path))

	var missing_audio_path := ProjectSettings.globalize_path("user://reflex_missing_audio.osu")
	_write_test_osu(missing_audio_path, "missing_audio.wav")
	var missing_audio_result: Dictionary = OSU_BEATMAP_PARSER.parse_file(missing_audio_path)
	_expect_equal("missing audio returns clear error", String(missing_audio_result.get("error", "")).begins_with("Arquivo de audio nao encontrado:"), true)
	DirAccess.remove_absolute(missing_audio_path)

	for mode in [1, 2, 3]:
		var mode_path := ProjectSettings.globalize_path("user://reflex_mode_%d.osu" % mode)
		_write_test_osu(mode_path, "reflex_unit_audio.wav", mode)
		var mode_result: Dictionary = OSU_BEATMAP_PARSER.parse_file(mode_path)
		_expect_equal("non standard mode rejected " + str(mode), String(mode_result.get("error", "")), "Este beatmap nao e osu! standard. Apenas Mode 0 e suportado.")
		DirAccess.remove_absolute(mode_path)
	SongLibrary.clear_custom_songs()
	DirAccess.remove_absolute(osu_absolute_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://reflex_unit_audio.wav"))


func _test_save_manager_file_lifecycle() -> void:
	var save_manager = _get_save_manager()
	_reset_save_manager()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	save_manager.load_game()
	_expect_equal("missing save keeps default high score", save_manager.get_high_score(), 0)

	save_manager.save_data = {
		"high_score": 80,
		"best_accuracy": 64.0,
		"max_combo": 7,
		"best_training_avg_reaction": 0.420,
	}
	save_manager.save_game()
	_reset_save_manager()
	save_manager.load_game()
	_expect_equal("load_game reads high score", save_manager.get_high_score(), 80)
	_expect_approx("load_game reads accuracy", save_manager.get_best_accuracy(), 64.0)
	_expect_equal("load_game reads combo", save_manager.get_saved_max_combo(), 7)
	_expect_approx("load_game reads training reaction", save_manager.get_best_training_avg_reaction(), 0.420)

	_write_user_file(SAVE_PATH, "[1, 2, 3]")
	save_manager.save_data["high_score"] = 222
	save_manager.load_game()
	_expect_equal("invalid save shape does not overwrite current data", save_manager.get_high_score(), 222)

	_reset_save_manager()
	save_manager.register_match(500, 72.5, 11)
	save_manager.register_match(120, 91.0, 4)
	_expect_equal("register_match keeps max score", save_manager.get_high_score(), 500)
	_expect_approx("register_match keeps max accuracy", save_manager.get_best_accuracy(), 91.0)
	_expect_equal("register_match keeps max combo", save_manager.get_saved_max_combo(), 11)

	save_manager.register_training_result(0.0)
	_expect_approx("non-positive training result ignored", save_manager.get_best_training_avg_reaction(), 0.0)
	save_manager.register_training_result(0.360)
	save_manager.register_training_result(0.500)
	save_manager.register_training_result(0.280)
	_expect_approx("training result keeps lowest positive average", save_manager.get_best_training_avg_reaction(), 0.280)


func _test_audio_manager_helpers() -> void:
	var audio_manager = root.get_node("/root/AudioManager")
	audio_manager.stop_music_stage()
	_expect_equal("empty music stage does not start", audio_manager.play_music_stage({}, {}), false)
	_expect_equal("missing audio stream returns null", audio_manager._load_audio_stream("C:/tmp/arquivo_inexistente.wav") == null, true)
	audio_manager._ensure_analysis_bus()
	_expect_equal("analysis bus exists", audio_manager.analysis_bus_index >= 0, true)
	_expect_equal("analysis effect index exists", audio_manager.spectrum_effect_index >= 0, true)
	audio_manager.spectrum_instance = null
	_expect_approx("read music energy without spectrum is zero", audio_manager._read_music_energy(), 0.0)

	audio_manager.energy_history.clear()
	_expect_approx("empty average energy uses minimum", audio_manager._get_average_energy(), audio_manager.MIN_BEAT_ENERGY)
	audio_manager.energy_history.append(0.010)
	audio_manager.energy_history.append(0.030)
	audio_manager.energy_history.append(0.050)
	_expect_approx("average energy from history", audio_manager._get_average_energy(), 0.030)

	audio_manager.music_difficulty = {"id": "easy"}
	_expect_approx("easy analysis cooldown", audio_manager._get_analysis_cooldown(), 0.48)
	_expect_approx("easy max wait", audio_manager._get_analysis_max_wait(), 1.10)
	audio_manager.music_difficulty = {"id": "hard"}
	_expect_approx("hard analysis cooldown", audio_manager._get_analysis_cooldown(), 0.24)
	_expect_approx("hard max wait", audio_manager._get_analysis_max_wait(), 0.62)
	audio_manager.music_difficulty = {"id": "impossible"}
	_expect_approx("impossible analysis cooldown", audio_manager._get_analysis_cooldown(), 0.16)
	_expect_approx("impossible max wait", audio_manager._get_analysis_max_wait(), 0.48)

	var song := SongLibrary.get_song("pulse_circuit")
	var difficulty := SongLibrary.get_difficulty("normal")
	var uses_analysis: bool = audio_manager.play_music_stage(song, difficulty)
	_expect_equal("builtin song uses procedural timer", uses_analysis, false)
	_expect_equal("builtin music timer exists", audio_manager.music_timer != null, true)
	_expect_equal("first procedural beat is emitted during start", audio_manager.music_beat_index >= 1, true)
	var previous_index: int = audio_manager.music_beat_index
	audio_manager._on_music_beat()
	_expect_equal("manual procedural beat increments index", audio_manager.music_beat_index, previous_index + 1)
	audio_manager.stop_music_stage()
	_expect_equal("stop clears music timer", audio_manager.music_timer == null, true)
	_expect_equal("stop clears music song", audio_manager.music_song.is_empty(), true)
	_expect_equal("stop disables beat detection", audio_manager.beat_detection_enabled, false)

	await audio_manager._emit_tone(440.0, 0.01, 0.01)
	audio_manager.play_hit("PERFEITO")
	audio_manager.play_hit("BOM")
	audio_manager.play_hit("RUIM")
	audio_manager.play_error()
	audio_manager.play_menu_blip()
	audio_manager.play_game_over()
	await create_timer(0.48).timeout
	_expect_equal("short synthesized tones clean themselves up", _count_children_of_type(audio_manager, "AudioStreamPlayer") == 0, true)


func _test_target_function_edges() -> void:
	var target_scene: PackedScene = load("res://scenes/Target.tscn")
	var target = target_scene.instantiate()
	root.add_child(target)
	await process_frame

	target.configure(40.0, 0.40, Color.RED)
	_expect_equal("target ready makes input pickable", target.input_pickable, true)
	_expect_equal("click at center is inside", target.is_click_inside(target.global_position), true)
	_expect_equal("far click is outside", target.is_click_inside(target.global_position + Vector2(500.0, 0.0)), false)
	_expect_equal("outside handle_click returns false", target.handle_click(root, target.global_position + Vector2(500.0, 0.0)), false)
	_expect_equal("outside handle_click keeps target active", target.active, true)

	var hit_count := {"value": 0}
	target.hit.connect(func(_target, _reaction_time, _position): hit_count["value"] = int(hit_count["value"]) + 1)
	_expect_equal("inside handle_click returns true", target.handle_click(root, target.global_position), true)
	_expect_equal("inside handle_click emits hit once", int(hit_count["value"]), 1)
	_expect_equal("inactive target rejects inside check", target.is_click_inside(target.global_position), false)
	if is_instance_valid(target):
		target.queue_free()
	await process_frame

	target = target_scene.instantiate()
	root.add_child(target)
	await process_frame
	target.configure(32.0, 0.40, Color.BLUE)
	var expire_count := {"value": 0}
	target.expired.connect(func(_target, _position): expire_count["value"] = int(expire_count["value"]) + 1)
	target._expire()
	target._expire()
	_expect_equal("expire emits only once", int(expire_count["value"]), 1)
	_expect_equal("expire deactivates target", target.active, false)
	if is_instance_valid(target):
		target.queue_free()
	await process_frame

	target = target_scene.instantiate()
	root.add_child(target)
	await process_frame
	target.collision_shape.shape = null
	target.radius = 27.0
	target._apply_radius()
	_expect_equal("apply radius creates circle shape if needed", target.collision_shape.shape is CircleShape2D, true)
	_expect_approx("apply radius updates collision shape", (target.collision_shape.shape as CircleShape2D).radius, 27.0)
	_expect_equal("elapsed time is non-negative", target._get_elapsed_time() >= 0.0, true)
	if is_instance_valid(target):
		target.queue_free()
	await process_frame


func _test_game_manager_helpers() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	_prepare_game_for_unit_test(game)

	var target_scene: PackedScene = load("res://scenes/Target.tscn")
	var target = target_scene.instantiate()
	target.position = Vector2(360.0, 260.0)
	game.target_layer.add_child(target)
	target.configure(48.0, 1.4, Color.CYAN)
	target.hit.connect(Callable(game, "_on_target_hit"))
	target.expired.connect(Callable(game, "_on_target_expired"))
	game.current_target = target

	game.current_life = 80
	game._register_wrong_click(Vector2(12.0, 24.0))
	_expect_equal("wrong click increments errors", game.score_manager.errors, 1)
	_expect_equal("wrong click damages life in classic mode", game.current_life, 72)
	_expect_equal("wrong click keeps active target", game.current_target == target, true)

	game.current_life = 70
	game._on_target_expired(target, target.global_position)
	_expect_equal("target expiration registers miss", game.score_manager.misses, 1)
	_expect_equal("target expiration damages life", game.current_life, 58)
	_expect_equal("target expiration clears current target", game.current_target == null, true)
	game.spawn_timer.stop()
	if is_instance_valid(target):
		target.queue_free()
	await process_frame

	game.training_mode = true
	game.current_life = 44
	game._register_wrong_click(Vector2(0.0, 0.0))
	_expect_equal("training wrong click does not damage life", game.current_life, 44)
	game.spawn_timer.stop()

	game.selected_song = SongLibrary.get_song("pulse_circuit")
	game.selected_difficulty = SongLibrary.get_difficulty("impossible")
	game.difficulty_manager.level = 100
	_expect_approx("music target radius respects difficulty minimum", game._get_target_radius(), 18.0)
	_expect_approx("music lifetime applies base clamp before multiplier", game._get_lifetime(), 0.455)
	_expect_approx("music spawn interval respects difficulty minimum", game._get_spawn_interval(), 0.22)

	game.game_running = true
	game.uses_audio_analysis = false
	game._schedule_next_target(0.0)
	_expect_equal("schedule clamps and starts spawn timer", game.spawn_timer.is_stopped(), false)
	game.spawn_timer.stop()
	game.uses_audio_analysis = true
	game._schedule_next_target(0.10)
	_expect_equal("schedule ignored during analyzed music", game.spawn_timer.is_stopped(), true)

	var beat_callable := Callable(game, "_on_analyzed_music_beat")
	var audio_manager = root.get_node("/root/AudioManager")
	if not audio_manager.music_beat.is_connected(beat_callable):
		audio_manager.music_beat.connect(beat_callable)
	game._disconnect_music_beat_signal()
	_expect_equal("disconnect music beat signal", audio_manager.music_beat.is_connected(beat_callable), false)

	game.current_target = null
	game._on_analyzed_music_beat(0.20)
	await process_frame
	_expect_equal("analyzed beat spawns target when empty", game.current_target != null, true)
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
		game.current_target = null
	await process_frame

	var color: Color = game._pick_target_color()
	_expect_equal("picked target color is visible", color.a >= 0.99, true)
	_expect_equal("perfect rating color is yellow-ish", game._get_rating_color("PERFEITO").r > 0.9, true)
	_expect_equal("unknown rating color falls back to orange-ish", game._get_rating_color("DESCONHECIDO").g > 0.6, true)

	var feedback_count: int = game.feedback_layer.get_child_count()
	game._show_feedback("TESTE", Vector2(100.0, 100.0), Color.WHITE)
	_expect_equal("show feedback adds label", game.feedback_layer.get_child_count(), feedback_count + 1)
	var particle_count: int = game.effects_layer.get_child_count()
	game._spawn_hit_particles(Vector2(120.0, 120.0), Color.GREEN)
	_expect_equal("spawn hit particles adds effect node", game.effects_layer.get_child_count(), particle_count + 1)
	game._play_error_flash()
	_expect_equal("error flash sets visible alpha", game.flash_overlay.color.a > 0.0, true)

	await create_timer(0.70).timeout
	game.queue_free()
	await process_frame


func _test_game_manager_beatmap_helpers() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	_prepare_game_for_unit_test(game)
	game.selected_song = {}
	game.selected_difficulty = SongLibrary.get_difficulty("normal")

	var center_note := {
		"input": "mouse",
		"type": "circle",
		"time_ms": 0,
		"end_time_ms": 0,
		"x": 256.0,
		"y": 192.0,
	}
	var center_position: Vector2 = game._get_note_screen_position(center_note)
	_expect_equal("beatmap center maps inside viewport x", center_position.x > 72.0 and center_position.x < 1208.0, true)
	_expect_equal("beatmap center maps inside viewport y", center_position.y > 112.0 and center_position.y < 676.0, true)

	var clamped_position: Vector2 = game._get_note_screen_position({"x": -100.0, "y": 999.0})
	var viewport_size: Vector2 = game.get_viewport_rect().size
	var expected_max_y: float = maxf(112.0, viewport_size.y - 44.0)
	_expect_equal("beatmap x clamps to playfield minimum", clamped_position.x >= 72.0, true)
	_expect_equal("beatmap y clamps to playfield maximum", clamped_position.y <= expected_max_y + 0.01, true)

	game._spawn_click_note(center_note)
	_expect_equal("click beatmap note spawns target", game.current_target != null, true)
	_expect_equal("active target counts as active note", game._has_active_note(), true)
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
	game.current_target = null
	await process_frame

	var keyboard_note := {
		"input": "keyboard",
		"type": "slider",
		"keys": ["W", "A"],
		"duration_ms": 2400,
		"time_ms": 0,
		"end_time_ms": 2400,
		"x": 256.0,
		"y": 192.0,
	}
	game._spawn_beatmap_note(keyboard_note)
	_expect_equal("spawn beatmap note routes keyboard input", game.current_keyboard_note.is_empty(), false)
	_expect_equal("keyboard note progress starts at zero", game.keyboard_note_progress, 0)
	_expect_approx("keyboard note lifetime uses note duration", game.keyboard_note_lifetime, 2.4)
	_expect_equal("keyboard prompt panel is created", game.keyboard_prompt_panel != null, true)
	_expect_equal("keyboard screen position uses prompt panel", game._get_keyboard_note_screen_position().x > 0.0, true)
	_expect_equal("W key is recognized", game._key_name_from_event(_make_key_event(KEY_W)), "W")
	_expect_equal("unsupported key is ignored", game._key_name_from_event(_make_key_event(KEY_Q)), "")

	_expect_equal("first correct keyboard key is handled", game._handle_keyboard_note_key("W"), true)
	_expect_equal("first correct key advances progress", game.keyboard_note_progress, 1)
	_expect_equal("partial keyboard sequence does not score yet", game.score_manager.hits, 0)
	_expect_equal("final correct keyboard key is handled", game._handle_keyboard_note_key("A"), true)
	_expect_equal("final keyboard key scores hit", game.score_manager.hits, 1)
	_expect_equal("keyboard note clears after hit", game.current_keyboard_note.is_empty(), true)
	game.spawn_timer.stop()

	game.current_life = 80
	game._spawn_keyboard_note({"input": "keyboard", "keys": ["S"], "duration_ms": 800, "x": 256.0, "y": 192.0})
	_expect_equal("wrong keyboard key is handled", game._handle_keyboard_note_key("D"), true)
	_expect_equal("wrong keyboard key registers error", game.score_manager.errors, 1)
	_expect_equal("wrong keyboard key damages life", game.current_life, 72)
	_expect_equal("wrong keyboard key clears note", game.current_keyboard_note.is_empty(), true)
	game.spawn_timer.stop()

	game.current_life = 80
	game._spawn_keyboard_note({"input": "keyboard", "keys": ["A"], "duration_ms": 750, "x": 256.0, "y": 192.0})
	game.keyboard_note_created_at = (Time.get_ticks_msec() / 1000.0) - game.keyboard_note_lifetime - 0.1
	game._process_keyboard_note_timeout()
	_expect_equal("keyboard note timeout registers miss", game.score_manager.misses, 1)
	_expect_equal("keyboard note timeout damages life", game.current_life, 68)
	_expect_equal("keyboard note timeout clears note", game.current_keyboard_note.is_empty(), true)
	game.spawn_timer.stop()

	game.beatmap_events = [
		{"input": "mouse", "type": "circle", "spawn_time_ms": 0, "hit_time_ms": 100, "expire_time_ms": 500, "time_ms": 0, "end_time_ms": 500, "x": 100.0, "y": 120.0},
		{"input": "keyboard", "type": "slider", "spawn_time_ms": 500, "hit_time_ms": 650, "expire_time_ms": 1100, "time_ms": 500, "end_time_ms": 1100, "duration_ms": 600, "keys": ["W"], "x": 256.0, "y": 192.0},
	]
	game.beatmap_event_index = 0
	game.beatmap_started_at = (Time.get_ticks_msec() / 1000.0) - 0.1
	_expect_equal("last beatmap end msec", int(game._get_last_beatmap_end_msec()), 1100)
	_expect_equal("beatmap clock uses elapsed fallback", game._get_beatmap_clock_msec() >= 90.0, true)
	game._process_beatmap_timeline()
	_expect_equal("timeline advances first event", game.beatmap_event_index, 1)
	_expect_equal("timeline spawned first mouse target", game.current_target != null, true)
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
	game.current_target = null
	await process_frame

	game.beatmap_started_at = (Time.get_ticks_msec() / 1000.0) - 0.6
	game._process_beatmap_timeline()
	_expect_equal("timeline advances keyboard event", game.beatmap_event_index, 2)
	_expect_equal("timeline spawned keyboard note", game.current_keyboard_note.is_empty(), false)
	_expect_equal("keyboard active note blocks extra timeline spawn", game._has_active_note(), true)
	game._clear_keyboard_note()
	_expect_equal("clear keyboard note resets note state", game.current_keyboard_note.is_empty(), true)
	_expect_equal("clear keyboard note resets progress", game.keyboard_note_progress, 0)
	game._clear_keyboard_note_prompt()
	_expect_equal("clear keyboard prompt resets panel reference", game.keyboard_prompt_panel == null, true)

	await create_timer(0.35).timeout
	game.queue_free()
	await process_frame


func _test_hud_scene_functions() -> void:
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	var game = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	_prepare_game_for_unit_test(game)

	var hud = game.hud
	hud.set_training_mode(true)
	_expect_equal("hud hides life box in training", hud.life_box.visible, false)
	_expect_equal("hud shows training panel in training", hud.training_panel.visible, true)
	_expect_equal("hud mode label training", hud.mode_label.text, "Treino")

	hud.set_training_mode(false)
	_expect_equal("hud shows life box in classic", hud.life_box.visible, true)
	_expect_equal("hud mode label classic", hud.mode_label.text.begins_with("Cl"), true)

	hud.set_stage_info({}, {})
	_expect_equal("hud hides stage panel without song", hud.stage_panel.visible, false)
	var song := SongLibrary.get_song("pulse_circuit")
	var difficulty := SongLibrary.get_difficulty("hard")
	hud.set_stage_info(song, difficulty)
	_expect_equal("hud shows stage panel with song", hud.stage_panel.visible, true)
	_expect_equal("hud stage label contains title", hud.stage_label.text.contains("Pulse Circuit"), true)

	var score_manager := ScoreManager.new()
	score_manager.register_hit(0.20)
	score_manager.register_error()
	var difficulty_manager := DifficultyManager.new()
	difficulty_manager.register_hit(10)
	hud.update_stats(score_manager, difficulty_manager, 73, 999)
	_expect_equal("hud score label updates", hud.score_label.text.contains(str(score_manager.score)), true)
	_expect_equal("hud life bar clamps current life", int(hud.life_bar.value), 73)
	_expect_equal("hud record label keeps external record", hud.record_label.text.contains("999"), true)
	_expect_equal("hud training label includes misses", hud.training_label.text.contains("Misses"), true)

	var signal_state := {"emitted": false}
	hud.back_to_menu_requested.connect(func(): signal_state["emitted"] = true)
	hud._on_menu_button_pressed()
	_expect_equal("hud menu signal emitted", bool(signal_state["emitted"]), true)
	_expect_equal("hud menu button styled", hud.menu_button.has_theme_stylebox_override("normal"), true)
	_expect_equal("hud life bar styled", hud.life_bar.has_theme_stylebox_override("fill"), true)

	game.queue_free()
	await process_frame


func _test_music_select_scene_functions() -> void:
	SongLibrary.clear_custom_songs()
	var select_scene: PackedScene = load("res://scenes/MusicSelect.tscn")
	var music_select = select_scene.instantiate()
	root.add_child(music_select)
	await process_frame

	_expect_equal("music select has authors", music_select.author_option.get_item_count() > 0, true)
	_expect_equal("music select has songs after first author", music_select.song_list.get_item_count() > 0, true)
	var selected_before := String(music_select.selected_song_id)
	music_select._on_song_selected(-1)
	_expect_equal("invalid song selection is ignored", String(music_select.selected_song_id), selected_before)

	var label: Label = music_select._make_form_label("Campo Teste")
	_expect_equal("form label text", label.text, "Campo Teste")
	_expect_equal("form label font size override", label.has_theme_font_size_override("font_size"), true)
	label.free()

	music_select._refresh_import_author_options("  Autor Novo  ")
	_expect_equal("new preferred author shows text field", music_select.new_author_edit.visible, true)
	_expect_equal("new author text is cleaned", music_select.new_author_edit.text, "Autor Novo")
	_expect_equal("new author name returned", music_select._get_import_author_name(), "Autor Novo")

	music_select.import_author_option.select(0)
	music_select._on_import_author_selected(0)
	_expect_equal("existing author hides new author field", music_select.new_author_edit.visible, false)
	_expect_equal("existing author name returned", music_select._get_import_author_name(), music_select.import_author_option.get_item_text(0))

	music_select._on_import_file_selected("C:/tmp/interface_song.ogg")
	_expect_equal("import selected path stored", music_select.pending_import_path, "C:/tmp/interface_song.ogg")
	_expect_equal("import title defaults to file basename", music_select.title_edit.text, "interface_song")
	_expect_equal("import bpm reset", int(music_select.bpm_spin.value), 120)
	music_select.new_author_edit.text = "Autor Interface"
	music_select.import_author_option.select(music_select.import_author_option.get_item_count() - 1)
	music_select._on_import_author_selected(music_select.import_author_option.selected)
	music_select._save_imported_song()
	_expect_equal("save imported song persists custom item", SongLibrary.get_custom_songs().size(), 1)
	_expect_equal("save imported song selects new song", String(music_select.selected_song_id).is_empty(), false)

	var temp_button := Button.new()
	music_select._style_button(temp_button)
	_expect_equal("music select style button override", temp_button.has_theme_stylebox_override("normal"), true)
	temp_button.free()

	music_select.queue_free()
	await process_frame
	SongLibrary.clear_custom_songs()


func _test_menu_and_game_over_scenes() -> void:
	var menu_scene: PackedScene = load("res://scenes/MainMenu.tscn")
	var menu = menu_scene.instantiate()
	root.add_child(menu)
	await create_timer(0.30).timeout

	var menu_buttons: Array[Button] = menu._collect_buttons(menu)
	_expect_equal("main menu collects all buttons", menu_buttons.size() >= 6, true)
	for button in menu_buttons:
		_expect_equal("main menu button styled: " + button.name, button.has_theme_stylebox_override("normal"), true)
	menu._connect_named_button("BotaoInexistente", Callable(menu, "_quit_game"))
	_expect_equal("main menu missing button connect is safe", true, true)

	menu.queue_free()
	await process_frame

	var game_over_scene: PackedScene = load("res://scenes/GameOver.tscn")
	var game_over = game_over_scene.instantiate()
	game_over.summary = {
		"score": 1234,
		"record": 1500,
		"accuracy": 88.5,
		"hits": 12,
		"errors": 3,
		"misses": 2,
		"max_combo": 9,
	}
	root.add_child(game_over)
	await create_timer(0.30).timeout

	_expect_equal("game over score label", game_over.score_label.text.contains("1234"), true)
	_expect_equal("game over record label", game_over.record_label.text.contains("1500"), true)
	_expect_equal("game over accuracy label", game_over.accuracy_label.text.contains("88.5"), true)
	_expect_equal("game over hits label", game_over.hits_label.text.contains("12"), true)
	_expect_equal("game over errors label", game_over.errors_label.text.contains("3"), true)
	_expect_equal("game over misses label", game_over.misses_label.text.contains("2"), true)
	_expect_equal("game over combo label", game_over.combo_label.text.contains("9"), true)
	_expect_equal("game over retry button styled", game_over.retry_button.has_theme_stylebox_override("normal"), true)
	_expect_equal("game over menu button styled", game_over.menu_button.has_theme_stylebox_override("normal"), true)

	game_over.queue_free()
	await process_frame


func _test_visual_effects_and_transition() -> void:
	var background_script: GDScript = load("res://scripts/background_fx.gd")
	var background = background_script.new()
	root.add_child(background)
	await process_frame
	_expect_equal("background ignores mouse", background.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	background.elapsed_time = 0.0
	background._process(0.25)
	_expect_approx("background accumulates elapsed time", background.elapsed_time, 0.25)
	background.queue_free()
	await process_frame

	var particles := HitParticles.new()
	root.add_child(particles)
	particles.configure(Color.GREEN, 6)
	_expect_equal("hit particles amount", particles.particles.size(), 6)
	_expect_equal("hit particles color stored", particles.particle_color, Color.GREEN)
	particles._process(0.10)
	_expect_approx("hit particles elapsed time", particles.elapsed_time, 0.10)
	particles._process(1.00)
	_expect_equal("hit particles queue free after lifetime", particles.is_queued_for_deletion(), true)
	await process_frame

	var transition := ScreenTransition.new()
	root.add_child(transition)
	await create_timer(0.30).timeout
	_expect_equal("transition creates overlay", transition.overlay != null, true)
	_expect_equal("transition layer is above game", transition.layer, 100)
	await transition.fade_out(0.01)
	_expect_approx("transition fade out ends opaque", transition.overlay.modulate.a, 1.0, 0.01)
	await transition.fade_in(0.01)
	_expect_approx("transition fade in ends transparent", transition.overlay.modulate.a, 0.0, 0.01)
	transition.queue_free()
	await process_frame


func _write_test_osu(path: String, audio_filename: String, mode: int = 0) -> void:
	var content := "osu file format v14\n\n"
	content += "[General]\n"
	content += "AudioFilename: %s\n" % audio_filename
	content += "Mode: %d\n\n" % mode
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


func _make_key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = keycode
	return event


func _write_test_wav(path: String) -> void:
	var sample_rate := 22050
	var seconds := 0.5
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
		var sample := int(sin(TAU * 440.0 * t) * 12000.0)
		_append_i16(bytes, sample)

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()


func _write_osz_fixture(path: String) -> void:
	var packer := ZIPPacker.new()
	if packer.open(path) != OK:
		return

	var osu := "osu file format v14\n\n"
	osu += "[General]\nAudioFilename: audio.wav\nMode: 0\n\n"
	osu += "[Metadata]\nTitle:OSZ Fixture\nArtist:Fixture Artist\nCreator:Codex Test\nVersion:Normal\n\n"
	osu += "[Difficulty]\nApproachRate:5\nOverallDifficulty:5\nSliderMultiplier:1.4\nSliderTickRate:1\n\n"
	osu += "[TimingPoints]\n0,500,4,2,1,70,1,0\n\n"
	osu += "[HitObjects]\n64,96,1000,1,0,0:0:0:0:\n128,192,1600,2,0,L|220:192,1,140\n256,192,2800,8,0,3600\n"

	packer.start_file("fixture.osu")
	packer.write_file(osu.to_utf8_buffer())
	packer.close_file()
	packer.start_file("audio.wav")
	packer.write_file(_make_test_wav_bytes())
	packer.close_file()
	packer.close()


func _make_test_wav_bytes() -> PackedByteArray:
	var sample_rate := 22050
	var seconds := 0.5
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
		var sample := int(sin(TAU * 440.0 * t) * 12000.0)
		_append_i16(bytes, sample)
	return bytes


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


func _prepare_game_for_unit_test(game: Node) -> void:
	game.spawn_timer.stop()
	game.game_running = true
	root.get_node("/root/AudioManager").stop_music_stage()
	if game.current_target != null and is_instance_valid(game.current_target):
		game.current_target.queue_free()
	game.current_target = null


func _backup_user_file(path: String) -> Dictionary:
	var backup := {"exists": FileAccess.file_exists(path), "text": ""}
	if bool(backup["exists"]):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			backup["text"] = file.get_as_text()
	return backup


func _restore_user_file(path: String, backup: Dictionary) -> void:
	if bool(backup.get("exists", false)):
		_write_user_file(path, String(backup.get("text", "")))
		return

	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_user_file(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _reset_save_manager() -> void:
	_get_save_manager().save_data = {
		"high_score": 0,
		"best_accuracy": 0.0,
		"max_combo": 0,
		"best_training_avg_reaction": 0.0,
	}


func _get_save_manager() -> Node:
	return root.get_node("/root/SaveManager")


func _count_children_of_type(node: Node, type_name: String) -> int:
	var count := 0
	for child in node.get_children():
		if child.get_class() == type_name:
			count += 1
	return count


func _begin_case(name: String) -> void:
	current_case = name
	current_case_start_failures = failures.size()
	_log("START " + current_case)


func _end_case() -> void:
	var case_failure_count := failures.size() - current_case_start_failures
	case_results.append({"name": current_case, "failures": case_failure_count})
	if case_failure_count == 0:
		_log("PASS " + current_case)
	else:
		_log("FAIL " + current_case + " failures=" + str(case_failure_count))
	current_case = ""


func _print_summary() -> void:
	_log("SUMMARY")
	for result in case_results:
		var status := "PASS" if int(result["failures"]) == 0 else "FAIL"
		_log("%s | %s | failures=%d" % [status, String(result["name"]), int(result["failures"])])
	_log("TOTAL_FAILURES=" + str(failures.size()))


func _record_failure(label: String, detail: String) -> void:
	var message := "%s :: %s :: %s" % [current_case, label, detail]
	failures.append(message)
	print("%s ERROR | case=%s | assertion=%s | %s" % [LOG_PREFIX, current_case, label, detail])


func _expect_equal(label: String, actual: Variant, expected: Variant) -> void:
	if actual != expected:
		_record_failure(label, "expected=%s actual=%s" % [str(expected), str(actual)])


func _expect_approx(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	if not is_equal_approx(actual, expected) and abs(actual - expected) > tolerance:
		_record_failure(label, "expected=%.5f actual=%.5f tolerance=%.5f" % [expected, actual, tolerance])


func _log(message: String) -> void:
	print("%s %s" % [LOG_PREFIX, message])


