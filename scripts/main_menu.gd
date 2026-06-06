extends Control


func _ready() -> void:
	_apply_screen_style()
	_connect_named_button("PlayButton", Callable(self, "_start_game").bind(false))
	_connect_named_button("MusicButton", Callable(self, "_open_scene").bind("res://scenes/MusicSelect.tscn"))
	_connect_named_button("TrainingButton", Callable(self, "_start_game").bind(true))
	_connect_named_button("HowToPlayButton", Callable(self, "_open_scene").bind("res://scenes/HowToPlay.tscn"))
	_connect_named_button("CreditsButton", Callable(self, "_open_scene").bind("res://scenes/Credits.tscn"))
	_connect_named_button("QuitButton", Callable(self, "_quit_game"))
	_connect_named_button("BackButton", Callable(self, "_open_scene").bind("res://scenes/MainMenu.tscn"))


func _start_game(is_training: bool) -> void:
	AudioManager.play_menu_blip()
	await _fade_out()
	var packed_scene := load("res://scenes/Game.tscn") as PackedScene
	var game = packed_scene.instantiate()
	game.training_mode = is_training
	_switch_to_scene(game)


func _open_scene(path: String) -> void:
	AudioManager.play_menu_blip()
	await _fade_out()
	get_tree().change_scene_to_file(path)


func _quit_game() -> void:
	await _fade_out()
	get_tree().quit()


func _switch_to_scene(scene: Node) -> void:
	var tree := get_tree()
	var current := tree.current_scene
	tree.root.add_child(scene)
	tree.current_scene = scene
	if current != null:
		current.queue_free()


func _connect_named_button(button_name: String, callback: Callable) -> void:
	var button := find_child(button_name, true, false) as Button
	if button != null:
		button.pressed.connect(callback)


func _apply_screen_style() -> void:
	for child in _collect_buttons(self):
		_style_button(child)

	var panel := find_child("Panel", true, false) as PanelContainer
	if panel != null:
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = Color(0.04, 0.05, 0.09, 0.88)
		panel_style.border_color = Color(0.17, 0.73, 1.0, 0.35)
		panel_style.set_border_width_all(1)
		panel_style.set_corner_radius_all(8)
		panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		panel_style.shadow_size = 18
		panel.add_theme_stylebox_override("panel", panel_style)


func _collect_buttons(root: Node) -> Array[Button]:
	var buttons: Array[Button] = []
	for child in root.get_children():
		if child is Button:
			buttons.append(child as Button)
		buttons.append_array(_collect_buttons(child))
	return buttons


func _style_button(button: Button) -> void:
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
	button.add_theme_font_size_override("font_size", 18)


func _fade_out() -> void:
	var transition := get_node_or_null("Transition")
	if transition != null and transition.has_method("fade_out"):
		await transition.fade_out()
