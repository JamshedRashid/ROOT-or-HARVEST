extends "res://Tests/production_roads_integration.gd"
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
	await create_timer(0.3).timeout
	main.get_node("CameraPivot")._process(0)
	ui.resize()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-full-plan-preview.json"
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
	ui.category = "Production"
	ui.open_menu("shop")
	await shot("full-plan-shop-desktop")
	var scroll: ScrollContainer = ui.grid.get_parent()
	await process_frame
	await process_frame
	scroll.scroll_vertical = 400
	await shot("full-plan-new-workshops-desktop")
	ui.category = "Fields"
	ui.open_menu("shop")
	await process_frame
	await process_frame
	scroll.scroll_vertical = 400
	await shot("full-plan-new-crops-desktop")
	ui.category = "Production"
	ui.open_menu("shop")
	root.size = Vector2i(390, 844)
	ui.resize()
	await shot("full-plan-shop-phone")
	root.size = Vector2i(1280, 800)
	ui.overlay.hide()
	var road := place("mud-road", Vector2i(15, 13))
	var mill := place("jute_workshop", Vector2i(13, 12)) as ProductionBuilding
	var bakery := place("bakery", Vector2i(16, 12)) as ProductionBuilding
	placement.finish_placement()
	ui.sync_placement()
	ui.refresh()
	mill.set_process(false)
	bakery.set_process(false)
	inventory.add_resource("jute", 4)
	mill._process(0)
	mill._process(8)
	mill.choose_recipe("rope")
	mill._process(0)
	var pivot: Node3D = main.get_node("CameraPivot")
	pivot.global_position = work.world(Vector2i(14, 12))
	pivot.global_position.y = 0
	pivot.camera.size = 46
	placement.inspected_building = mill
	placement.inspected_cell = mill.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	await shot("full-plan-recipes-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	pivot._process(0)
	pivot.camera.size = 33
	ui.inspector.refresh()
	await shot("full-plan-recipes-phone")
	root.size = Vector2i(1280, 800)
	ui.resize()
	ui.open_menu("market")
	await shot("full-plan-market-desktop")
	quit()
