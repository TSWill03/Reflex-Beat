extends RefCounted
class_name SongLibrary

const CUSTOM_SAVE_PATH := "user://custom_songs.json"
const IMPORT_ROOT := "user://imported_beatmaps"
const OSU_BEATMAP_PARSER := preload("res://scripts/osu_beatmap_parser.gd")

const DIFFICULTIES := [
	{
		"id": "easy",
		"name": "Fácil",
		"spawn_beats": 2.0,
		"radius_multiplier": 1.20,
		"lifetime_multiplier": 1.35,
		"min_spawn_interval": 0.55,
		"min_radius": 32.0,
		"min_lifetime": 0.95,
	},
	{
		"id": "normal",
		"name": "Normal",
		"spawn_beats": 1.5,
		"radius_multiplier": 1.00,
		"lifetime_multiplier": 1.05,
		"min_spawn_interval": 0.42,
		"min_radius": 26.0,
		"min_lifetime": 0.72,
	},
	{
		"id": "hard",
		"name": "Difícil",
		"spawn_beats": 1.0,
		"radius_multiplier": 0.86,
		"lifetime_multiplier": 0.86,
		"min_spawn_interval": 0.30,
		"min_radius": 22.0,
		"min_lifetime": 0.56,
	},
	{
		"id": "impossible",
		"name": "Impossível",
		"spawn_beats": 0.75,
		"radius_multiplier": 0.72,
		"lifetime_multiplier": 0.70,
		"min_spawn_interval": 0.22,
		"min_radius": 18.0,
		"min_lifetime": 0.42,
	},
]

const SONGS := [
	{
		"id": "pulse_circuit",
		"title": "Pulse Circuit",
		"artist": "Astra Loop",
		"bpm": 118.0,
		"root_hz": 220.0,
		"scale": [0, 3, 5, 7, 10, 12],
		"accent_every": 4,
		"duration": 90.0,
	},
	{
		"id": "skyline_steps",
		"title": "Skyline Steps",
		"artist": "Astra Loop",
		"bpm": 132.0,
		"root_hz": 246.94,
		"scale": [0, 2, 4, 7, 9, 12],
		"accent_every": 4,
		"duration": 92.0,
	},
	{
		"id": "blue_runner",
		"title": "Blue Runner",
		"artist": "Neon Vale",
		"bpm": 144.0,
		"root_hz": 196.0,
		"scale": [0, 2, 3, 7, 10, 12],
		"accent_every": 3,
		"duration": 88.0,
	},
	{
		"id": "glass_arcade",
		"title": "Glass Arcade",
		"artist": "Neon Vale",
		"bpm": 126.0,
		"root_hz": 261.63,
		"scale": [0, 4, 5, 7, 11, 12],
		"accent_every": 4,
		"duration": 86.0,
	},
	{
		"id": "orbit_rush",
		"title": "Orbit Rush",
		"artist": "Pixel Dusk",
		"bpm": 156.0,
		"root_hz": 174.61,
		"scale": [0, 3, 7, 8, 10, 12],
		"accent_every": 4,
		"duration": 94.0,
	},
	{
		"id": "signal_bloom",
		"title": "Signal Bloom",
		"artist": "Pixel Dusk",
		"bpm": 102.0,
		"root_hz": 293.66,
		"scale": [0, 2, 5, 7, 9, 12],
		"accent_every": 5,
		"duration": 84.0,
	},
	{
		"id": "chrome_drift",
		"title": "Chrome Drift",
		"artist": "Luma Forge",
		"bpm": 138.0,
		"root_hz": 207.65,
		"scale": [0, 2, 3, 5, 7, 10, 12],
		"accent_every": 4,
		"duration": 96.0,
	},
	{
		"id": "solar_bits",
		"title": "Solar Bits",
		"artist": "Luma Forge",
		"bpm": 112.0,
		"root_hz": 233.08,
		"scale": [0, 4, 7, 9, 11, 12],
		"accent_every": 4,
		"duration": 82.0,
	},
	{
		"id": "noite_vetorial",
		"title": "Noite Vetorial",
		"artist": "Vertice Zero",
		"bpm": 150.0,
		"root_hz": 185.0,
		"scale": [0, 3, 5, 6, 10, 12],
		"accent_every": 3,
		"duration": 90.0,
	},
	{
		"id": "cubo_fantasma",
		"title": "Cubo Fantasma",
		"artist": "Vertice Zero",
		"bpm": 170.0,
		"root_hz": 164.81,
		"scale": [0, 2, 3, 7, 8, 12],
		"accent_every": 4,
		"duration": 98.0,
	},
]


