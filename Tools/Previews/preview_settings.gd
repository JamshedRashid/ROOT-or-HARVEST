extends "res://Tools/Previews/preview_removal.gd"

func run() -> void:
	GameSettings.path = "user://harvest-settings-preview.cfg"
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-settings-preview-town.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	work = main.get_node("FarmWork")
	placement = main.get_node("BuildingPlacement")
	ui = main.get_node("UI")
	freeze()
	await shot("settings-button-desktop")
	ui.gameplay_settings.open()
	await shot("settings-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	ui.gameplay_settings.resize()
	await shot("settings-phone")
	ui.gameplay_settings.close()
	main.queue_free()
	await process_frame
	quit()
