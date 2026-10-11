extends "res://Tools/Previews/preview_removal.gd"

func run() -> void:
	GameSettings.path = "user://harvest-glass-preview.cfg"
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-glass-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	var field := add("crop", Vector2i(14, 14)) as Crop
	field.growth_progress = 0.4
	field.update_visual()
	var pivot := main.get_node("CameraPivot")
	pivot.global_position = work.world(Vector2i(14, 14))
	placement.camera.size = 42
	placement.inspected_building = field
	placement.inspected_cell = field.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	await shot("glass-crop-desktop")
	var farmer := worker("farmer")
	farmer.global_position = work.world(Vector2i(14, 14))
	farmer.status.text = "Carrying wheat home"
	farmer.cargo = {"wheat": 2}
	placement.inspected_building = null
	placement.inspected_worker = farmer
	ui.inspector.refresh()
	await shot("glass-worker-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	ui.inspector.refresh()
	await shot("glass-worker-phone")
	placement.inspected_worker = null
	placement.inspected_building = field
	ui.inspector.refresh()
	await shot("glass-crop-phone")
	main.queue_free()
	await process_frame
	quit()