static func get_songs() -> Array:
	var songs := SONGS.duplicate(true)
	songs.append_array(get_custom_songs())
	return songs


static func get_difficulties() -> Array:
	return DIFFICULTIES.duplicate(true)


static func get_authors() -> Array[String]:
	var authors: Array[String] = []
	for song in get_songs():
		var artist := String(song["artist"])
		if not authors.has(artist):
			authors.append(artist)
	authors.sort()
	return authors


static func get_songs_by_author(author: String) -> Array:
	var results: Array = []
	var author_key := _author_key(author)
	for song in get_songs():
		if _author_key(String(song["artist"])) == author_key:
			results.append(song.duplicate(true))
	return results


static func get_song(song_id: String) -> Dictionary:
	for song in get_songs():
		if String(song["id"]) == song_id:
			return song.duplicate(true)
	return {}


static func get_builtin_song_count() -> int:
	return SONGS.size()


static func get_custom_songs() -> Array:
	if not FileAccess.file_exists(CUSTOM_SAVE_PATH):
		return []

	var file := FileAccess.open(CUSTOM_SAVE_PATH, FileAccess.READ)
	if file == null:
		return []

	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		return []

	var songs: Array = []
	for item in parsed:
		if typeof(item) == TYPE_DICTIONARY and _is_valid_custom_song(item):
			var song := (item as Dictionary).duplicate(true)
			song["custom"] = true
			songs.append(song)
	return songs


static func add_custom_song(title: String, artist: String, bpm: float, file_path: String) -> Dictionary:
	var clean_title := title.strip_edges()
	var clean_artist := resolve_author_name(artist)
	var clean_path := file_path.strip_edges()

	if clean_title.is_empty():
		clean_title = _title_from_path(clean_path)

	var safe_bpm := clampf(bpm, 40.0, 260.0)
	var song := {
		"id": _make_custom_id(clean_artist, clean_title),
		"title": clean_title,
		"artist": clean_artist,
		"bpm": safe_bpm,
		"root_hz": 220.0,
		"scale": [0, 2, 4, 7, 9, 12],
		"accent_every": 4,
		"duration": 0.0,
		"file_path": clean_path,
		"custom": true,
	}

	var songs := get_custom_songs()
	songs.append(song)
	_save_custom_songs(songs)
	return song.duplicate(true)


static func add_osu_beatmap(osu_path: String) -> Dictionary:
	var result := import_osu_beatmap(osu_path)
	var songs: Array = result.get("songs", [])
	if songs.is_empty():
		return {"error": String(result.get("error", "Nao foi possivel importar este beatmap .osu."))}
	return (songs[0] as Dictionary).duplicate(true)


static func import_beatmap(path: String) -> Dictionary:
	match path.get_extension().to_lower():
		"osu":
			return import_osu_beatmap(path)
		"osz":
			return import_osz_package(path)
		_:
			return {"songs": [], "error": "Formato nao suportado para beatmap: " + path.get_extension()}


static func import_osu_beatmap(osu_path: String) -> Dictionary:
	var prepared := _prepare_single_osu_import(osu_path)
	if not String(prepared.get("error", "")).is_empty():
		return {"songs": [], "error": String(prepared["error"])}
	return _register_prepared_osu(String(prepared.get("osu_path", "")), String(prepared.get("audio_path", "")))


