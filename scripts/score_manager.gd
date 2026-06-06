extends RefCounted
class_name ScoreManager

const PERFECT_LIMIT := 0.25
const GREAT_LIMIT := 0.50
const GOOD_LIMIT := 0.85

var score := 0
var hits := 0
var errors := 0
var misses := 0
var combo := 0
var max_combo := 0
var total_reaction_time := 0.0


func register_hit(reaction_time: float) -> Dictionary:
	var rating := "RUIM"
	var base_points := 50

	# A nota do clique depende do tempo desde a criação do alvo.
	if reaction_time <= PERFECT_LIMIT:
		rating = "PERFEITO"
		base_points = 300
	elif reaction_time <= GREAT_LIMIT:
		rating = "ÓTIMO"
		base_points = 200
	elif reaction_time <= GOOD_LIMIT:
		rating = "BOM"
		base_points = 100

	hits += 1
	combo += 1
	max_combo = max(max_combo, combo)
	total_reaction_time += reaction_time

	# O bônus usa o combo já atualizado pelo acerto atual.
	var earned_points := base_points + combo * 5
	score += earned_points

	return {
		"rating": rating,
		"base_points": base_points,
		"earned_points": earned_points,
		"reaction_time": reaction_time,
	}


func register_error() -> void:
	errors += 1
	combo = 0


func register_miss() -> void:
	misses += 1
	combo = 0


func get_total_actions() -> int:
	return hits + errors + misses


func get_accuracy() -> float:
	var total := get_total_actions()
	if total == 0:
		return 0.0
	return (float(hits) / float(total)) * 100.0


func get_average_reaction_time() -> float:
	if hits == 0:
		return 0.0
	return total_reaction_time / float(hits)
