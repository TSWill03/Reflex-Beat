extends Control

const INITIAL_LIFE := 100
const WRONG_CLICK_DAMAGE := 8
const MISS_DAMAGE := 12
const HIT_HEAL := 1
const OSU_PLAYFIELD_SIZE := Vector2(512.0, 384.0)

@export var training_mode := false
@export var selected_song_id := ""
@export var selected_difficulty_id := "normal"

@onready var target_layer: Node2D = $TargetLayer
@onready var effects_layer: Node2D = $EffectsLayer
@onready var feedback_layer: Control = $FeedbackLayer
@onready var flash_overlay: ColorRect = $FlashOverlay
@onready var spawn_timer: Timer = $SpawnTimer
@onready var hud = $HUD

var target_scene: PackedScene = preload("res://scenes/Target.tscn")
var hit_particles_script := preload("res://scripts/hit_particles.gd")
var score_manager := ScoreManager.new()
var difficulty_manager := DifficultyManager.new()
var rng := RandomNumberGenerator.new()
var current_target: Target = null
var current_life := INITIAL_LIFE
var game_running := true
var selected_song := {}
var selected_difficulty := {}
var uses_audio_analysis := false
var uses_beatmap_timeline := false
var beatmap_events: Array = []
var beatmap_event_index := 0
var beatmap_started_at := 0.0
var current_target_note := {}
var current_keyboard_note := {}
var keyboard_note_progress := 0
var keyboard_note_created_at := 0.0
var keyboard_note_lifetime := 1.0
var keyboard_prompt_panel: PanelContainer = null
var skipped_beatmap_notes := 0


func _ready() -> void:
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SaveManager.load_game()

	spawn_timer.timeout.connect(_spawn_target)
	hud.back_to_menu_requested.connect(_return_to_menu)
	hud.set_training_mode(training_mode)
	_setup_music_stage()
	_update_hud()
	if not uses_audio_analysis and not uses_beatmap_timeline:
		_schedule_next_target(0.15)


func _unhandled_input(event: InputEvent) -> void:
	if not game_running:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key_name := _key_name_from_event(event)
		if not key_name.is_empty() and _handle_keyboard_note_key(key_name):
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not current_keyboard_note.is_empty():
			_register_keyboard_wrong_input(event.position)
			get_viewport().set_input_as_handled()
			return

		if current_target == null:
			return
		# Area2D input can arrive after unhandled input, so give the active circle first chance.
		if current_target.handle_click(get_viewport(), event.position):
			return
		_register_wrong_click(event.position)


func _process(_delta: float) -> void:
	if not game_running:
		return

	_process_keyboard_note_timeout()
	if uses_beatmap_timeline:
		_process_beatmap_timeline()


func _spawn_target() -> void:
	if not game_running or current_target != null:
		return

	var radius := _get_target_radius()
	var lifetime := _get_lifetime()
	var viewport_size := get_viewport_rect().size
	# As margens impedem que o alvo nasça cortado ou atrás da HUD.
	var margin_x := radius + 24.0
	var top_margin := radius + 106.0
	var bottom_margin := radius + 36.0
	var min_x := margin_x
	var max_x: float = max(min_x, viewport_size.x - margin_x)
	var min_y := top_margin
	var max_y: float = max(min_y, viewport_size.y - bottom_margin)
	var spawn_position := Vector2(rng.randf_range(min_x, max_x), rng.randf_range(min_y, max_y))

	var target := target_scene.instantiate() as Target
	target.position = spawn_position
	target_layer.add_child(target)
	target.configure(radius, lifetime, _pick_target_color())
	target.hit.connect(_on_target_hit)
	target.expired.connect(_on_target_expired)
	current_target = target


func _spawn_beatmap_note(note: Dictionary) -> bool:
	if String(note.get("input", "mouse")) == "keyboard":
		return _spawn_keyboard_note(note)

	return _spawn_click_note(note)