static func import_osz_package(osz_path: String) -> Dictionary:
	var package_dir := _make_import_dir(osz_path.get_file().get_basename())
	var extract_result := _extract_osz(osz_path, package_dir)
	if not String(extract_result.get("error", "")).is_empty():
		return {"songs": [], "error": String(extract_result["error"])}

	var osu_files := _find_files_with_extension(package_dir, "osu")
	if osu_files.is_empty():
		return {"songs": [], "error": "Nenhum arquivo .osu encontrado dentro do .osz."}

	var imported_songs := []
	var warnings: Array[String] = []
	var first_error := ""
	for osu_file in osu_files:
		var audio_lookup := _find_osu_audio_path(osu_file)
		if not String(audio_lookup.get("error", "")).is_empty():
			if first_error.is_empty():
				first_error = String(audio_lookup["error"])
			warnings.append(String(audio_lookup["error"]))
			continue

		var result := _register_prepared_osu(osu_file, String(audio_lookup.get("audio_path", "")))
		imported_songs.append_array(result.get("songs", []) as Array)
		if not String(result.get("error", "")).is_empty():
			if first_error.is_empty():
				first_error = String(result["error"])
			warnings.append(String(result["error"]))
		warnings.append_array(result.get("warnings", []) as Array)

	if imported_songs.is_empty():
		return {"songs": [], "error": first_error if not first_error.is_empty() else "Nenhuma dificuldade valida encontrada no .osz.", "warnings": warnings}

	return {"songs": imported_songs, "warnings": warnings, "import_dir": package_dir}


static func _prepare_single_osu_import(osu_path: String) -> Dictionary:
	var audio_lookup := _find_osu_audio_path(osu_path)
	if not String(audio_lookup.get("error", "")).is_empty():
		return audio_lookup

	var import_dir := _make_import_dir(osu_path.get_file().get_basename())
	var copied_osu := _copy_file_to_dir(osu_path, import_dir)
	if copied_osu.is_empty():
		return {"error": "Nao foi possivel copiar o beatmap para user://."}

	var copied_audio := _copy_file_to_dir(String(audio_lookup.get("audio_path", "")), import_dir)
	if copied_audio.is_empty():
		return {"error": "Nao foi possivel copiar o audio para user://."}

	return {"osu_path": copied_osu, "audio_path": copied_audio, "import_dir": import_dir}


static func _find_osu_audio_path(osu_path: String) -> Dictionary:
	var file := FileAccess.open(osu_path, FileAccess.READ)
	if file == null:
		return {"error": "Nao foi possivel abrir o beatmap: " + osu_path}

	var sections: Dictionary = OSU_BEATMAP_PARSER._parse_sections(file.get_as_text())
	var general: Dictionary = sections.get("General", {})
	var mode := int(float(String(general.get("Mode", "0"))))
	if mode != 0:
		return {"error": "Este beatmap nao e osu! standard. Apenas Mode 0 e suportado."}

	var audio_filename := String(general.get("AudioFilename", "")).strip_edges()
	var audio_path := OSU_BEATMAP_PARSER._join_path(osu_path.get_base_dir(), audio_filename)
	if audio_filename.is_empty() or not FileAccess.file_exists(audio_path):
		return {"error": "Arquivo de audio nao encontrado: " + audio_path}

	return {"audio_path": audio_path, "audio_filename": audio_filename}


static func _make_import_dir(seed: String) -> String:
	var clean_seed := _slugify(seed)
	var base := "%s/%s_%d_%d" % [
		IMPORT_ROOT,
		clean_seed,
		Time.get_unix_time_from_system(),
		Time.get_ticks_msec() % 100000,
	]
	var absolute := ProjectSettings.globalize_path(base)
	DirAccess.make_dir_recursive_absolute(absolute)
	return base


