extends "res://Tests/production_roads_integration.gd"
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
	await create_timer(0.3).timeout
	main.get_node("CameraPivot")._process(0)
	ui.resize()
	ui.inspector.refresh()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-condiments-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	boat = main.get_node("TradeBoat")
	freeze()
	boat.set_process(false)
	ui.market_category = "Imported supplies"
	ui.open_menu("market")
	ui.produce_cards["salt"]["quantity"].value = 3
	await shot("condiments-imports-desktop")
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	ui.resize()
	await shot("condiments-imports-phone")
	root.size = Vector2i(1280, 800)
	await process_frame
	await process_frame
	ui.resize()
	ui.overlay.hide()
	inventory.resources["wood"] = 100
	inventory.resources["rope"] = 5
	var road := place("mud-road", Vector2i(15, 13))
	var tomato := place("tomato_workshop", Vector2i(13, 12)) as ProductionBuilding
	var ferment := place("fermentation_workshop", Vector2i(16, 12)) as ProductionBuilding
	placement.finish_placement()
	ui.sync_placement()
	tomato.set_process(false)
	ferment.set_process(false)
	for id: String in ["tomatoes", "sugar", "vinegar", "salt"]:
		inventory.add_resource(id, 2 if id == "tomatoes" else 1)
	tomato.choose_recipe("ketchup")
	tomato._process(0)
	tomato._process(8)
	var pivot: Node3D = main.get_node("CameraPivot")
	pivot.global_position = work.world(Vector2i(14, 12))
	pivot.global_position.y = 0
	pivot.camera.size = 46
	placement.inspected_building = tomato
	placement.inspected_cell = tomato.grid_position
	placement.has_inspection = true
	await shot("condiments-ketchup-desktop")
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	ui.resize()
	pivot.camera.size = 33
	await shot("condiments-ketchup-phone")
	root.size = Vector2i(1280, 800)
	await process_frame
	await process_frame
	ui.category = "Production"
	ui.open_menu("shop")
	await process_frame
	await process_frame
	var scroll: ScrollContainer = ui.grid.get_parent()
	scroll.scroll_vertical = 99999
	await shot("condiments-fermentation-desktop")
	main.queue_free()
	await process_frame
	quit()
