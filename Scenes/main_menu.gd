extends Control


const SAVE_PATH: String = "user://savegame.json"
const GAME_SCENE_PATH: String = "res://Scenes/main.tscn"

@onready var new_game_button: Button = $MenuContainer/NewGameButton
@onready var continue_button: Button = $MenuContainer/ContinueButton
@onready var settings_button: Button = $MenuContainer/SettingsButton
@onready var new_game_confirmation: ConfirmationDialog = $NewGameConfirmation


func _ready() -> void:
	continue_button.disabled = not FileAccess.file_exists(SAVE_PATH)

	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	new_game_confirmation.confirmed.connect(_start_new_game)


func _on_new_game_pressed() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		new_game_confirmation.popup_centered()
	else:
		_start_new_game()


func _start_new_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var absolute_save_path := ProjectSettings.globalize_path(SAVE_PATH)
		var error := DirAccess.remove_absolute(absolute_save_path)

		if error != OK:
			push_error("Could not delete the previous save file.")
			return

	get_tree().change_scene_to_file(GAME_SCENE_PATH)

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)
