extends RefCounted
class_name OsuBeatmapParser

const PLAYFIELD_SIZE := Vector2(512.0, 384.0)
const KEY_SEQUENCE := ["W", "A", "S", "D"]
const DEFAULT_BEAT_LENGTH := 500.0
const DEFAULT_SLIDER_MULTIPLIER := 1.4
const MIN_APPROACH_MS := 450
const MAX_APPROACH_MS := 1800


static func parse_file(osu_path: String, options: Dictionary = {}) -> Dictionary:
	var file := FileAccess.open(osu_path, FileAccess.READ)
	if file == null:
		return {}

	var warnings: Array[String] = []
	var sections := _parse_sections(file.get_as_text())
	var general: Dictionary = sections.get("General", {})
	var metadata: Dictionary = sections.get("Metadata", {})
	var difficulty: Dictionary = sections.get("Difficulty", {})
	var timing_lines: Array = sections.get("TimingPoints", [])
	var hit_object_lines: Array = sections.get("HitObjects", [])

	var audio_filename := String(general.get("AudioFilename", "")).strip_edges()
	var mode := int(float(String(general.get("Mode", "0"))))
	if mode != 0:
		return _error("Este beatmap nao e osu! standard. Apenas Mode 0 e suportado.")
	if audio_filename.is_empty():
		return _error("Arquivo de audio nao encontrado: " + _join_path(osu_path.get_base_dir(), audio_filename))

	var audio_path := String(options.get("audio_path", "")).strip_edges()
	if audio_path.is_empty():
		audio_path = _join_path(osu_path.get_base_dir(), audio_filename)
	if not FileAccess.file_exists(audio_path):
		return _error("Arquivo de audio nao encontrado: " + audio_path)

	var timing_points := _parse_timing_points(timing_lines, warnings)
	var difficulty_id := String(options.get("difficulty_id", "normal"))
	var hit_objects := _parse_hit_objects(hit_object_lines, timing_points, difficulty, difficulty_id, warnings)
	if hit_objects.is_empty():
		return _error("Nenhum objeto valido encontrado no beatmap.")

	var adapted := adapt_density(hit_objects, difficulty_id)
	var stats: Dictionary = adapted.get("stats", {})
	warnings.append_array(stats.get("warnings", []) as Array)
	hit_objects = adapted.get("objects", [])
	if hit_objects.is_empty():
		return _error("Todos os objetos foram filtrados pela adaptacao de densidade.")

	var title := _metadata_value(metadata, ["TitleUnicode", "Title"], osu_path.get_file().get_basename())
	var artist := _metadata_value(metadata, ["ArtistUnicode", "Artist"], "osu import")
	var creator := String(metadata.get("Creator", "")).strip_edges()
	var version := String(metadata.get("Version", "")).strip_edges()
	var bpm := _estimate_bpm(timing_points)
	var duration_ms := _estimate_duration(hit_objects)

	return {
		"title": title,
		"artist": artist,
		"creator": creator,
		"version": version,
		"source": String(metadata.get("Source", "")).strip_edges(),
		"tags": String(metadata.get("Tags", "")).strip_edges(),
		"bpm": bpm,
		"duration": duration_ms / 1000.0,
		"file_path": audio_path,
		"audio_filename": audio_filename,
		"audio_path": audio_path,
		"beatmap_path": osu_path,
		"mode": mode,
		"circle_size": float(difficulty.get("CircleSize", 4.0)),
		"approach_rate": _get_approach_rate(difficulty),
		"overall_difficulty": float(difficulty.get("OverallDifficulty", 5.0)),
		"slider_multiplier": float(difficulty.get("SliderMultiplier", DEFAULT_SLIDER_MULTIPLIER)),
		"slider_tick_rate": float(difficulty.get("SliderTickRate", 1.0)),
		"general": general.duplicate(true),
		"metadata": metadata.duplicate(true),
		"difficulty": difficulty.duplicate(true),
		"timing_points": timing_points.duplicate(true),
		"hit_objects": hit_objects,
		"object_counts": _count_hit_objects(hit_objects),
		"adaptation_stats": stats,
		"warnings": warnings,
		"uses_osu_beatmap": true,
	}


static func _error(message: String) -> Dictionary:
	return {"error": message, "warnings": []}


static func _parse_sections(text: String) -> Dictionary:
	var sections := {}
	var current_section := ""

	for raw_line in text.split("\n"):
		var line := String(raw_line).strip_edges()
		if line.is_empty() or line.begins_with("//"):
			continue

		if line.begins_with("[") and line.ends_with("]"):
			current_section = line.substr(1, line.length() - 2)
			if not sections.has(current_section):
				sections[current_section] = [] if _is_list_section(current_section) else {}
			continue

		if current_section.is_empty():
			continue

		if _is_list_section(current_section):
			(sections[current_section] as Array).append(line)
		else:
			var separator := line.find(":")
			if separator == -1:
				continue
			var key := line.substr(0, separator).strip_edges()
			var value := line.substr(separator + 1).strip_edges()
			(sections[current_section] as Dictionary)[key] = value

	return sections