func _spawn_click_note(note: Dictionary) -> bool:
	if not game_running or current_target != null or not current_keyboard_note.is_empty():
		return false

	var target := target_scene.instantiate() as Target
	target.position = _get_note_screen_position(note)
	target_layer.add_child(target)
	var lifetime := _get_note_lifetime(note)
	target.configure(_get_target_radius(), lifetime, _pick_target_color())
	target.hit.connect(_on_target_hit)
	target.expired.connect(_on_target_expired)
	current_target = target
	current_target_note = note.duplicate(true)
	return true


func _spawn_keyboard_note(note: Dictionary) -> bool:
	if not game_running or current_target != null or not current_keyboard_note.is_empty():
		return false

	current_keyboard_note = note.duplicate(true)
	keyboard_note_progress = 0
	keyboard_note_created_at = Time.get_ticks_msec() / 1000.0
	keyboard_note_lifetime = _get_keyboard_note_lifetime(note)
	_show_keyboard_prompt(note)
	return true


func _on_target_hit(target_node: Target, reaction_time: float, hit_position: Vector2) -> void:
	if target_node != current_target or not game_running:
		return

	current_target = null
	var timing_reaction := _get_note_reaction_time(current_target_note, reaction_time)
	current_target_note = {}
	var result := score_manager.register_hit(timing_reaction)
	difficulty_manager.register_hit(score_manager.hits)

	if not training_mode:
		current_life = min(INITIAL_LIFE, current_life + HIT_HEAL)

	AudioManager.play_hit(result["rating"])
	var feedback_color := _get_rating_color(result["rating"])
	_show_feedback("%s +%d" % [result["rating"], result["earned_points"]], hit_position, feedback_color)
	_spawn_hit_particles(hit_position, feedback_color)
	_update_hud()
	_schedule_next_target(_get_spawn_interval())


func _on_keyboard_note_hit(reaction_time: float, hit_position: Vector2, note: Dictionary = {}) -> void:
	if not game_running:
		return

	var timing_reaction := _get_note_reaction_time(note if not note.is_empty() else current_keyboard_note, reaction_time)
	var result := score_manager.register_hit(timing_reaction)
	difficulty_manager.register_hit(score_manager.hits)

	if not training_mode:
		current_life = min(INITIAL_LIFE, current_life + HIT_HEAL)

	AudioManager.play_hit(result["rating"])
	var feedback_color := _get_rating_color(result["rating"])
	_show_feedback("%s +%d" % [result["rating"], result["earned_points"]], hit_position, feedback_color)
	_spawn_hit_particles(hit_position, feedback_color)
	_update_hud()
	_schedule_next_target(_get_spawn_interval())


func _on_target_expired(target_node: Target, miss_position: Vector2) -> void:
	if target_node != current_target or not game_running:
		return

	current_target = null
	current_target_note = {}
	score_manager.register_miss()

	if not training_mode:
		_apply_life_damage(MISS_DAMAGE)

	AudioManager.play_error()
	_show_feedback("MISS", miss_position, Color(1.0, 0.25, 0.32))
	_play_error_flash()
	_update_hud()
	_check_game_over_or_continue()


func _on_keyboard_note_expired() -> void:
	if current_keyboard_note.is_empty() or not game_running:
		return

	var miss_position := _get_keyboard_note_screen_position()
	_clear_keyboard_note()
	score_manager.register_miss()

	if not training_mode:
		_apply_life_damage(MISS_DAMAGE)

	AudioManager.play_error()
	_show_feedback("MISS", miss_position, Color(1.0, 0.25, 0.32))
	_play_error_flash()
	_update_hud()
	_check_game_over_or_continue()


func _register_wrong_click(click_position: Vector2) -> void:
	score_manager.register_error()
	if not training_mode:
		_apply_life_damage(WRONG_CLICK_DAMAGE)

	AudioManager.play_error()
	_show_feedback("MISS", click_position, Color(1.0, 0.45, 0.30))
	_play_error_flash()
	_update_hud()
	_check_game_over_or_continue()