static func _copy_file_to_dir(source_path: String, target_dir: String) -> String:
	if source_path.strip_edges().is_empty() or not FileAccess.file_exists(source_path):
		return ""

	var target_path := _unique_path(target_dir + "/" + source_path.get_file())
	var source := FileAccess.open(source_path, FileAccess.READ)
	if source == null:
		return ""

	var target := FileAccess.open(target_path, FileAccess.WRITE)
	if target == null:
		return ""

	target.store_buffer(source.get_buffer(source.get_length()))
	source.close()
	target.close()
	return target_path


static func _extract_osz(osz_path: String, target_dir: String) -> Dictionary:
	var reader := ZIPReader.new()
	var err := reader.open(osz_path)
	if err != OK:
		return {"error": "Nao foi possivel abrir o pacote .osz."}

	for file_path in reader.get_files():
		var clean_path := String(file_path).replace("\\", "/")
		if clean_path.ends_with("/") or clean_path.contains("../") or clean_path.begins_with("/"):
			continue

		var target_path := target_dir + "/" + clean_path
		var target_parent := ProjectSettings.globalize_path(target_path.get_base_dir())
		DirAccess.make_dir_recursive_absolute(target_parent)
		var output := FileAccess.open(target_path, FileAccess.WRITE)
		if output == null:
			continue
		output.store_buffer(reader.read_file(file_path))
		output.close()

	reader.close()
	return {"import_dir": target_dir}


static func _find_files_with_extension(root_dir: String, extension: String) -> Array:
	var results := []
	_collect_files_with_extension(root_dir, extension.to_lower(), results)
	results.sort()
	return results


static func _collect_files_with_extension(dir_path: String, extension: String, results: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return

	dir.list_dir_begin()
	while true:
		var item := dir.get_next()
		if item.is_empty():
			break
		if item == "." or item == "..":
			continue

		var child_path := dir_path + "/" + item
		if dir.current_is_dir():
			_collect_files_with_extension(child_path, extension, results)
		elif item.get_extension().to_lower() == extension:
			results.append(child_path)
	dir.list_dir_end()


static func _unique_path(path: String) -> String:
	if not FileAccess.file_exists(path):
		return path

	var base := path.get_base_dir() + "/" + path.get_file().get_basename()
	var ext := path.get_extension()
	for i in range(1, 999):
		var candidate := "%s_%d.%s" % [base, i, ext]
		if not FileAccess.file_exists(candidate):
			return candidate
	return "%s_%d.%s" % [base, Time.get_ticks_msec(), ext]


static func _register_prepared_osu(osu_path: String, audio_path: String) -> Dictionary:
	var parsed: Dictionary = OSU_BEATMAP_PARSER.parse_file(osu_path, {"audio_path": audio_path})
	if not String(parsed.get("error", "")).is_empty():
		return {"songs": [], "error": String(parsed["error"]), "warnings": parsed.get("warnings", [])}

	var clean_title := String(parsed.get("title", "")).strip_edges()
	var version := String(parsed.get("version", "")).strip_edges()
	if not version.is_empty():
		clean_title = "%s [%s]" % [clean_title, version]

	var clean_artist := resolve_author_name(String(parsed.get("artist", "osu import")))
	var song := {
		"id": _make_custom_id(clean_artist, clean_title),
		"title": clean_title,
		"artist": clean_artist,
		"bpm": clampf(float(parsed.get("bpm", 120.0)), 40.0, 260.0),
		"root_hz": 220.0,
		"scale": [0, 2, 4, 7, 9, 12],
		"accent_every": 4,
		"duration": float(parsed.get("duration", 0.0)),
		"file_path": String(parsed.get("file_path", "")),
		"beatmap_path": String(parsed.get("beatmap_path", osu_path)),
		"beatmap_creator": String(parsed.get("creator", "")),
		"beatmap_version": version,
		"beatmap_source": String(parsed.get("source", "")),
		"beatmap_tags": String(parsed.get("tags", "")),
		"audio_filename": String(parsed.get("audio_filename", "")),
		"mode": int(parsed.get("mode", 0)),
		"circle_size": float(parsed.get("circle_size", 4.0)),
		"approach_rate": float(parsed.get("approach_rate", 5.0)),
		"overall_difficulty": float(parsed.get("overall_difficulty", 5.0)),
		"slider_multiplier": float(parsed.get("slider_multiplier", 1.4)),
		"slider_tick_rate": float(parsed.get("slider_tick_rate", 1.0)),
		"hit_objects": (parsed.get("hit_objects", []) as Array).duplicate(true),
		"object_counts": (parsed.get("object_counts", {}) as Dictionary).duplicate(true),
		"adaptation_stats": (parsed.get("adaptation_stats", {}) as Dictionary).duplicate(true),
		"warnings": (parsed.get("warnings", []) as Array).duplicate(true),
		"adaptation_label": "Circulos = Mouse | Sliders = WASD | Spinners = Espaco",
		"custom": true,
		"uses_osu_beatmap": true,
	}

	var songs := get_custom_songs()
	songs.append(song)
	_save_custom_songs(songs)
	return {"songs": [song.duplicate(true)], "warnings": parsed.get("warnings", [])}


static func resolve_author_name(artist: String) -> String:
	var clean_artist := _clean_author_name(artist)
	var clean_key := _author_key(clean_artist)

	for existing_author in get_authors():
		if _author_key(existing_author) == clean_key:
			return existing_author

	return clean_artist


static func clear_custom_songs() -> void:
	if FileAccess.file_exists(CUSTOM_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CUSTOM_SAVE_PATH))


