extends "res://Tests/delivery_integration.gd"
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"

func shot(name: String) -> void:
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-effects-preview.json"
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
	ui.category = "Fields"
	ui.open_menu("shop")
	await shot("crop-cards-desktop")
	var card: Node = ui.card_panels["crop"]
	card.find_child("InformationButton", true, false).pressed.emit()
	await shot("crop-information-desktop")
	ui.category = "Workers"
	ui.open_menu("shop")
	await shot("worker-cards-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	await shot("worker-cards-phone")
	ui.overlay.hide()
	var crop := add("crop", Vector2i(15, 14)) as Crop
	crop.growth_progress = 0.5
	add("large_building", Vector2i(16, 14))
	placement.update_all_crop_speeds()
	placement.inspected_building = crop
	placement.inspected_cell = crop.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	await shot("crop-effects-phone")
	placement.select_building(placement.catalog.building_for("crop"))
	placement.current_grid_position = Vector2i(15, 15)
	placement.current_world_position = work.world(Vector2i(15, 15))
	placement.mouse_is_on_ground = true
	for child: Node in ui.root_control.get_children():
		if child is CropPlacementEffects: child._process(0)
	await shot("crop-placement-phone")
	print("EFFECTS CARDS PREVIEW RESULT: PASS")
	main.queue_free()
	await process_frame
	quit()