func _register_keyboard_wrong_input(screen_position: Vector2) -> void:
	_clear_keyboard_note()
	score_manager.register_error()
	if not training_mode:
		_apply_life_damage(WRONG_CLICK_DAMAGE)

	AudioManager.play_error()
	_show_feedback("ERRO", screen_position, Color(1.0, 0.45, 0.30))
	_play_error_flash()
	_update_hud()
	_check_game_over_or_continue()


func _check_game_over_or_continue() -> void:
	if not training_mode and current_life <= 0:
		_finish_game()
		return

	if current_target == null and current_keyboard_note.is_empty():
		_schedule_next_target(_get_spawn_interval())


func _apply_life_damage(amount: int) -> void:
	current_life = maxi(0, current_life - amount)


func _setup_music_stage() -> void:
	uses_audio_analysis = false
	uses_beatmap_timeline = false
	beatmap_events = []
	beatmap_event_index = 0
	skipped_beatmap_notes = 0
	beatmap_started_at = Time.get_ticks_msec() / 1000.0
	selected_song = SongLibrary.get_song(selected_song_id)
	if selected_song.is_empty():
		if hud.has_method("set_stage_info"):
			hud.set_stage_info({}, {})
		return

	training_mode = false
	hud.set_training_mode(false)
	selected_difficulty = SongLibrary.get_difficulty(selected_difficulty_id)
	if hud.has_method("set_stage_info"):
		hud.set_stage_info(selected_song, selected_difficulty)
	beatmap_events = (selected_song.get("hit_objects", []) as Array).duplicate(true)
	uses_beatmap_timeline = bool(selected_song.get("uses_osu_beatmap", false)) and not beatmap_events.is_empty()
	uses_audio_analysis = AudioManager.play_music_stage(selected_song, selected_difficulty)
	if uses_beatmap_timeline and not String(AudioManager.last_music_error).is_empty():
		game_running = false
		_show_feedback(String(AudioManager.last_music_error), get_viewport_rect().size * 0.5, Color(1.0, 0.35, 0.30))
		call_deferred("_return_to_music_select_after_audio_error")
		return
	if uses_audio_analysis:
		var beat_callable := Callable(self, "_on_analyzed_music_beat")
		if not AudioManager.music_beat.is_connected(beat_callable):
			AudioManager.music_beat.connect(beat_callable)


func _on_analyzed_music_beat(_energy: float) -> void:
	if not game_running or current_target != null:
		return
	_spawn_target()


func _get_target_radius() -> float:
	var base_radius := difficulty_manager.get_target_radius()
	if selected_song.is_empty():
		return base_radius

	var multiplier := float(selected_difficulty.get("radius_multiplier", 1.0))
	var min_radius := float(selected_difficulty.get("min_radius", 24.0))
	return max(min_radius, base_radius * multiplier)


func _get_lifetime() -> float:
	var base_lifetime := difficulty_manager.get_lifetime()
	if selected_song.is_empty():
		return base_lifetime

	var multiplier := float(selected_difficulty.get("lifetime_multiplier", 1.0))
	var min_lifetime := float(selected_difficulty.get("min_lifetime", 0.65))
	return max(min_lifetime, base_lifetime * multiplier)


func _get_spawn_interval() -> float:
	if selected_song.is_empty():
		return difficulty_manager.get_spawn_interval()

	var beat_interval := SongLibrary.get_beat_interval(selected_song)
	var spawn_beats := float(selected_difficulty.get("spawn_beats", 1.5))
	var min_interval := float(selected_difficulty.get("min_spawn_interval", 0.25))
	var level_pressure := float(difficulty_manager.level - 1) * 0.018
	return max(min_interval, beat_interval * spawn_beats - level_pressure)


func _process_beatmap_timeline() -> void:
	var clock_ms := _get_beatmap_clock_msec()
	while beatmap_event_index < beatmap_events.size():
		var note: Dictionary = beatmap_events[beatmap_event_index]
		var spawn_time := float(note.get("spawn_time_ms", note.get("time_ms", 0)))
		if clock_ms + 20.0 < spawn_time:
			break

		beatmap_event_index += 1
		if clock_ms > float(note.get("expire_time_ms", note.get("end_time_ms", note.get("hit_time_ms", spawn_time)))):
			_register_skipped_beatmap_note(note)
			continue
		if not _spawn_beatmap_note(note):
			_register_skipped_beatmap_note(note)
			continue

	if beatmap_event_index >= beatmap_events.size():
		var last_end_ms := _get_last_beatmap_end_msec()
		if clock_ms >= last_end_ms + 900.0 and not _has_active_note():
			_finish_game()


