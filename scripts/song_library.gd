extends RefCounted
class_name SongLibrary

const CUSTOM_SAVE_PATH := "user://custom_songs.json"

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
