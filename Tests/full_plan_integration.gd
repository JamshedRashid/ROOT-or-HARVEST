extends "res://Tests/production_roads_integration.gd"

func produce(type: String, recipe_id: String) -> void:
	var item := factory(type)
	check(item != null and item.choose_recipe(recipe_id), type + " selects recipe " + recipe_id)
	if type == "chicken_coop":
		var keeper := worker("dairy")
		for i in range(3000):
			tick(keeper, 1)
			if item.feed_stock == 1: break
	item._process(0)
	check(not item.batch.is_empty(), recipe_id + " reserves inputs")
	item._process(5)
	check(save.save_game(), recipe_id + " progress saves")
	await boat_reload()
	item = factory(type)
	check(item.selected_recipe == recipe_id and is_equal_approx(float(item.batch.elapsed), 5), recipe_id + " recipe/progress restore")
	var outputs: Dictionary = item.batch.outputs.duplicate()
	var before: Dictionary = {}
	for id: Variant in outputs: before[id] = inventory.get_resource_amount(str(id))
	item._process(float(item.batch.duration))
	for id: Variant in outputs:
		check(inventory.get_resource_amount(str(id)) == int(before[id]) + int(outputs[id]), recipe_id + " credits " + str(id) + " exactly once")
	await boat_reload()
	for id: Variant in outputs:
		check(inventory.get_resource_amount(str(id)) == int(before[id]) + int(outputs[id]), recipe_id + " output survives reload without duplication")

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-full-plan-test.json"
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
	check(placement.catalog.buildings.size() == 87 and placement.catalog.produce.size() == 110, "all concrete crops/buildings/goods exist")
	for id: String in ["paddy", "jute", "mustard", "potatoes", "corn", "lentils", "tomatoes", "cucumbers", "crop", "sugarcane"]:
		var crop := place(id, Vector2i(7, 12)) as Crop
		check(placement.finish_placement(), id + " actual crop purchase confirms")
		crop.set_process(false)
		check(crop != null, id + " crop creates")
		crop.finish_growing()
		var farmer := worker("farmer")
		farmer.release_job()
		farmer.state = "RESTING"
		farmer.at_home = true
		var goods: String = crop.crop_data.produced_item.item_id
		var before: int = inventory.get_resource_amount(goods)
		var yield_amount: int = crop.crop_data.harvest_amount
		assign(farmer, crop)
		until_cargo(farmer)
		check(inventory.get_resource_amount(goods) == before and not crop.is_finished, id + " harvest held in worker cargo")
		check(save.save_game(), id + " carried harvest saves")
		await boat_reload()
		farmer = worker("farmer")
		until_home(farmer)
		check(inventory.get_resource_amount(goods) == before + yield_amount, id + " credits only after delivery")
		# Supply subsequent recipe fixtures after verifying the single-unit harvest.
		inventory.add_resource(goods, 2)
		crop = by_type(id) as Crop
		placement.remove_crop_reference(crop)
		work.grid.remove_building(crop.grid_position)
		main.remove_child(crop)
		crop.queue_free()
		await process_frame
	inventory.money = 20000
	inventory.resources["wood"] = 300
	# Jute workshop bootstraps construction rope without needing rope itself.
	add("mud-road", Vector2i(14, 14))
	var jute := place("jute_workshop", Vector2i(14, 15)) as ProductionBuilding
	check(jute != null and placement.finish_placement(), "jute workshop bootstraps with wood and no rope")
	complete_building_sites()
	jute.set_process(false)
	await produce("jute_workshop", "fiber")
	await produce("jute_workshop", "rope")
	inventory.add_resource("jute_fiber", 2)
	await produce("jute_workshop", "sacks")
	inventory.add_resource("rope", 20)
	var saved_rope: int = inventory.get_resource_amount("rope")
	inventory.resources["rope"] = 0
	ui.category = "All"
	ui.open_menu("shop")
	check(ui.purchase_buttons[placement.catalog.building_for("rice_mill")].text == "Need rope", "shop names missing construction rope")
	check(ui.inventory_summary.text.contains("Rope 0"), "shop shows available construction rope")
	inventory.resources["rope"] = saved_rope
	ui.overlay.hide()
	var types: Array[String] = ["rice_mill", "oil_mill", "gur_workshop", "feed_mill", "tomato_workshop", "pickle_workshop", "dairy_workshop", "chicken_coop", "mill", "bakery"]
	for i: int in range(types.size()):
		var cell := Vector2i(15 + (i % 5) * 3, 20 + (i / 5) * 4)
		add("mud-road", cell + Vector2i(0, -1))
		var before_rope: int = inventory.get_resource_amount("rope")
		var item := place(types[i], cell)
		check(item != null and placement.finish_placement(), types[i] + " actual shop purchase and road placement confirm")
		complete_building_sites()
		item.set_process(false)
		check(inventory.get_resource_amount("rope") == before_rope - int(item.building_data.resource_costs.get("rope", 0)), types[i] + " construction rope spent exactly")
	await produce("rice_mill", "rice")
	await produce("oil_mill", "oil")
	await produce("gur_workshop", "gur")
	await produce("feed_mill", "feed")
	await produce("feed_mill", "cake_feed")
	await produce("tomato_workshop", "sauce")
	await produce("pickle_workshop", "pickles")
	add("drinking_well", Vector2i(23, 24))
	await produce("chicken_coop", "eggs")
	factory("chicken_coop").enabled = false
	# A new cow consumes one feed; saving a reserved batch does not consume again.
	var cow := add("cow_shed", Vector2i(11, 12)) as MilkCow
	var feed_before: int = inventory.get_resource_amount("animal_feed")
	var feeder := worker("dairy")
	for i in range(2000):
		tick(feeder, 1)
		if cow.feed_stock == 1: break
	cow._process(0)
	check(cow.feed_reserved and not cow.feed_exempt and inventory.get_resource_amount("animal_feed") == feed_before - 1, "new cow reserves one feed")
	cow._process(15)
	check(save.save_game(), "fed cow partial batch saves")
	await boat_reload()
	cow = work.grid.get_building(Vector2i(11, 12)) as MilkCow
	cow._process(30)
	check(cow.milk_ready and cow.feed_reserved and inventory.get_resource_amount("animal_feed") == feed_before - 1, "cow resumes without consuming feed twice")
	var dairy := worker("dairy")
	var starter := work.grid.get_building(Vector2i(8, 7)) as MilkCow
	starter.milk_ready = false
	assign(dairy, cow)
	until_cargo(dairy)
	until_home(dairy)
	check(inventory.get_resource_amount("milk") == 1 and not cow.feed_reserved, "fed cow milk delivered to Dairy Store")
	inventory.add_resource("milk", 5)
	await produce("dairy_workshop", "cream")
	await produce("dairy_workshop", "cream")
	inventory.add_resource("salt", 2)
	inventory.add_resource("sugar", 1)
	await produce("dairy_workshop", "butter")
	inventory.add_resource("wheat", 1)
	await produce("mill", "default")
	inventory.add_resource("wheat", 2)
	await produce("mill", "default")
	inventory.add_resource("flour", 2)
	inventory.add_resource("eggs", 4)
	inventory.add_resource("mustard_oil", 1)
	await produce("bakery", "dough")
	await produce("bakery", "butter_bread")
	inventory.add_resource("flour", 2)
	await produce("bakery", "egg_buns")
	# Active recipe changes queue next work while preserving the reserved batch.
	var workshop := factory("jute_workshop")
	inventory.add_resource("jute", 2)
	workshop.choose_recipe("fiber")
	workshop._process(0)
	workshop._process(7)
	var snapshot := workshop.batch.duplicate(true)
	check(workshop.choose_recipe("rope") and workshop.batch == snapshot, "recipe switch preserves active ingredients/progress")
	await boat_reload()
	workshop = factory("jute_workshop")
	check(workshop.selected_recipe == "rope" and int(workshop.batch.inputs.get("jute", 0)) == 2 and int(workshop.batch.outputs.get("jute_fiber", 0)) == 2 and is_equal_approx(float(workshop.batch.elapsed), 7), "queued next recipe and original batch reload together")
	workshop.cancel_batch()
	workshop.set_enabled(false)
	# Every new good is sellable through real boat reservations, saved states and payout.
	for data: ItemData in placement.catalog.produce:
		inventory.add_resource(data.item_id, 1)
		var before_money: int = inventory.money
		var before_stock: int = inventory.get_resource_amount(data.item_id)
		check(boat.dispatch(data, 1), data.item_id + " trader dispatch")
		await boat_reload()
		for stage in range(4): next_stage()
		check(inventory.money == before_money + data.sell_price and inventory.get_resource_amount(data.item_id) == before_stock - 1, data.item_id + " pays once")
	check(save.save_game(), "expanded town final save")
	await boat_reload()
	ui.open_menu("market")
	check(ui.produce_cards.size() == 110, "expanded goods all accessible in market")
	print("FULL PLAN RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