static func _save_custom_songs(songs: Array) -> void:
	var file := FileAccess.open(CUSTOM_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(songs, "\t"))


static func _is_valid_custom_song(song: Dictionary) -> bool:
	return not String(song.get("id", "")).is_empty() \
		and not String(song.get("title", "")).is_empty() \
		and not String(song.get("artist", "")).is_empty() \
		and float(song.get("bpm", 0.0)) > 0.0


static func _make_custom_id(artist: String, title: String) -> String:
	var base := "custom_%s_%s" % [_slugify(artist), _slugify(title)]
	var suffix := str(Time.get_unix_time_from_system())
	return "%s_%s" % [base, suffix]


static func _slugify(text: String) -> String:
	var slug := text.to_lower()
	var output := ""
	for i in range(slug.length()):
		var character := slug.substr(i, 1)
		if character.is_valid_identifier() or character.is_valid_int():
			output += character
		elif character == " " or character == "-" or character == "_":
			output += "_"
	if output.is_empty():
		return "música"
	return output


static func _clean_author_name(artist: String) -> String:
	var parts := artist.strip_edges().split(" ", false)
	var clean_artist := ""
	for part in parts:
		if clean_artist != "":
			clean_artist += " "
		clean_artist += part

	if clean_artist.is_empty():
		return "Importadas"
	return clean_artist


static func _author_key(artist: String) -> String:
	return _clean_author_name(artist).to_lower()


static func _title_from_path(file_path: String) -> String:
	var filename := file_path.get_file().get_basename()
	if filename.is_empty():
		return "Música importada"
	return filename


static func get_difficulty(difficulty_id: String) -> Dictionary:
	for difficulty in DIFFICULTIES:
		if String(difficulty["id"]) == difficulty_id:
			return difficulty.duplicate(true)
	return DIFFICULTIES[1].duplicate(true)


static func get_beat_interval(song: Dictionary) -> float:
	var bpm := float(song.get("bpm", 120.0))
	if bpm <= 0.0:
		return 0.5
	return 60.0 / bpm


static func get_stage_name(song: Dictionary, difficulty: Dictionary) -> String:
	if song.is_empty():
		return "Clássico"
	return "%s - %s [%s]" % [
		String(song.get("artist", "Autor")),
		String(song.get("title", "Música")),
		String(difficulty.get("name", "Normal")),
	]
