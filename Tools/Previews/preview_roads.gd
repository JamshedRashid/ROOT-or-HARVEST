extends "res://Tools/Previews/preview_removal.gd"

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-road-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	freeze()
	for cell in [Vector2i(7, 11), Vector2i(8, 11), Vector2i(9, 11), Vector2i(9, 12), Vector2i(9, 13), Vector2i(10, 13), Vector2i(11, 13), Vector2i(11, 12), Vector2i(11, 14), Vector2i(12, 13)]:
		add("mud-road", cell)
	for item in main.get_children():
		if item is MudRoad: item.refresh_connections()
	await shot("connected-roads-desktop")
	main.queue_free()
	await process_frame
	quit()
