extends Control

@onready var author_option: OptionButton = $CenterContainer/Panel/Margin/VBox/AuthorOption
@onready var song_list: ItemList = $CenterContainer/Panel/Margin/VBox/Content/SongList
@onready var details_label: RichTextLabel = $CenterContainer/Panel/Margin/VBox/Content/Right/Details
@onready var easy_button: Button = $CenterContainer/Panel/Margin/VBox/Content/Right/DifficultyButtons/EasyButton
@onready var normal_button: Button = $CenterContainer/Panel/Margin/VBox/Content/Right/DifficultyButtons/NormalButton
@onready var hard_button: Button = $CenterContainer/Panel/Margin/VBox/Content/Right/DifficultyButtons/HardButton
@onready var impossible_button: Button = $CenterContainer/Panel/Margin/VBox/Content/Right/DifficultyButtons/ImpossibleButton
@onready var import_button: Button = $CenterContainer/Panel/Margin/VBox/Footer/ImportButton
@onready var back_button: Button = $CenterContainer/Panel/Margin/VBox/Footer/BackButton

var current_songs: Array = []
var selected_song_id := ""
var pending_import_path := ""
var file_dialog: FileDialog = null
var import_dialog: ConfirmationDialog = null
var title_edit: LineEdit = null
var import_author_option: OptionButton = null
var new_author_label: Label = null
var new_author_edit: LineEdit = null
var bpm_spin: SpinBox = null
var file_label: Label = null


func _ready() -> void:
	_apply_screen_style()
	_create_import_dialogs()
	author_option.item_selected.connect(_on_author_selected)
	song_list.item_selected.connect(_on_song_selected)
	easy_button.pressed.connect(_start_stage.bind("easy"))
	normal_button.pressed.connect(_start_stage.bind("normal"))
	hard_button.pressed.connect(_start_stage.bind("hard"))
	impossible_button.pressed.connect(_start_stage.bind("impossible"))
	import_button.pressed.connect(_open_import_file_dialog)
	back_button.pressed.connect(_back_to_menu)
	_populate_authors()


func _populate_authors() -> void:
	author_option.clear()
	var authors := SongLibrary.get_authors()
	for author in authors:
		author_option.add_item(author)

	_refresh_import_author_options()

	if authors.is_empty():
		details_label.text = "Nenhuma música cadastrada."
		return

	author_option.select(0)
	_on_author_selected(0)


func _on_author_selected(index: int) -> void:
	var author := author_option.get_item_text(index)
	current_songs = SongLibrary.get_songs_by_author(author)
	song_list.clear()

	for song in current_songs:
		var custom_marker := "    [Importada]" if bool(song.get("custom", false)) else ""
		song_list.add_item("%s    %.0f BPM%s" % [String(song["title"]), float(song["bpm"]), custom_marker])

	if current_songs.is_empty():
		selected_song_id = ""
		details_label.text = "Este autor ainda não tem músicas."
		return

	song_list.select(0)
	_on_song_selected(0)


