extends Control

const INITIAL_LIFE := 100
const WRONG_CLICK_DAMAGE := 8
const MISS_DAMAGE := 12
const HIT_HEAL := 1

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


func _ready() -> void:
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SaveManager.load_game()

	spawn_timer.timeout.connect(_spawn_target)
	hud.back_to_menu_requested.connect(_return_to_menu)
	hud.set_training_mode(training_mode)
	_setup_music_stage()
	_update_hud()
	if not uses_audio_analysis:
		_schedule_next_target(0.15)


func _unhandled_input(event: InputEvent) -> void:
	if not game_running:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if current_target == null:
			return
		# Area2D input can arrive after unhandled input, so give the active circle first chance.
		if current_target.handle_click(get_viewport(), event.position):
			return
		_register_wrong_click(event.position)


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


func _on_target_hit(target_node: Target, reaction_time: float, hit_position: Vector2) -> void:
	if target_node != current_target or not game_running:
		return

	current_target = null
	var result := score_manager.register_hit(reaction_time)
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


func _check_game_over_or_continue() -> void:
	if not training_mode and current_life <= 0:
		_finish_game()
		return

	if current_target == null:
		_schedule_next_target(_get_spawn_interval())


func _apply_life_damage(amount: int) -> void:
	current_life = maxi(0, current_life - amount)


func _setup_music_stage() -> void:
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
	uses_audio_analysis = AudioManager.play_music_stage(selected_song, selected_difficulty)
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


func _finish_game() -> void:
	game_running = false
	spawn_timer.stop()
	_disconnect_music_beat_signal()
	AudioManager.stop_music_stage()
	if is_instance_valid(current_target):
		current_target.queue_free()
	current_target = null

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
	AudioManager.play_menu_blip()
	await _fade_out()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _schedule_next_target(delay: float) -> void:
	if not game_running or uses_audio_analysis:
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
