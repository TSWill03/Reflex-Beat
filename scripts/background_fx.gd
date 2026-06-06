extends Control

@export var accent_color := Color(0.12, 0.72, 1.0)
@export var secondary_color := Color(0.85, 0.24, 1.0)

var elapsed_time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	elapsed_time += delta
	queue_redraw()


func _draw() -> void:
	var viewport_size := get_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	_draw_gradient(viewport_size)
	_draw_soft_orbits(viewport_size)
	_draw_grid(viewport_size)


func _draw_gradient(viewport_size: Vector2) -> void:
	var top_color := Color(0.010, 0.014, 0.030)
	var bottom_color := Color(0.030, 0.045, 0.080)
	var stripe_count := 56
	var stripe_height := viewport_size.y / float(stripe_count)

	for i in range(stripe_count):
		var t := float(i) / float(stripe_count - 1)
		var color := top_color.lerp(bottom_color, t)
		draw_rect(Rect2(Vector2(0.0, stripe_height * i), Vector2(viewport_size.x, stripe_height + 1.0)), color)


func _draw_soft_orbits(viewport_size: Vector2) -> void:
	var largest_side: float = max(viewport_size.x, viewport_size.y)
	var drift: float = sin(elapsed_time * 0.55) * 18.0
	var center_a := Vector2(viewport_size.x * 0.18 + drift, viewport_size.y * 0.24)
	var center_b := Vector2(viewport_size.x * 0.82 - drift, viewport_size.y * 0.76)

	draw_circle(center_a, largest_side * 0.28, Color(accent_color.r, accent_color.g, accent_color.b, 0.055))
	draw_circle(center_b, largest_side * 0.24, Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.045))
	draw_arc(center_a, largest_side * 0.16, 0.0, TAU, 96, Color(accent_color.r, accent_color.g, accent_color.b, 0.16), 2.0, true)
	draw_arc(center_b, largest_side * 0.13, 0.0, TAU, 96, Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.13), 2.0, true)


func _draw_grid(viewport_size: Vector2) -> void:
	var step := 72.0
	var line_color := Color(0.55, 0.78, 1.0, 0.045)
	var offset: float = fmod(elapsed_time * 8.0, step)

	var x := -step + offset
	while x < viewport_size.x + step:
		draw_line(Vector2(x, 0.0), Vector2(x + viewport_size.y * 0.35, viewport_size.y), line_color, 1.0)
		x += step

	var y := -step + offset
	while y < viewport_size.y + step:
		draw_line(Vector2(0.0, y), Vector2(viewport_size.x, y + viewport_size.x * 0.12), line_color, 1.0)
		y += step
