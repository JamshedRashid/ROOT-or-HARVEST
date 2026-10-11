extends "res://Tests/delivery_integration.gd"

func run() -> void:
	const PATH := "user://harvest-content-extension-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = PATH
	var catalog: GameCatalog = load("res://Content/game_catalog.tres")
	check(catalog.validate().is_empty(), "existing content passes catalog validation")
	var item := ItemData.new()
	item.item_id = "extension_test_crop"
	item.display_name = "Extension crop"
	item.storage_category = "dairy"
	item.sell_price = 7
	var data: CropData = catalog.building_for("crop").duplicate()
	data.building_type = "extension_test_field"
	data.display_name = "Extension field"
	data.produced_item = item
	data.harvest_amount = 2
	data.visual_profile = CropVisualProfile.new()
	data.visual_profile.fruit_color = Color.PURPLE
	catalog.produce.append(item)
	catalog.buildings.append(data)
	check(catalog.validate().is_empty(), "new crop and item need only catalog data")
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	check(ui.category_for(data) == "Fields" and inventory.storage_kind(item.item_id) == "dairy", "new content follows its declared menu and storage category")
	var crop := add(data.building_type, Vector2i(14, 18)) as Crop
	crop.finish_growing()
	var farmer := worker("farmer")
	assign(farmer, crop)
	until_cargo(farmer)
	until_home(farmer)
	check(inventory.get_resource_amount(item.item_id) == 2, "existing farmer delivers a newly defined crop")
	check(save.save_game() and save.load_game(), "new crop saves and reloads using its stable catalog ID")
	freeze()
	check(by_type(data.building_type) is Crop and inventory.get_resource_amount(item.item_id) == 2, "new crop and goods survive reload")
	catalog.produce.append(item)
	check(not catalog.validate().is_empty(), "duplicate content IDs produce validation errors")
	catalog.produce.pop_back()
	main.queue_free()
	await process_frame
	catalog.buildings.erase(data)
	catalog.produce.erase(item)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("CONTENT EXTENSION RESULT: %d failures" % failures)
	quit(1 if failures else 0)
