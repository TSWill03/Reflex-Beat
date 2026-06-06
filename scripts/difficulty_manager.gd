extends RefCounted
class_name DifficultyManager

const TARGETS_PER_LEVEL := 10
const INITIAL_RADIUS := 48.0
const MIN_RADIUS := 24.0
const INITIAL_LIFETIME := 1.4
const MIN_LIFETIME := 0.65
const INITIAL_SPAWN_INTERVAL := 0.8
const MIN_SPAWN_INTERVAL := 0.25

var level := 1


func register_hit(total_hits: int) -> bool:
	var next_level := int(total_hits / TARGETS_PER_LEVEL) + 1
	if next_level > level:
		level = next_level
		return true
	return false


func get_target_radius() -> float:
	return max(MIN_RADIUS, INITIAL_RADIUS - float(level - 1) * 3.0)


func get_lifetime() -> float:
	return max(MIN_LIFETIME, INITIAL_LIFETIME - float(level - 1) * 0.08)


func get_spawn_interval() -> float:
	return max(MIN_SPAWN_INTERVAL, INITIAL_SPAWN_INTERVAL - float(level - 1) * 0.055)