func _process_keyboard_note_timeout() -> void:
	if current_keyboard_note.is_empty():
		return

	if Time.get_ticks_msec() / 1000.0 - keyboard_note_created_at >= keyboard_note_lifetime:
		_on_keyboard_note_expired()


func _handle_keyboard_note_key(key_name: String) -> bool:
	if current_keyboard_note.is_empty():
		return false

	var keys: Array = current_keyboard_note.get("keys", [])
	if keyboard_note_progress >= keys.size():
		return true

	if String(keys[keyboard_note_progress]) != key_name:
		_register_keyboard_wrong_input(_get_keyboard_note_screen_position())
		return true

	keyboard_note_progress += 1
	AudioManager.play_menu_blip()
	if keyboard_note_progress >= keys.size():
		var hit_position := _get_keyboard_note_screen_position()
		var reaction_time := Time.get_ticks_msec() / 1000.0 - keyboard_note_created_at
		var note_snapshot := current_keyboard_note.duplicate(true)
		_clear_keyboard_note()
		_on_keyboard_note_hit(reaction_time, hit_position, note_snapshot)
		return true

	_update_keyboard_prompt_visuals()
	return true


func _has_active_note() -> bool:
	return (current_target != null and is_instance_valid(current_target)) or not current_keyboard_note.is_empty()


func _register_skipped_beatmap_note(_note: Dictionary) -> void:
	skipped_beatmap_notes += 1
	score_manager.register_miss()
	if not training_mode:
		_apply_life_damage(MISS_DAMAGE)
	_update_hud()
	_check_game_over_or_continue()


func _get_beatmap_clock_msec() -> float:
	var music_clock := AudioManager.get_music_playback_msec()
	if music_clock >= 0.0:
		return music_clock
	return (Time.get_ticks_msec() / 1000.0 - beatmap_started_at) * 1000.0


func _get_last_beatmap_end_msec() -> float:
	var last_end := 0.0
	for note in beatmap_events:
		last_end = maxf(last_end, float(note.get("expire_time_ms", note.get("end_time_ms", note.get("hit_time_ms", note.get("time_ms", 0))))))
	return last_end


func _get_note_screen_position(note: Dictionary) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var min_x := 72.0
	var max_x := maxf(min_x, viewport_size.x - 72.0)
	var min_y := 112.0
	var max_y := maxf(min_y, viewport_size.y - 44.0)
	var osu_x := clampf(float(note.get("x", OSU_PLAYFIELD_SIZE.x * 0.5)), 0.0, OSU_PLAYFIELD_SIZE.x)
	var osu_y := clampf(float(note.get("y", OSU_PLAYFIELD_SIZE.y * 0.5)), 0.0, OSU_PLAYFIELD_SIZE.y)
	return Vector2(
		lerpf(min_x, max_x, osu_x / OSU_PLAYFIELD_SIZE.x),
		lerpf(min_y, max_y, osu_y / OSU_PLAYFIELD_SIZE.y)
	)


func _get_keyboard_note_lifetime(note: Dictionary) -> float:
	if note.has("expire_time_ms"):
		var current_clock := _get_beatmap_clock_msec()
		var expire_ms := float(note.get("expire_time_ms", 0))
		if expire_ms > current_clock:
			return clampf((expire_ms - current_clock) / 1000.0, 0.20, 12.0)
	if note.has("end_time_ms") and note.has("hit_time_ms"):
		var current_clock := _get_beatmap_clock_msec()
		var expire_ms := float(note.get("end_time_ms", 0))
		if expire_ms > current_clock:
			return clampf((expire_ms - current_clock) / 1000.0, 0.20, 12.0)
	var duration := float(note.get("duration_ms", 0)) / 1000.0
	return maxf(_get_lifetime(), clampf(duration, 0.75, 3.4))


