extends Area2D
class_name Target

signal hit(target, reaction_time, hit_position)
signal expired(target, miss_position)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var radius := 48.0
var lifetime := 1.4
var created_at := 0.0
var target_color := Color(0.2, 0.85, 1.0)
var active := true
var expired_emitted := false


func _ready() -> void:
	input_pickable = true
	created_at = Time.get_ticks_msec() / 1000.0
	_apply_radius()
	scale = Vector2(0.65, 0.65)
	modulate.a = 0.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.10)


func configure(new_radius: float, new_lifetime: float, new_color: Color) -> void:
	radius = new_radius
	lifetime = new_lifetime
	target_color = new_color
	created_at = Time.get_ticks_msec() / 1000.0
	active = true
	expired_emitted = false
	input_pickable = true
	_apply_radius()
	queue_redraw()


func _process(_delta: float) -> void:
	if not active:
		return

	var elapsed := _get_elapsed_time()
	if elapsed >= lifetime:
		_expire()
		return

	queue_redraw()


func _draw() -> void:
	var progress: float = clamp(_get_elapsed_time() / lifetime, 0.0, 1.0)
	var pulse := 1.0 + sin(_get_elapsed_time() * TAU * 2.5) * 0.035
	var approach_radius: float = lerp(radius * 2.35, radius * 1.03, progress)
	var approach_alpha: float = lerp(0.38, 1.0, progress)

	draw_circle(Vector2.ZERO, radius * 1.18 * pulse, Color(target_color.r, target_color.g, target_color.b, 0.18))
	draw_circle(Vector2.ZERO, radius, target_color.darkened(0.22))
	draw_circle(Vector2.ZERO, radius * 0.74 * pulse, target_color)
	draw_circle(Vector2.ZERO, radius * 0.24, Color(1.0, 1.0, 1.0, 0.90))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(1.0, 1.0, 1.0, 0.85), 3.0, true)
	draw_arc(Vector2.ZERO, approach_radius, 0.0, TAU, 128, Color(target_color.r, target_color.g, target_color.b, approach_alpha), 7.0, true)
	draw_arc(Vector2.ZERO, approach_radius * 0.96, 0.0, TAU, 128, Color(1.0, 1.0, 1.0, approach_alpha * 0.40), 2.0, true)


func _input_event(viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		handle_click(viewport, event.position)


func handle_click(viewport: Viewport, click_position: Vector2) -> bool:
	if not is_click_inside(click_position):
		return false

	viewport.set_input_as_handled()
	active = false
	input_pickable = false
	var reaction_time := _get_elapsed_time()
	hit.emit(self, reaction_time, global_position)
	_play_disappear(Color(0.55, 1.0, 0.65))
	return true


func is_click_inside(click_position: Vector2) -> bool:
	if not active:
		return false

	var local_position := to_local(click_position)
	return local_position.length() <= radius


func _expire() -> void:
	if expired_emitted:
		return
	expired_emitted = true
	active = false
	input_pickable = false
	expired.emit(self, global_position)
	_play_disappear(Color(1.0, 0.28, 0.32))


func _play_disappear(color: Color) -> void:
	target_color = color
	queue_redraw()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.35, 1.35), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.finished.connect(Callable(self, "queue_free"))


func _apply_radius() -> void:
	if collision_shape == null:
		return
	var shape := collision_shape.shape as CircleShape2D
	if shape == null:
		shape = CircleShape2D.new()
		collision_shape.shape = shape
	shape.radius = radius


func _get_elapsed_time() -> float:
	return (Time.get_ticks_msec() / 1000.0) - created_at
