extends CanvasLayer

signal back_to_menu_requested

@onready var top_bar: PanelContainer = $Root/TopBar
@onready var score_label: Label = $Root/TopBar/HBox/ScoreLabel
@onready var life_box: VBoxContainer = $Root/TopBar/HBox/LifeBox
@onready var life_label: Label = $Root/TopBar/HBox/LifeBox/LifeLabel
@onready var life_bar: ProgressBar = $Root/TopBar/HBox/LifeBox/LifeBar
@onready var combo_label: Label = $Root/TopBar/HBox/ComboLabel
@onready var accuracy_label: Label = $Root/TopBar/HBox/AccuracyLabel
@onready var level_label: Label = $Root/TopBar/HBox/LevelLabel
@onready var record_label: Label = $Root/TopBar/HBox/RecordLabel
@onready var mode_label: Label = $Root/TopBar/HBox/ModeLabel
@onready var menu_button: Button = $Root/TopBar/HBox/MenuButton
@onready var stage_panel: PanelContainer = $Root/StagePanel
@onready var stage_label: Label = $Root/StagePanel/Margin/StageLabel
@onready var training_panel: PanelContainer = $Root/TrainingPanel
@onready var training_label: Label = $Root/TrainingPanel/Margin/TrainingLabel

var training_mode := false


func _ready() -> void:
	menu_button.pressed.connect(_on_menu_button_pressed)
	_apply_style()


func set_training_mode(enabled: bool) -> void:
	training_mode = enabled
	life_box.visible = not training_mode
	training_panel.visible = training_mode
	mode_label.text = "Treino" if training_mode else "Clássico"


func set_stage_info(song: Dictionary, difficulty: Dictionary) -> void:
	var has_stage := not song.is_empty()
	stage_panel.visible = has_stage
	if not has_stage:
		return

	mode_label.text = String(difficulty.get("name", "Normal"))
	stage_label.text = "%s - %s    BPM %.0f    %s" % [
		String(song.get("artist", "Autor")),
		String(song.get("title", "Música")),
		float(song.get("bpm", 120.0)),
		String(difficulty.get("name", "Normal")),
	]


func update_stats(score_manager: ScoreManager, difficulty_manager: DifficultyManager, current_life: int, record: int) -> void:
	score_label.text = "Pontos: %d" % score_manager.score
	life_label.text = "Vida: %d" % current_life
	life_bar.value = clamp(current_life, 0, 100)
	combo_label.text = "Combo: %d" % score_manager.combo
	accuracy_label.text = "Precisão: %.1f%%" % score_manager.get_accuracy()
	level_label.text = "Nível: %d" % difficulty_manager.level
	record_label.text = "Recorde: %d" % max(record, score_manager.score)

	var average := score_manager.get_average_reaction_time()
	training_label.text = "Tempo médio: %.3fs    Acertos: %d    Erros: %d    Misses: %d    Precisão: %.1f%%" % [
		average,
		score_manager.hits,
		score_manager.errors,
		score_manager.misses,
		score_manager.get_accuracy(),
	]


func _on_menu_button_pressed() -> void:
	back_to_menu_requested.emit()


func _apply_style() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.05, 0.09, 0.86)
	panel_style.border_color = Color(0.20, 0.72, 1.0, 0.42)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	top_bar.add_theme_stylebox_override("panel", panel_style)

	var training_style := panel_style.duplicate() as StyleBoxFlat
	training_style.bg_color = Color(0.05, 0.07, 0.12, 0.82)
	training_panel.add_theme_stylebox_override("panel", training_style)
	stage_panel.add_theme_stylebox_override("panel", training_style)
	_style_life_bar()

	for node in get_tree().get_nodes_in_group("hud_buttons"):
		if node is Button:
			_style_button(node as Button)
	_style_button(menu_button)


func _style_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.37, 0.62)
	normal.border_color = Color(0.45, 0.86, 1.0, 0.42)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.58, 0.88)
	hover.border_color = Color(0.80, 0.96, 1.0, 0.78)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.06, 0.28, 0.48)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color.WHITE)


func _style_life_bar() -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.08, 0.10, 0.15, 0.92)
	background.border_color = Color(1.0, 1.0, 1.0, 0.16)
	background.set_border_width_all(1)
	background.set_corner_radius_all(5)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.20, 0.92, 0.56)
	fill.set_corner_radius_all(5)

	life_bar.add_theme_stylebox_override("background", background)
	life_bar.add_theme_stylebox_override("fill", fill)
