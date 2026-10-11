extends Control


const SAVE_PATH: String = "user://savegame.json"
const GAME_SCENE_PATH: String = "res://Scenes/Game/main.tscn"
const SETTINGS_PATH: String = "user://settings.cfg"


@onready var menu_container: Control = $MenuContainer
@onready var new_game_button: Button = $MenuContainer/NewGameButton
@onready var continue_button: Button = $MenuContainer/ContinueButton
@onready var settings_button: Button = $MenuContainer/SettingsButton
@onready var new_game_confirmation: ConfirmationDialog = $NewGameConfirmation

@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var back_button: Button = $SettingsPanel/CenterContainer/VBoxContainer/BackButton
@onready var music_slider: HSlider = $SettingsPanel/CenterContainer/VBoxContainer/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $SettingsPanel/CenterContainer/VBoxContainer/SfxRow/SfxSlider
@onready var vibration_toggle: CheckButton = $SettingsPanel/CenterContainer/VBoxContainer/VibrationRow/VibrationToggle


var settings_are_loading: bool = false
var gameplay_settings: InGameSettings


func _ready() -> void:
	continue_button.disabled = not FileAccess.file_exists(SAVE_PATH)
	settings_panel.hide()
	new_game_button.text = "New Your Town"
	continue_button.text = "Continue Your Town"
	$MenuContainer/TitleLabel.text = "HARVEST"
	var friends := Button.new()
	friends.text = "Friends’ Valley"
	friends.custom_minimum_size = Vector2(300, 60)
	friends.add_theme_font_override("font", continue_button.get_theme_font("font"))
	friends.add_theme_font_size_override("font_size", 26)
	for state: String in ["normal", "hover", "pressed"]:
		friends.add_theme_stylebox_override(state, continue_button.get_theme_stylebox(state))
	menu_container.add_child(friends)
	menu_container.move_child(friends, 3)
	friends.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/Multiplayer/FriendsValley.tscn"))

	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	back_button.pressed.connect(_on_back_pressed)
	new_game_confirmation.confirmed.connect(_start_new_game)

	if not vibration_toggle.toggled.is_connected(_on_vibration_toggle_toggled):
		vibration_toggle.toggled.connect(_on_vibration_toggle_toggled)

	_load_settings()
	gameplay_settings = InGameSettings.new()
	gameplay_settings.main_menu_mode = true
	add_child(gameplay_settings)


func _on_new_game_pressed() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		new_game_confirmation.popup_centered()
	else:
		_start_new_game()


func _start_new_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var absolute_save_path: String = ProjectSettings.globalize_path(SAVE_PATH)
		var error: Error = DirAccess.remove_absolute(absolute_save_path)

		if error != OK:
			push_error("Could not delete the previous save file.")
			return

	get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_settings_pressed() -> void:
	gameplay_settings.open()


func _on_back_pressed() -> void:
	settings_panel.hide()
	menu_container.show()


func _on_music_slider_value_changed(value: float) -> void:
	_set_bus_volume("Music", value)

	if not settings_are_loading:
		_save_settings()


func _on_sfx_slider_value_changed(value: float) -> void:
	_set_bus_volume("SFX", value)

	if not settings_are_loading:
		_save_settings()


func _on_vibration_toggle_toggled(_enabled: bool) -> void:
	if not settings_are_loading:
		_save_settings()


func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		push_warning("Audio bus not found: " + bus_name)
		return

	if value <= 0.0:
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(
			bus_index,
			linear_to_db(value / 100.0)
		)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(GameSettings.path)

	config.set_value("audio", "music_volume", music_slider.value)
	config.set_value("audio", "sfx_volume", sfx_slider.value)
	config.set_value(
		"controls",
		"vibration",
		vibration_toggle.button_pressed
	)

	var error: Error = config.save(GameSettings.path)

	if error != OK:
		push_error("Could not save settings.")


func _load_settings() -> void:
	settings_are_loading = true

	var config := ConfigFile.new()
	var load_error: Error = config.load(GameSettings.path)

	if load_error == OK:
		music_slider.value = float(
			config.get_value("audio", "music_volume", 80.0)
		)
		sfx_slider.value = float(
			config.get_value("audio", "sfx_volume", 80.0)
		)
		vibration_toggle.button_pressed = bool(
			config.get_value("controls", "vibration", true)
		)
	else:
		music_slider.value = 80.0
		sfx_slider.value = 80.0
		vibration_toggle.button_pressed = true

	_set_bus_volume("Music", music_slider.value)
	_set_bus_volume("SFX", sfx_slider.value)

	settings_are_loading = false