func _on_song_selected(index: int) -> void:
	if index < 0 or index >= current_songs.size():
		return

	var song: Dictionary = current_songs[index]
	selected_song_id = String(song["id"])
	var source_text := "Fonte: procedural/autoral"
	if bool(song.get("custom", false)):
		source_text = "Fonte: arquivo importado\nArquivo: %s" % String(song.get("file_path", ""))
	if bool(song.get("uses_osu_beatmap", false)):
		var counts: Dictionary = song.get("object_counts", {})
		source_text = "Fonte: beatmap osu!\nTitulo: %s\nArtista: %s\nCriador: %s\nDificuldade: %s\nMapa: %s\nAudio: %s\nObjetos: %d circulos, %d sliders, %d spinners\nAdaptacao: %s" % [
			String(song.get("title", "")),
			String(song.get("artist", "")),
			String(song.get("beatmap_creator", "")),
			String(song.get("beatmap_version", "")),
			String(song.get("beatmap_path", "")),
			String(song.get("file_path", "")),
			int(counts.get("circle", 0)),
			int(counts.get("slider", 0)),
			int(counts.get("spinner", 0)),
			String(song.get("adaptation_label", "Circulos = Mouse | Sliders = WASD | Spinners = Espaco")),
		]

	var import_note := "Musicas importadas tocam o arquivo real e geram alvos por analise de energia/batida do audio. O BPM fica como fallback."
	if bool(song.get("uses_osu_beatmap", false)):
		import_note = "Beatmaps .osu usam a timeline do mapa: circulos ficam no mouse; sliders e spinners viram sequencias WASD."

	details_label.text = "[b]%s[/b]\nAutor: %s\nBPM/fallback: %.0f\nDuração de teste: %.0fs\n%s\n\nDificuldades geradas automaticamente:\n- Fácil\n- Normal\n- Difícil\n- Impossível\n\nMúsicas importadas tocam o arquivo real e geram alvos por análise de energia/batida do áudio. O BPM fica como fallback." % [
		String(song["title"]),
		String(song["artist"]),
		float(song["bpm"]),
		float(song["duration"]),
		source_text,
	]
	if bool(song.get("uses_osu_beatmap", false)):
		var warnings: Array = song.get("warnings", [])
		var warning_text := ""
		if not warnings.is_empty():
			warning_text = "\n\nAvisos:\n- " + "\n- ".join(warnings)
		details_label.text = "[b]%s[/b]\nAutor: %s\nBPM/fallback: %.0f\nDuracao de teste: %.0fs\n%s\n\nDificuldades geradas automaticamente:\n- Facil\n- Normal\n- Dificil\n- Impossivel\n\n%s" % [
			String(song["title"]),
			String(song["artist"]),
			float(song["bpm"]),
			float(song["duration"]),
			source_text,
			import_note + warning_text,
		]


func _start_stage(difficulty_id: String) -> void:
	if selected_song_id.is_empty():
		return

	AudioManager.play_menu_blip()
	await _fade_out()
	var packed_scene := load("res://scenes/Game.tscn") as PackedScene
	var game = packed_scene.instantiate()
	game.training_mode = false
	game.selected_song_id = selected_song_id
	game.selected_difficulty_id = difficulty_id
	_switch_to_scene(game)


func _create_import_dialogs() -> void:
	file_dialog = FileDialog.new()
	file_dialog.title = "Escolher musica ou beatmap"
	file_dialog.title = "Escolher música"
	file_dialog.title = "Escolher musica ou beatmap"
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray([
		"*.osu ; osu! beatmap",
		"*.osz ; osu! package",
		"*.mp3 ; MP3",
		"*.ogg, *.oga ; Ogg Vorbis",
		"*.wav ; WAV",
	])
	file_dialog.file_selected.connect(_on_import_file_selected)
	add_child(file_dialog)

	import_dialog = ConfirmationDialog.new()
	import_dialog.title = "Importar música"
	import_dialog.ok_button_text = "Salvar"
	import_dialog.cancel_button_text = "Cancelar"
	import_dialog.confirmed.connect(_save_imported_song)
	add_child(import_dialog)

	var form := VBoxContainer.new()
	form.custom_minimum_size = Vector2(460, 0)
	form.add_child(_make_form_label("Arquivo selecionado"))
	file_label = _make_form_label("Nenhum arquivo.")
	file_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(file_label)

	form.add_child(_make_form_label("Titulo"))
	title_edit = LineEdit.new()
	title_edit.placeholder_text = "Nome da música"
	form.add_child(title_edit)

	form.add_child(_make_form_label("Autor"))
	import_author_option = OptionButton.new()
	import_author_option.item_selected.connect(_on_import_author_selected)
	form.add_child(import_author_option)

	new_author_label = _make_form_label("Novo autor")
	form.add_child(new_author_label)
	new_author_edit = LineEdit.new()
	new_author_edit.placeholder_text = "Nome do novo autor"
	form.add_child(new_author_edit)
	_refresh_import_author_options("Importadas")

	form.add_child(_make_form_label("BPM fallback"))
	bpm_spin = SpinBox.new()
	bpm_spin.min_value = 40.0
	bpm_spin.max_value = 260.0
	bpm_spin.step = 1.0
	bpm_spin.value = 120.0
	form.add_child(bpm_spin)

	import_dialog.add_child(form)


func _make_form_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	return label


func _open_import_file_dialog() -> void:
	file_dialog.popup_centered_ratio(0.72)


