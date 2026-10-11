extends "res://Tools/Previews/preview_removal.gd"
func run() -> void:
	use_legacy_fixture = false
	GameSettings.path = "user://harvest-construction-preview.cfg"
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-construction-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	inventory.resources = {"wood": 40, "rope": 8}
	add("mud-road", Vector2i(15, 10))
	var site := place("fish_kitchen", Vector2i(15, 8))
	placement.finish_placement()
	var services: SoloServices = main.get_node("SoloServices")
	for i in range(1500):
		services._process(0.1)
		if int(site.construction.delivered.get("wood", 0)) >= 3 and not services.construction.cargo.is_empty(): break
	var pivot: Node3D = main.get_node("CameraPivot")
	pivot.global_position = work.world(Vector2i(12, 8))
	pivot.camera.size = 36
	ui.overlay.hide()
	await shot("construction-village-desktop")
	placement.inspected_building = site
	placement.inspected_cell = site.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	await shot("construction-card-desktop")
	root.size = Vector2i(390, 844)
	pivot.global_position = work.world(Vector2i(17, 9))
	pivot.camera.size = 32
	ui.resize()
	var anchor := site.global_position + Vector3(0, 1.5, 0)
	var camera: Camera3D = pivot.camera
	var depth := (anchor - camera.global_position).dot(-camera.global_basis.z)
	pivot.global_position += anchor - camera.project_position(Vector2(195, 680), depth)
	ui.inspector.refresh()
	await shot("construction-card-phone")
	main.queue_free()
	await process_frame
	quit()