static func _is_list_section(section: String) -> bool:
	return section == "TimingPoints" or section == "HitObjects" or section == "Events" or section == "Colours"


static func _parse_timing_points(lines: Array, warnings: Array[String] = []) -> Array:
	var timing_points := []
	for line in lines:
		var parts := String(line).split(",", true)
		if parts.size() < 2:
			warnings.append("TimingPoint invalido ignorado: " + String(line))
			continue

		var time_ms := int(float(parts[0]))
		var beat_length := float(parts[1])
		var uninherited := true
		if parts.size() >= 7:
			uninherited = int(float(parts[6])) == 1

		timing_points.append({
			"time_ms": time_ms,
			"beat_length": beat_length,
			"uninherited": uninherited,
		})

	timing_points.sort_custom(func(a, b): return int(a.get("time_ms", 0)) < int(b.get("time_ms", 0)))
	return timing_points


static func _parse_hit_objects(lines: Array, timing_points: Array, difficulty: Dictionary, difficulty_id: String = "normal", warnings: Array[String] = []) -> Array:
	var hit_objects := []
	var approach_ms := calculate_approach_ms(_get_approach_rate(difficulty))
	var index := 0
	for line in lines:
		var parts := String(line).split(",", true)
		if parts.size() < 5:
			warnings.append("HitObject invalido ignorado: " + String(line))
			continue

		var object_type := ""
		var type_flags := int(float(parts[3]))
		object_type = _get_object_type(type_flags)
		if object_type.is_empty() or object_type == "hold":
			warnings.append("HitObject nao suportado ignorado: " + String(line))
			continue

		var hit_time_ms := int(float(parts[2]))
		var duration_ms := 0
		var expire_time_ms := hit_time_ms + _mouse_expire_ms(difficulty_id)
		var x := clampf(float(parts[0]), 0.0, PLAYFIELD_SIZE.x)
		var y := clampf(float(parts[1]), 0.0, PLAYFIELD_SIZE.y)
		var note_warnings: Array[String] = []
		var note := {
			"original_type": object_type,
			"hit_time_ms": hit_time_ms,
			"spawn_time_ms": maxi(0, hit_time_ms - approach_ms),
			"expire_time_ms": expire_time_ms,
			"duration_ms": duration_ms,
			"x": x,
			"y": y,
			"warnings": note_warnings,
		}

		match object_type:
			"circle":
				note["reflex_type"] = "mouse_target"
				note["input"] = "mouse"
				note["type"] = "circle"
				note["time_ms"] = note["spawn_time_ms"]
				note["end_time_ms"] = note["expire_time_ms"]
			"slider":
				duration_ms = estimate_slider_duration(parts, hit_time_ms, timing_points, difficulty)
				note["reflex_type"] = "wasd_sequence"
				note["duration_ms"] = duration_ms
				note["expire_time_ms"] = hit_time_ms + duration_ms + _keyboard_grace_ms(difficulty_id)
				note["input"] = "keyboard"
				note["type"] = "slider"
				note["input_sequence"] = _make_slider_sequence(parts, duration_ms, difficulty_id, index)
				note["keys"] = note["input_sequence"]
				note["time_ms"] = note["spawn_time_ms"]
				note["end_time_ms"] = note["expire_time_ms"]
			"spinner":
				if parts.size() < 6:
					warnings.append("Spinner sem end_time ignorado: " + String(line))
					continue
				var end_time_ms := int(float(parts[5]))
				duration_ms = maxi(250, end_time_ms - hit_time_ms)
				note["reflex_type"] = "space_action"
				note["space_action_type"] = "space_mash"
				note["duration_ms"] = duration_ms
				note["expire_time_ms"] = end_time_ms + _keyboard_grace_ms(difficulty_id)
				note["input"] = "keyboard"
				note["type"] = "spinner"
				note["required_key"] = "Space"
				note["input_sequence"] = _make_space_sequence(_actions_for_duration(duration_ms, difficulty_id))
				note["keys"] = note["input_sequence"]
				note["x"] = PLAYFIELD_SIZE.x * 0.5
				note["y"] = PLAYFIELD_SIZE.y * 0.5
				note["time_ms"] = note["spawn_time_ms"]
				note["end_time_ms"] = note["expire_time_ms"]

		hit_objects.append(note)
		index += 1

	hit_objects.sort_custom(func(a, b): return int(a.get("spawn_time_ms", 0)) < int(b.get("spawn_time_ms", 0)))
	return hit_objects


