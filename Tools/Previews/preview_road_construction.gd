extends "res://Tests/road_construction_integration.gd"

const OUTPUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(OUTPUT + name + ".png")

func run() -> void:
	use_legacy_fixture = false
	GameSettings.path = "user://harvest-road-preview-settings.cfg"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-road-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	services = main.get_node("SoloServices")
	freeze()
	save.opening_guide = {}
	add("mud-road", Vector2i(13, 10))
	var hut := add("builder_yard", Vector2i(13, 7)) as BuilderYard
	hut.legacy_road_exempt = false
	var road := place("mud-road", Vector2i(13, 9)) as MudRoad
	placement.finish_placement()
	for i in range(1500):
		step()
		if road.construction.delivered.get("wood", 0) == 1: break
	var pivot: Node3D = main.get_node("CameraPivot")
	pivot.global_position = work.world(Vector2i(11, 8))
	pivot.camera.size = 28.0
	placement.clear_selection()
	await shot("road-construction-desktop")
	placement.inspected_building = road
	placement.has_inspection = true
	placement.inspected_cell = road.grid_position
	placement.update_selection_outline()
	ui.inspector.refresh()
	await shot("road-construction-card-desktop")
	DisplayServer.window_set_size(Vector2i(390, 844))
	await create_timer(0.3).timeout
	root.size = Vector2i(390, 844)
	ui.resize()
	var camera: Camera3D = pivot.camera
	var anchor := road.global_position + Vector3(0, 1.5, 0)
	var depth := (anchor - camera.global_position).dot(-camera.global_basis.z)
	pivot.global_position += anchor - camera.project_position(Vector2(195, 650), depth)
	ui.inspector.refresh()
	await shot("road-construction-card-phone")
	check(ui.inspector.visible and ui.inspector.get_global_rect().end.y < 780, "road construction details fit above phone toolbar")
	DisplayServer.window_set_size(Vector2i(1280, 800))
	await create_timer(0.3).timeout
	root.size = Vector2i(1280, 800)
	ui.resize()
	pivot.global_position = work.world(Vector2i(11, 8))
	placement.clear_selection()
	finish_sites()
	road.refresh_connections()
	await shot("road-completed-desktop")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
