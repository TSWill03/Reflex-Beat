extends Control

var summary := {}

@onready var score_label: Label = $CenterContainer/Panel/VBox/ScoreLabel
@onready var record_label: Label = $CenterContainer/Panel/VBox/RecordLabel
@onready var accuracy_label: Label = $CenterContainer/Panel/VBox/AccuracyLabel
@onready var hits_label: Label = $CenterContainer/Panel/VBox/HitsLabel
@onready var errors_label: Label = $CenterContainer/Panel/VBox/ErrorsLabel
@onready var misses_label: Label = $CenterContainer/Panel/VBox/MissesLabel
@onready var combo_label: Label = $CenterContainer/Panel/VBox/ComboLabel
@onready var retry_button: Button = $CenterContainer/Panel/VBox/Buttons/RetryButton
@onready var menu_button: Button = $CenterContainer/Panel/VBox/Buttons/MenuButton


func _ready() -> void:
	retry_button.pressed.connect(_play_again)
	menu_button.pressed.connect(_back_to_menu)
	_apply_style()
	_refresh_labels()


func _refresh_labels() -> void:
	score_label.text = "Pontuação final: %d" % int(summary.get("score", 0))
	record_label.text = "Recorde: %d" % int(summary.get("record", 0))
	accuracy_label.text = "Precisão final: %.1f%%" % float(summary.get("accuracy", 0.0))
	hits_label.text = "Acertos: %d" % int(summary.get("hits", 0))
	errors_label.text = "Erros: %d" % int(summary.get("errors", 0))
	misses_label.text = "Misses: %d" % int(summary.get("misses", 0))
	combo_label.text = "Maior combo: %d" % int(summary.get("max_combo", 0))


func _play_again() -> void:
	AudioManager.play_menu_blip()
	await _fade_out()
	var packed_scene := load("res://scenes/Game.tscn") as PackedScene
	var game = packed_scene.instantiate()
	game.training_mode = false
	_switch_to_scene(game)


func _back_to_menu() -> void:
	AudioManager.play_menu_blip()
	await _fade_out()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _switch_to_scene(scene: Node) -> void:
	var tree := get_tree()
	var current := tree.current_scene
	tree.root.add_child(scene)
	tree.current_scene = scene
	if current != null:
		current.queue_free()


func _apply_style() -> void:
	var panel := $CenterContainer/Panel as PanelContainer
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.05, 0.09, 0.9)
	panel_style.border_color = Color(0.20, 0.72, 1.0, 0.42)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	panel_style.shadow_size = 18
	panel.add_theme_stylebox_override("panel", panel_style)

	for button in [retry_button, menu_button]:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.10, 0.37, 0.62)
		normal.border_color = Color(0.45, 0.86, 1.0, 0.46)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(7)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.15, 0.58, 0.88)
		hover.border_color = Color(0.80, 0.96, 1.0, 0.82)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Color(0.06, 0.28, 0.48)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", pressed)
		button.add_theme_color_override("font_color", Color.WHITE)


func _fade_out() -> void:
	var transition := get_node_or_null("Transition")
	if transition != null and transition.has_method("fade_out"):
		await transition.fade_out()