static func _get_object_type(type_flags: int) -> String:
	if type_flags & 1 != 0:
		return "circle"
	if type_flags & 2 != 0:
		return "slider"
	if type_flags & 8 != 0:
		return "spinner"
	if type_flags & 128 != 0:
		return "hold"
	return ""


static func calculate_approach_ms(approach_rate: float) -> int:
	var approach_ms := 0.0
	if approach_rate <= 5.0:
		approach_ms = 1800.0 - 120.0 * approach_rate
	else:
		approach_ms = 1200.0 - 150.0 * (approach_rate - 5.0)
	return int(clampf(approach_ms, float(MIN_APPROACH_MS), float(MAX_APPROACH_MS)))


static func get_timing_point_at(timing_points: Array, time_ms: int) -> Dictionary:
	var selected := {}
	for point in timing_points:
		if int(point.get("time_ms", 0)) > time_ms:
			break
		selected = (point as Dictionary)
	return selected


static func get_base_beat_length_at(timing_points: Array, time_ms: int) -> float:
	var beat_length := DEFAULT_BEAT_LENGTH
	for point in timing_points:
		if int(point.get("time_ms", 0)) > time_ms:
			break
		if bool(point.get("uninherited", true)) and float(point.get("beat_length", 0.0)) > 0.0:
			beat_length = float(point.get("beat_length", beat_length))
	return beat_length


static func get_slider_velocity_at(timing_points: Array, time_ms: int) -> float:
	var velocity := 1.0
	for point in timing_points:
		if int(point.get("time_ms", 0)) > time_ms:
			break
		var beat_length := float(point.get("beat_length", 0.0))
		if not bool(point.get("uninherited", true)) and beat_length < 0.0:
			velocity = clampf(100.0 / absf(beat_length), 0.1, 10.0)
	return velocity


static func estimate_slider_duration(parts: PackedStringArray, time_ms: int, timing_points: Array, difficulty: Dictionary) -> int:
	if parts.size() < 8:
		return 650

	var slides := maxi(1, int(float(parts[6])))
	var pixel_length := maxf(1.0, float(parts[7]))
	var slider_multiplier := maxf(0.1, float(difficulty.get("SliderMultiplier", DEFAULT_SLIDER_MULTIPLIER)))
	var beat_length := get_base_beat_length_at(timing_points, time_ms)
	var slider_velocity := get_slider_velocity_at(timing_points, time_ms)
	var duration := pixel_length / (slider_multiplier * 100.0 * slider_velocity) * beat_length * float(slides)
	if is_nan(duration) or is_inf(duration) or duration <= 0.0:
		duration = 650.0
	return int(clampf(duration, 120.0, 12000.0))


static func _estimate_slider_duration(parts: PackedStringArray, time_ms: int, timing_points: Array, difficulty: Dictionary) -> int:
	return estimate_slider_duration(parts, time_ms, timing_points, difficulty)


static func _beat_length_at(timing_points: Array, time_ms: int) -> float:
	return get_base_beat_length_at(timing_points, time_ms)


static func adapt_density(objects: Array, difficulty_id: String) -> Dictionary:
	var min_gap := _density_gap_ms(difficulty_id)
	var stats := {
		"total_objects_original": objects.size(),
		"total_objects_imported": 0,
		"total_objects_skipped": 0,
		"total_circles": 0,
		"total_sliders": 0,
		"total_spinners": 0,
		"total_wasd_sequences": 0,
		"total_space_actions": 0,
		"min_gap_applied": min_gap,
		"warnings": [],
	}
	var adapted := []
	var last_mouse_time := -1000000
	for item in objects:
		var note := (item as Dictionary).duplicate(true)
		var original_type := String(note.get("original_type", note.get("type", "")))
		match original_type:
			"circle":
				stats["total_circles"] = int(stats["total_circles"]) + 1
				var hit_time := int(note.get("hit_time_ms", note.get("time_ms", 0)))
				if hit_time - last_mouse_time < min_gap:
					stats["total_objects_skipped"] = int(stats["total_objects_skipped"]) + 1
					(stats["warnings"] as Array).append("Circulo em %dms ignorado por densidade." % hit_time)
					continue
				last_mouse_time = hit_time
			"slider":
				stats["total_sliders"] = int(stats["total_sliders"]) + 1
				stats["total_wasd_sequences"] = int(stats["total_wasd_sequences"]) + 1
				note["input_sequence"] = _limit_sequence(note.get("input_sequence", note.get("keys", [])), _max_sequence_size(difficulty_id))
				note["keys"] = note["input_sequence"]
			"spinner":
				stats["total_spinners"] = int(stats["total_spinners"]) + 1
				stats["total_space_actions"] = int(stats["total_space_actions"]) + 1
				note["input_sequence"] = _limit_sequence(note.get("input_sequence", note.get("keys", [])), _max_sequence_size(difficulty_id))
				note["keys"] = note["input_sequence"]

		adapted.append(note)

	stats["total_objects_imported"] = adapted.size()
	stats["total_objects_skipped"] = objects.size() - adapted.size()
	return {"objects": adapted, "stats": stats}


