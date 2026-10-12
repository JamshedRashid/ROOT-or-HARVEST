extends "res://Tests/full_plan_integration.gd"

func harvest(type: String, count: int) -> void:
	var crop := place(type, Vector2i(7, 12)) as Crop
	check(crop != null and placement.finish_placement(), type + " supply field purchase")
	crop.set_process(false)
	for i: int in range(count):
		crop.finish_growing()
		var farmer := worker("farmer")
		farmer.release_job()
		farmer.state = "RESTING"
		farmer.at_home = true
		var goods: String = crop.crop_data.produced_item.item_id
		var before: int = inventory.get_resource_amount(goods)
		var amount: int = crop.crop_data.harvest_amount
		assign(farmer, crop)
		until_cargo(farmer)
		check(inventory.get_resource_amount(goods) == before, type + " is held in cargo")
		await boat_reload()
		until_home(worker("farmer"))
		check(inventory.get_resource_amount(goods) == before + amount, type + " arrives at home")
		crop = by_type(type) as Crop
	placement.remove_crop_reference(crop)
	work.grid.remove_building(crop.grid_position)
	main.remove_child(crop)
	crop.queue_free()
	await process_frame

func supply_order(id: String, amount: int) -> void:
	var item: ItemData = placement.catalog.item_for(id)
	var before_money: int = inventory.money
	var before_stock: int = inventory.get_resource_amount(id)
	check(ui.order_supply(item, amount), id + " actual market order dispatch")
	check(boat.trade_mode == "buy" and inventory.money == before_money - amount * item.buy_price and inventory.get_resource_amount(id) == before_stock, id + " pays once without instant goods")
	check(not boat.order(item, 1) and not boat.dispatch(placement.catalog.item_for("sugar"), 1), "busy import trip blocks duplicate order and sale")
	for stage: int in range(4):
		await boat_reload()
		check(boat.trade_mode == "buy" and inventory.money == before_money - amount * item.buy_price, id + " saved order never charges again")
		next_stage()
		check(inventory.get_resource_amount(id) == before_stock + (amount if stage == 3 else 0), id + " goods credit only at dock")
		if stage == 0: check(not boat.cargo_visual.visible, "import boat travels out empty")
		if stage == 2: check(boat.cargo_visual.visible and boat.status_text().contains("returning"), "import boat returns visibly loaded")
	await boat_reload()
	await boat_reload()
	check(boat.state == "IDLE" and inventory.get_resource_amount(id) == before_stock + amount and inventory.money == before_money - amount * item.buy_price, id + " completed order remains exact after repeated reload")

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	var test_path := "user://harvest-condiments-test.json"
	main.get_node("SaveManager").save_path = test_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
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
	check(placement.catalog.buildings.size() == 39 and placement.catalog.produce.size() == 38, "condiment catalog has workshop and six new goods")
	await harvest("sugarcane", 2)
	await harvest("tomatoes", 1)
	await harvest("cucumbers", 1)
	await harvest("mustard", 1)
	inventory.money = 10000
	inventory.resources["wood"] = 200
	inventory.resources["rope"] = 10
	var types: Array[String] = ["gur_workshop", "fermentation_workshop", "oil_mill", "tomato_workshop", "pickle_workshop"]
	for i: int in range(types.size()):
		var cell := Vector2i(15 + i * 3, 20)
		add("mud-road", cell + Vector2i(0, -1))
		var building := place(types[i], cell)
		check(building != null and placement.finish_placement(), types[i] + " shop purchase with road confirms")
		complete_building_sites()
		building.set_process(false)
	check(factory("gur_workshop").active_recipe().id == "gur" and factory("tomato_workshop").active_recipe().id == "sauce" and factory("pickle_workshop").active_recipe().id == "pickles", "existing workshops keep original default recipes")
	await produce("gur_workshop", "sugar")
	await produce("gur_workshop", "sugar")
	await produce("fermentation_workshop", "vinegar")
	await produce("oil_mill", "oil")
	var tomato := factory("tomato_workshop")
	tomato.choose_recipe("ketchup")
	tomato._process(100)
	check(tomato.batch.is_empty() and tomato.production_status().to_lower().contains("salt"), "ketchup waits for imported salt")
	var pickle := factory("pickle_workshop")
	pickle.choose_recipe("achar")
	pickle._process(100)
	check(pickle.batch.is_empty() and pickle.production_status().to_lower().contains("spices"), "achar waits for imported spices")
	var salt: ItemData = placement.catalog.item_for("salt")
	var spices: ItemData = placement.catalog.item_for("spices")
	var money_before: int = inventory.money
	check(not boat.order(salt, 0) and not boat.order(salt, 21) and not boat.order(placement.catalog.item_for("tomatoes"), 1), "invalid quantities and farm-grown imports rejected")
	check(inventory.money == money_before and boat.state == "IDLE", "invalid orders preserve money and state")
	inventory.money = 0
	check(not boat.order(spices, 1), "unaffordable import rejected")
	inventory.money = money_before
	ui.market_category = "Imported supplies"
	ui.open_menu("market")
	check(ui.produce_cards.size() == 2 and ui.market_filters.visible, "imports filter shows just salt and spices")
	check(ui.produce_cards["salt"]["quantity"].max_value == 10 and not ui.produce_cards["salt"]["order"].disabled and ui.produce_cards["salt"]["sell"].disabled, "zero-stock salt card allows ordering and blocks selling")
	ui.produce_cards["salt"]["quantity"].value = 3
	check(ui.produce_cards["salt"]["order"].text.contains("$30"), "market order price tracks chosen quantity")
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	ui.resize()
	await process_frame
	await process_frame
	check(ui.sheet.position.x >= 0 and ui.sheet.position.x + ui.sheet.size.x <= 390.5, "phone supply market stays within screen width")
	check(ui.sheet.position.y + ui.sheet.size.y <= 844.5, "phone supply market stays within screen height")
	root.size = Vector2i(1280, 800)
	await process_frame
	await process_frame
	ui.resize()
	ui.overlay.hide()
	var pending := place("crop", Vector2i(3, 12))
	check(not boat.order(salt, 1) and inventory.money == money_before - 50, "pending placement blocks orders without charging")
	placement.cancel_placement_session()
	check(inventory.money == money_before, "placement cancel keeps order balance exact")
	await supply_order("salt", 1)
	await supply_order("spices", 1)
	await produce("tomato_workshop", "ketchup")
	await produce("pickle_workshop", "achar")
	check(inventory.get_resource_amount("salt") == 0 and inventory.get_resource_amount("spices") == 0 and inventory.get_resource_amount("vinegar") == 0 and inventory.get_resource_amount("mustard_oil") == 0, "both condiment recipes consume their supplied ingredients")
	for id: String in ["ketchup", "achar"]:
		var before_money: int = inventory.money
		check(boat.dispatch(placement.catalog.item_for(id), 1), id + " trader sale")
		for stage in range(4):
			await boat_reload()
			next_stage()
		check(inventory.get_resource_amount(id) == 0 and inventory.money == before_money + placement.catalog.item_for(id).sell_price, id + " saved sale pays once")
	# Expected disk failures exercise order and arrival rollback.
	money_before = inventory.money
	save.save_path = "user://missing-condiment-test-directory/farm.json"
	check(not boat.order(salt, 2) and inventory.money == money_before and boat.state == "IDLE", "failed order save returns payment and clears reservation")
	save.save_path = test_path
	check(boat.order(salt, 2), "retry order starts")
	for stage in range(3): next_stage()
	var charged: int = inventory.money
	save.save_path = "user://missing-condiment-test-directory/farm.json"
	next_stage()
	check(boat.state == "RETURNING" and boat.quantity == 2 and boat.trade_mode == "buy" and inventory.get_resource_amount("salt") == 0 and inventory.money == charged, "failed arrival retracts goods and preserves paid order")
	save.save_path = test_path
	next_stage()
	await boat_reload()
	check(boat.state == "IDLE" and inventory.get_resource_amount("salt") == 2 and inventory.money == charged, "arrival retry delivers once without another charge")
	# Failed sale payout also preserves the original reservation for retry.
	inventory.add_resource("sugar", 1)
	money_before = inventory.money
	boat.dispatch(placement.catalog.item_for("sugar"), 1)
	next_stage()
	next_stage()
	save.save_path = "user://missing-condiment-test-directory/farm.json"
	next_stage()
	check(boat.state == "SELLING" and boat.revenue == placement.catalog.item_for("sugar").sell_price and inventory.money == money_before, "failed sale save rolls back payout and keeps payable revenue")
	save.save_path = test_path
	next_stage()
	next_stage()
	await boat_reload()
	check(inventory.money == money_before + placement.catalog.item_for("sugar").sell_price, "sale payout retry credits once")
	# Older saved sale records omit import fields.
	inventory.add_resource("sugar", 1)
	money_before = inventory.money
	boat.dispatch(placement.catalog.item_for("sugar"), 1)
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	legacy.boat.erase("trade_mode")
	legacy.boat.erase("purchase_cost")
	var file := FileAccess.open(test_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	await reload()
	boat.set_process(false)
	check(boat.trade_mode == "sell", "pre-import trip restores as original sale")
	for stage in range(4): next_stage()
	check(inventory.money == money_before + placement.catalog.item_for("sugar").sell_price, "pre-import sale completes with original payout")
	print("CONDIMENTS RESULT: ", failures, " failures (three intentional write failures exercised)")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
