extends Node2D
class_name HitParticles

var particles: Array[Dictionary] = []
var particle_color := Color(0.6, 1.0, 0.75)
var lifetime := 0.48
var elapsed_time := 0.0
var rng := RandomNumberGenerator.new()


func configure(color: Color, amount: int = 18) -> void:
	particle_color = color
	particles.clear()
	rng.randomize()

	for i in range(amount):
		var angle := rng.randf_range(0.0, TAU)
		var speed := rng.randf_range(90.0, 230.0)
		particles.append({
			"velocity": Vector2.RIGHT.rotated(angle) * speed,
			"radius": rng.randf_range(2.5, 5.5),
		})


func _process(delta: float) -> void:
	elapsed_time += delta
	if elapsed_time >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress: float = clamp(elapsed_time / lifetime, 0.0, 1.0)
	var alpha := 1.0 - progress

	for particle in particles:
		var velocity := particle["velocity"] as Vector2
		var radius := float(particle["radius"])
		var position := velocity * elapsed_time
		var color := Color(particle_color.r, particle_color.g, particle_color.b, alpha)
		draw_circle(position, max(1.0, radius * alpha), color)