static func _make_slider_sequence(parts: PackedStringArray, duration_ms: int, difficulty_id: String, index: int) -> Array:
	var size := clampi(_actions_for_duration(duration_ms, difficulty_id), 1, _max_sequence_size(difficulty_id))
	var seed := index
	if parts.size() >= 2:
		seed += int(float(parts[0]) / 96.0) + int(float(parts[1]) / 96.0)
	if parts.size() >= 7:
		seed += int(float(parts[6]))
	return _make_key_sequence(size, seed)


static func _make_space_sequence(size: int) -> Array:
	var keys := []
	for _i in range(clampi(size, 1, 12)):
		keys.append("Space")
	return keys


static func _actions_for_duration(duration_ms: int, difficulty_id: String) -> int:
	return maxi(1, int(ceil(float(duration_ms) / float(_action_interval_ms(difficulty_id)))))


static func _action_interval_ms(difficulty_id: String) -> int:
	match difficulty_id:
		"easy":
			return 700
		"hard":
			return 350
		"impossible":
			return 250
		_:
			return 500


static func _max_sequence_size(difficulty_id: String) -> int:
	match difficulty_id:
		"easy":
			return 4
		"hard":
			return 8
		"impossible":
			return 12
		_:
			return 6


static func _density_gap_ms(difficulty_id: String) -> int:
	match difficulty_id:
		"easy":
			return 600
		"hard":
			return 250
		"impossible":
			return 100
		_:
			return 400


static func _limit_sequence(sequence: Variant, max_size: int) -> Array:
	var result := []
	if typeof(sequence) != TYPE_ARRAY:
		return result
	for value in sequence as Array:
		if result.size() >= max_size:
			break
		result.append(value)
	return result


static func _keyboard_grace_ms(difficulty_id: String) -> int:
	match difficulty_id:
		"easy":
			return 550
		"hard":
			return 300
		"impossible":
			return 220
		_:
			return 400


static func _mouse_expire_ms(difficulty_id: String) -> int:
	match difficulty_id:
		"easy":
			return 420
		"hard":
			return 260
		"impossible":
			return 190
		_:
			return 320


static func _get_approach_rate(difficulty: Dictionary) -> float:
	if difficulty.has("ApproachRate"):
		return float(difficulty.get("ApproachRate", 5.0))
	return float(difficulty.get("OverallDifficulty", 5.0))


static func _estimate_bpm(timing_points: Array) -> float:
	for point in timing_points:
		var beat_length := float(point.get("beat_length", 0.0))
		if bool(point.get("uninherited", true)) and beat_length > 0.0:
			return clampf(60000.0 / beat_length, 40.0, 260.0)
	return 120.0


static func _estimate_duration(hit_objects: Array) -> float:
	var duration_ms := 0
	for hit_object in hit_objects:
		duration_ms = maxi(duration_ms, int(hit_object.get("expire_time_ms", hit_object.get("end_time_ms", hit_object.get("hit_time_ms", 0)))))
	return float(duration_ms)


static func _count_hit_objects(hit_objects: Array) -> Dictionary:
	var counts := {"circle": 0, "slider": 0, "spinner": 0, "hold": 0}
	for hit_object in hit_objects:
		var type_name := String(hit_object.get("original_type", hit_object.get("type", "")))
		if counts.has(type_name):
			counts[type_name] = int(counts[type_name]) + 1
	return counts


static func _make_key_sequence(size: int, offset: int) -> Array:
	var keys := []
	for i in range(size):
		keys.append(KEY_SEQUENCE[(i + offset) % KEY_SEQUENCE.size()])
	return keys


static func _metadata_value(metadata: Dictionary, keys: Array, fallback: String) -> String:
	for key in keys:
		var value := String(metadata.get(String(key), "")).strip_edges()
		if not value.is_empty():
			return value
	return fallback


static func _join_path(base_dir: String, relative_path: String) -> String:
	var clean_path := relative_path.strip_edges().replace("\\", "/").replace("\"", "")
	if clean_path.is_empty():
		return ""
	if clean_path.is_absolute_path() or clean_path.begins_with("user://") or clean_path.begins_with("res://"):
		return clean_path

	var clean_base := base_dir.replace("\\", "/")
	if clean_base.ends_with("/") or clean_base.ends_with("://"):
		return clean_base + clean_path
	return clean_base + "/" + clean_path