func _get_note_lifetime(note: Dictionary) -> float:
	var current_clock := _get_beatmap_clock_msec()
	var expire_ms := float(note.get("expire_time_ms", note.get("end_time_ms", note.get("hit_time_ms", 0))))
	if expire_ms > current_clock:
		return clampf((expire_ms - current_clock) / 1000.0, 0.20, 12.0)
	return _get_lifetime()


func _get_note_reaction_time(note: Dictionary, fallback: float) -> float:
	if note.is_empty() or not note.has("hit_time_ms"):
		return fallback
	var delta_ms := absf(_get_beatmap_clock_msec() - float(note.get("hit_time_ms", 0)))
	return delta_ms / 1000.0


func _get_keyboard_note_screen_position() -> Vector2:
	if keyboard_prompt_panel != null and is_instance_valid(keyboard_prompt_panel):
		return keyboard_prompt_panel.position + keyboard_prompt_panel.size * 0.5
	return _get_note_screen_position(current_keyboard_note)


func _key_name_from_event(event: InputEventKey) -> String:
	match event.keycode:
		KEY_W:
			return "W"
		KEY_A:
			return "A"
		KEY_S:
			return "S"
		KEY_D:
			return "D"
		KEY_SPACE:
			return "Space"
	return ""


func _finish_game() -> void:
	game_running = false
	spawn_timer.stop()
	_disconnect_music_beat_signal()
	AudioManager.stop_music_stage()
	if is_instance_valid(current_target):
		current_target.queue_free()
	current_target = null
	current_target_note = {}
	_clear_keyboard_note()

	var final_accuracy := score_manager.get_accuracy()
	SaveManager.register_match(score_manager.score, final_accuracy, score_manager.max_combo)
	AudioManager.play_game_over()
	await _fade_out()

	var packed_scene := load("res://scenes/GameOver.tscn") as PackedScene
	var game_over = packed_scene.instantiate()
	game_over.summary = {
		"score": score_manager.score,
		"record": SaveManager.get_high_score(),
		"accuracy": final_accuracy,
		"hits": score_manager.hits,
		"errors": score_manager.errors,
		"misses": score_manager.misses,
		"max_combo": score_manager.max_combo,
	}
	_switch_to_scene(game_over)


func _return_to_menu() -> void:
	if training_mode:
		SaveManager.register_training_result(score_manager.get_average_reaction_time())
	game_running = false
	spawn_timer.stop()
	_disconnect_music_beat_signal()
	AudioManager.stop_music_stage()
	_clear_keyboard_note()
	AudioManager.play_menu_blip()
	await _fade_out()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _return_to_music_select_after_audio_error() -> void:
	await get_tree().create_timer(1.1).timeout
	AudioManager.stop_music_stage()
	get_tree().change_scene_to_file("res://scenes/MusicSelect.tscn")


func _schedule_next_target(delay: float) -> void:
	if not game_running or uses_audio_analysis or uses_beatmap_timeline:
		return
	spawn_timer.start(max(0.05, delay))


func _disconnect_music_beat_signal() -> void:
	var beat_callable := Callable(self, "_on_analyzed_music_beat")
	if AudioManager.music_beat.is_connected(beat_callable):
		AudioManager.music_beat.disconnect(beat_callable)


func _update_hud() -> void:
	hud.update_stats(score_manager, difficulty_manager, current_life, SaveManager.get_high_score())


func _pick_target_color() -> Color:
	var hue := rng.randf_range(0.48, 0.92)
	return Color.from_hsv(hue, 0.68, 1.0)


func _get_rating_color(rating: String) -> Color:
	match rating:
		"PERFEITO":
			return Color(1.0, 0.92, 0.35)
		"ÓTIMO":
			return Color(0.30, 0.95, 1.0)
		"BOM":
			return Color(0.62, 1.0, 0.62)
		_:
			return Color(1.0, 0.72, 0.38)