func _on_import_file_selected(path: String) -> void:
	var extension := path.get_extension().to_lower()
	if extension == "osu" or extension == "osz":
		_save_imported_beatmap(path)
		return

	pending_import_path = path
	title_edit.text = path.get_file().get_basename()
	_refresh_import_author_options("Importadas")
	bpm_spin.value = 120.0
	file_label.text = path
	import_dialog.popup_centered()


func _save_imported_song() -> void:
	if pending_import_path.is_empty():
		return

	var song := SongLibrary.add_custom_song(title_edit.text, _get_import_author_name(), float(bpm_spin.value), pending_import_path)
	_populate_authors()
	_select_song(song)
	_refresh_import_author_options(String(song.get("artist", "")))


func _save_imported_osu(path: String) -> void:
	_save_imported_beatmap(path)


func _save_imported_beatmap(path: String) -> void:
	var result := SongLibrary.import_beatmap(path)
	var songs: Array = result.get("songs", [])
	if songs.is_empty():
		details_label.text = String(result.get("error", "Nao foi possivel importar este beatmap."))
		return

	var song := (songs[0] as Dictionary)
	_populate_authors()
	_select_song(song)
	_refresh_import_author_options(String(song.get("artist", "")))
	var warnings: Array = result.get("warnings", [])
	if not warnings.is_empty():
		details_label.text += "\n\nAvisos:\n- " + "\n- ".join(warnings)


func _select_song(song: Dictionary) -> void:
	var author := String(song.get("artist", ""))
	for i in range(author_option.get_item_count()):
		if author_option.get_item_text(i) == author:
			author_option.select(i)
			_on_author_selected(i)
			break

	var song_id := String(song.get("id", ""))
	for i in range(current_songs.size()):
		if String(current_songs[i].get("id", "")) == song_id:
			song_list.select(i)
			_on_song_selected(i)
			break


func _refresh_import_author_options(preferred_author: String = "") -> void:
	if import_author_option == null:
		return

	var resolved_author := ""
	if not preferred_author.strip_edges().is_empty():
		resolved_author = SongLibrary.resolve_author_name(preferred_author)

	import_author_option.clear()
	var authors := SongLibrary.get_authors()
	var selected_index := 0
	for i in range(authors.size()):
		var author := String(authors[i])
		import_author_option.add_item(author)
		if not resolved_author.is_empty() and author == resolved_author:
			selected_index = i

	var new_author_index := import_author_option.get_item_count()
	import_author_option.add_item("+ Novo autor")
	if not resolved_author.is_empty() and not authors.has(resolved_author):
		selected_index = new_author_index
		new_author_edit.text = resolved_author

	import_author_option.select(selected_index)
	_on_import_author_selected(selected_index)


func _on_import_author_selected(index: int) -> void:
	if import_author_option == null or new_author_label == null or new_author_edit == null:
		return

	var is_new_author := index == import_author_option.get_item_count() - 1
	new_author_label.visible = is_new_author
	new_author_edit.visible = is_new_author
	if is_new_author and new_author_edit.text.strip_edges().is_empty():
		new_author_edit.text = "Importadas"


func _get_import_author_name() -> String:
	if import_author_option == null or import_author_option.get_item_count() == 0:
		return "Importadas"

	var selected_index := import_author_option.selected
	var is_new_author := selected_index == import_author_option.get_item_count() - 1
	if is_new_author:
		return new_author_edit.text

	return import_author_option.get_item_text(selected_index)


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


func _apply_screen_style() -> void:
	var panel := $CenterContainer/Panel as PanelContainer
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.05, 0.09, 0.90)
	panel_style.border_color = Color(0.17, 0.73, 1.0, 0.36)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	panel_style.shadow_size = 18
	panel.add_theme_stylebox_override("panel", panel_style)

	_style_button(easy_button)
	_style_button(normal_button)
	_style_button(hard_button)
	_style_button(impossible_button)
	_style_button(import_button)
	_style_button(back_button)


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
	button.add_theme_font_size_override("font_size", 17)


func _fade_out() -> void:
	var transition := get_node_or_null("Transition")
	if transition != null and transition.has_method("fade_out"):
		await transition.fade_out()
