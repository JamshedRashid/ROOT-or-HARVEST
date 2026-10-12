extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-storage-test.json"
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
	for node: Node in get_nodes_in_group("farmers"):
		node.release_job()
		node.cargo.clear()
		node.state = "RESTING"
		node.at_home = true
		node.path.clear()
	inventory.resources = {"wheat": 25, "paddy": 25, "milk": 25, "goat_milk": 25, "wood": 50}
	var crop := add("crop", Vector2i(7, 11)) as Crop
	crop.finish_growing()
	var cow := by_type("cow_shed") as MilkCow
	cow.milk_ready = true
	var tree := by_type("bamboo") as WoodTree
	tree.growth_progress = 1
	check(inventory.storage_used("crops") == 50 and inventory.storage_used("dairy") == 50 and inventory.storage_used("wood") == 50, "different goods share their own fifty-unit category, never other stores")
	for role: String in ["farmer", "dairy", "woodcutter"]:
		var node := worker(role)
		node.scan_remaining = 0
		node._process(0.1)
		check(node.state == "RESTING" and node.at_home and node.target == null, role + " stays home at full storage")
	check(crop.is_finished and cow.milk_ready and tree.ready_for_wood(), "full storage leaves crop, milk and timber uncollected")
	inventory.remove_resource("paddy", 2)
	check(not work.eligible(worker("farmer"), crop), "two free slots cannot fit a whole three-unit harvest")
	inventory.remove_resource("paddy", 1)
	assign(worker("farmer"), crop)
	check(worker("farmer").target == crop, "farmer resumes when the complete harvest fits")
	var second := add("farmer_home", Vector2i(12, 9)) as FarmerHome
	second.spawn_worker()
	second.worker.set_process(false)
	var another := add("crop", Vector2i(8, 11)) as Crop
	another.finish_growing()
	check(not work.eligible(second.worker, another), "reserved last slots prevent a second farmer overfilling storage")
	until_cargo(worker("farmer"))
	check(inventory.storage_used("crops") == 47 and inventory.storage_reserved("crops") == 3, "carried harvest retains its storage reservation")
	check(save.save_game(), "in-flight storage reservations save")
	await reload()
	check(inventory.storage_reserved("crops") == 3, "cargo reservation rebuilds after reload")
	until_home(worker("farmer"))
	check(inventory.storage_used("crops") == 50, "home delivery fills storage exactly without exceeding fifty")
	inventory.remove_resource("milk", 1)
	assign(worker("dairy"), by_type("cow_shed"))
	until_cargo(worker("dairy"))
	until_home(worker("dairy"))
	check(inventory.storage_used("dairy") == 50, "dairy resumes independently while crop storage remains full")
	tree = by_type("bamboo") as WoodTree
	inventory.remove_resource("wood", tree.wood_yield)
	assign(worker("woodcutter"), tree)
	until_cargo(worker("woodcutter"))
	until_home(worker("woodcutter"))
	check(inventory.storage_used("wood") == 50, "woodcutter resumes and respects its separate woodshed")
	var workshop := add("dairy_workshop", Vector2i(24, 11)) as ProductionBuilding
	workshop._process(0)
	check(not workshop.batch.is_empty(), "processing can free a full store when consumed inputs make room")
	workshop._process(30)
	check(inventory.storage_used("dairy") == 49 and inventory.get_resource_amount("butter") == 1, "processing credits only its complete output")
	var boat := main.get_node("TradeBoat") as TradeBoat
	var wheat: ItemData = placement.catalog.item_for("wheat")
	check(boat.capacity() == 20 and not boat.dispatch(wheat, 21), "ordinary trader has twenty-unit cap and rejects twenty-one")
	check(boat.dispatch(wheat, 20), "ordinary boat accepts twenty of one goods type")
	check(not boat.dispatch(placement.catalog.item_for("paddy"), 1), "busy boat cannot mix a second goods type")
	for i: int in range(4): boat._process(boat.duration() + 0.1)
	check(boat.state == "IDLE" and inventory.storage_used("crops") == 30, "sale frees exactly twenty storage slots")
	inventory.resources = {"salt": 40}
	var salt: ItemData = placement.catalog.item_for("salt")
	check(not boat.order(salt, 20) and boat.order(salt, 10), "import rejects an oversized delivery and reserves remaining ten slots")
	check(not inventory.can_store({"wheat": 1}), "incoming order blocks competing harvest before its return")
	check(save.save_game(), "incoming order reservation saves")
	await reload()
	boat = main.get_node("TradeBoat") as TradeBoat
	check(not inventory.can_store({"wheat": 1}), "incoming order reservation survives reload")
	for i: int in range(4): boat._process(boat.duration() + 0.1)
	check(inventory.storage_used("crops") == 50, "imports deliver without exceeding storage")
	inventory.resources["wood"] = 40
	var stores := {"large_building": "crops", "dairy_store": "dairy", "woodshed": "wood"}
	var x := 22
	for type: String in stores:
		add("mud-road", Vector2i(x, 21))
		var model := place(type, Vector2i(x, 20)) as StorageBuilding
		check(model != null and not model.placement_confirmed and inventory.storage_capacity(stores[type]) == 50, type + " previews without granting unconfirmed storage")
		check(placement.finish_placement(), type + " actual purchase confirms")
		if not model.construction.is_empty():
			var yard := add("builder_yard", Vector2i(13, 3))
			var timber := add("woodshed", Vector2i(10, 3))
			timber.building_data = timber.building_data.duplicate()
			timber.building_data.storage_slots = 0
			complete_building_sites()
			work.grid.remove_building(yard.grid_position)
			work.grid.remove_building(timber.grid_position)
			yard.queue_free()
			timber.queue_free()
		check(inventory.storage_capacity(stores[type]) == 100 and ui.category_for(model.building_data) == "Storage", type + " adds exactly fifty slots to its own category and appears in Storage")
		x += 2
	check(save.save_game(), "three real storage buildings save")
	await reload()
	check(inventory.storage_capacity("crops") == 100 and inventory.storage_capacity("dairy") == 100 and inventory.storage_capacity("wood") == 100, "each storage building restores its own capacity after reload")
	var dairy_store := work.grid.get_building(Vector2i(24, 20)) as StorageBuilding
	dairy_store.placement_confirmed = false
	check(inventory.storage_capacity("dairy") == 50 and inventory.storage_capacity("crops") == 100 and inventory.storage_capacity("wood") == 100, "inactive dairy store never changes crop or timber space")
	dairy_store.placement_confirmed = true
	for type: String in stores:
		var model := work.grid.get_building(Vector2i(22 + stores.keys().find(type) * 2, 20)) as Building
		work.grid.remove_building(model.grid_position)
		model.queue_free()
	await process_frame
	inventory.resources = {"wheat": 80, "wood": 60}
	check(save.save_game(), "legacy over-limit stock can be preserved")
	await reload()
	check(inventory.get_resource_amount("wheat") == 80 and inventory.get_resource_amount("wood") == 60 and not inventory.can_store({"wheat": 1}), "old over-limit saves lose no goods and block new collection until space opens")
	print("STORAGE RESULT: %s failures" % failures)
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
