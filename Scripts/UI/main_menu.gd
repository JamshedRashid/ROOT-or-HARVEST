extends Control

const SAVE_PATH := "user://savegame.json"
const GAME_SCENE_PATH := "res://Scenes/Game/main.tscn"
const VALLEY_SCENE_PATH := "res://Scenes/Multiplayer/FriendsValley.tscn"
# Overridable for isolated menu checks; ordinary play always uses the existing save.
var save_path := SAVE_PATH
var gameplay_settings: InGameSettings
var presentation: HarvestMenuPresentation
var new_game_button: Button
var continue_button: Button
var friends_button: Button
var settings_button: Button
var new_game_confirmation: ConfirmationDialog

func _ready() -> void:
	GameSettings.audio()
	presentation = HarvestMenuPresentation.new()
	add_child(presentation)
	new_game_button = presentation.new_game_button
	continue_button = presentation.continue_button
	friends_button = presentation.friends_button
	settings_button = presentation.settings_button
	continue_button.disabled = not FileAccess.file_exists(save_path)
	presentation.set_has_save(not continue_button.disabled)
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	friends_button.pressed.connect(_on_friends_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	new_game_confirmation = ConfirmationDialog.new()
	new_game_confirmation.title = "Start a new town?"
	new_game_confirmation.dialog_text = "This replaces your saved town. Continue your town instead to keep your progress."
	new_game_confirmation.ok_button_text = "Start new town"
	new_game_confirmation.cancel_button_text = "Keep my town"
	add_child(new_game_confirmation)
	new_game_confirmation.confirmed.connect(_start_new_game)
	gameplay_settings = InGameSettings.new()
	gameplay_settings.main_menu_mode = true
	add_child(gameplay_settings)

func _on_new_game_pressed() -> void:
	if FileAccess.file_exists(save_path):
		new_game_confirmation.popup_centered(Vector2i(mini(440, int(size.x) - 32), 160))
	else:
		_start_new_game()

func _start_new_game() -> void:
	if FileAccess.file_exists(save_path):
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		if error != OK:
			push_error("Could not replace the previous town save.")
			return
	get_tree().change_scene_to_file(GAME_SCENE_PATH)

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)

func _on_friends_pressed() -> void:
	get_tree().change_scene_to_file(VALLEY_SCENE_PATH)

func _on_settings_pressed() -> void:
	gameplay_settings.open()
