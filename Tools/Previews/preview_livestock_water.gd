extends "res://Tools/Previews/preview_removal.gd"

func run() -> void:
	fixture_water = false
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-water-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	work = main.get_node("FarmWork")
	placement = main.get_node("BuildingPlacement")
	ui = main.get_node("UI")
	freeze()
	ui.category = "Livestock"
	ui.open_menu("shop")
	await shot("livestock-well-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	await shot("livestock-well-phone")
	ui.overlay.hide()
	var goat := add("goat_shed", Vector2i(7, 12))
	placement.inspected_building = goat
	placement.inspected_cell = goat.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	await shot("livestock-water-phone")
	main.queue_free()
	await process_frame
	quit()
