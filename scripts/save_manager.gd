extends Node

const SAVE_PATH := "user://reflex_beat_save.json"

var save_data := {
	"high_score": 0,
	"best_accuracy": 0.0,
	"max_combo": 0,
	"best_training_avg_reaction": 0.0,
}


func _ready() -> void:
	load_game()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return

	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	for key in save_data.keys():
		if parsed.has(key):
			save_data[key] = parsed[key]


func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(save_data, "\t"))


func register_match(final_score: int, final_accuracy: float, final_combo: int) -> void:
	save_data["high_score"] = max(int(save_data["high_score"]), final_score)
	save_data["best_accuracy"] = max(float(save_data["best_accuracy"]), final_accuracy)
	save_data["max_combo"] = max(int(save_data["max_combo"]), final_combo)
	save_game()


func register_training_result(avg_reaction: float) -> void:
	if avg_reaction <= 0.0:
		return

	var current_best := float(save_data["best_training_avg_reaction"])
	if current_best <= 0.0 or avg_reaction < current_best:
		save_data["best_training_avg_reaction"] = avg_reaction
		save_game()


func get_high_score() -> int:
	return int(save_data["high_score"])


func get_best_accuracy() -> float:
	return float(save_data["best_accuracy"])


func get_saved_max_combo() -> int:
	return int(save_data["max_combo"])


func get_best_training_avg_reaction() -> float:
	return float(save_data["best_training_avg_reaction"])