func _show_feedback(text: String, screen_position: Vector2, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = screen_position + Vector2(-42.0, -52.0)
	label.scale = Vector2(0.82, 0.82)
	label.pivot_offset = Vector2(56.0, 18.0)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	feedback_layer.add_child(label)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 34.0, 0.55)
	tween.tween_property(label, "scale", Vector2(1.12, 1.12), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.55)
	tween.finished.connect(Callable(label, "queue_free"))


func _show_keyboard_prompt(note: Dictionary) -> void:
	_clear_keyboard_note_prompt()

	var keys: Array = note.get("keys", [])
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(maxf(78.0, float(keys.size()) * 44.0 + 22.0), 58.0)
	panel.position = _get_note_screen_position(note) - Vector2(panel.custom_minimum_size.x * 0.5, 29.0)
	feedback_layer.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	panel.add_child(hbox)

	var key_boxes := []
	for key in keys:
		var key_box := PanelContainer.new()
		key_box.custom_minimum_size = Vector2(38.0, 38.0)
		hbox.add_child(key_box)

		var label := Label.new()
		label.text = String(key)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		key_box.add_child(label)
		key_boxes.append(key_box)

	panel.set_meta("key_boxes", key_boxes)
	keyboard_prompt_panel = panel
	_update_keyboard_prompt_visuals()


func _update_keyboard_prompt_visuals() -> void:
	if keyboard_prompt_panel == null or not is_instance_valid(keyboard_prompt_panel):
		return

	var key_boxes: Array = keyboard_prompt_panel.get_meta("key_boxes", [])
	for i in range(key_boxes.size()):
		var key_box := key_boxes[i] as PanelContainer
		if key_box == null:
			continue

		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(7)
		style.set_border_width_all(1)
		var label := key_box.get_child(0) as Label

		if i < keyboard_note_progress:
			style.bg_color = Color(0.16, 0.78, 0.38, 0.94)
			style.border_color = Color(0.72, 1.0, 0.78, 0.86)
			if label != null:
				label.add_theme_color_override("font_color", Color(0.03, 0.08, 0.05))
		elif i == keyboard_note_progress:
			style.bg_color = Color(0.18, 0.64, 0.94, 0.96)
			style.border_color = Color(0.86, 0.98, 1.0, 0.96)
			if label != null:
				label.add_theme_color_override("font_color", Color.WHITE)
		else:
			style.bg_color = Color(0.05, 0.07, 0.12, 0.92)
			style.border_color = Color(1.0, 1.0, 1.0, 0.22)
			if label != null:
				label.add_theme_color_override("font_color", Color(0.80, 0.88, 0.95))

		key_box.add_theme_stylebox_override("panel", style)


func _clear_keyboard_note() -> void:
	current_keyboard_note = {}
	keyboard_note_progress = 0
	keyboard_note_created_at = 0.0
	keyboard_note_lifetime = 1.0
	_clear_keyboard_note_prompt()


func _clear_keyboard_note_prompt() -> void:
	if keyboard_prompt_panel != null and is_instance_valid(keyboard_prompt_panel):
		keyboard_prompt_panel.queue_free()
	keyboard_prompt_panel = null


func _spawn_hit_particles(screen_position: Vector2, color: Color) -> void:
	var particles := hit_particles_script.new() as HitParticles
	particles.position = screen_position
	effects_layer.add_child(particles)
	particles.configure(color, 20)


func _play_error_flash() -> void:
	flash_overlay.color = Color(1.0, 0.12, 0.09, 0.24)
	var tween := create_tween()
	tween.tween_property(flash_overlay, "color", Color(1.0, 0.12, 0.09, 0.0), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _fade_out() -> void:
	var transition := get_node_or_null("Transition")
	if transition != null and transition.has_method("fade_out"):
		await transition.fade_out()


func _switch_to_scene(scene: Node) -> void:
	var tree := get_tree()
	var current := tree.current_scene
	tree.root.add_child(scene)
	tree.current_scene = scene
	if current != null:
		current.queue_free()
