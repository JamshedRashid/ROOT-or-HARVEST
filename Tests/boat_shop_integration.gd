extends "res://Tests/delivery_integration.gd"
var boat: TradeBoat
func boat_reload() -> void:
	check(save.save_game(), "trip checkpoint written")
	await reload()
	boat.set_process(false)
func next_stage() -> void:
	boat._process(boat.duration() - boat.elapsed + 0.01)
func mouse_click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await process_frame
func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-boat-shop-integration.json"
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
	check(work.grid.grid_dimensions == Vector2i(32, 32) and boat.river_center.x > work.grid.ground.global_position.x + work.grid.ground_size.x / 2, "river lies outside expanded farm grid")
	check(boat.state == "IDLE" and boat.vessel.position.distance_to(boat.home_position) < 0.1, "wooden pole boat waits at dock")
	check(ui.building_previews.size() == placement.catalog.buildings.size() and not ui.map_inventory.visible, "all actual model thumbnails loaded; map resource strip hidden")
	for category in ["Workers", "Fields", "Livestock", "Production", "Trees", "Storage", "Landscape"]:
		ui.category = category
		ui.open_menu("shop")
		var expected := 5 if category == "Workers" else 4 if category == "Livestock" else 2 if category == "Landscape" else 3 if category == "Storage" else 5 if category == "Trees" else 16 if category == "Production" else 18
		check(ui.purchase_buttons.size() == expected, category + " category has correct entries")
	ui.category = "All"
	ui.open_menu("shop")
	check(ui.purchase_buttons.size() == placement.catalog.buildings.size(), "all catalog entries remain reachable")
	var old_wood: int = inventory.get_resource_amount("wood")
	inventory.resources["wood"] = 0
	ui.refresh()
	check(ui.purchase_buttons[placement.catalog.building_for("farmer_home")].disabled, "wood affordability disables worker-home purchase")
	inventory.resources["wood"] = old_wood
	var old_money: int = inventory.money
	var bought := place("crop", Vector2i(1, 11))
	check(bought != null and inventory.money == old_money - 50 and inventory.get_resource_amount("wood") == old_wood - 1 and ui.last_selected_id == "crop", "preview purchase selects item and spends both costs once")
	placement.cancel_placement_session()
	check(inventory.money == old_money and inventory.get_resource_amount("wood") == old_wood, "shop placement cancel restores both costs")
	ui.overlay.hide()
	var camera: Camera3D = main.get_node("CameraPivot/MainCamera")
	camera.global_position = boat.home_position + Vector3(12, 12, 12)
	camera.look_at(boat.home_position)
	camera.size = 20
	await process_frame
	await mouse_click(camera.unproject_position(boat.vessel.global_position + Vector3(0, 0.7, 0)))
	check(ui.overlay.visible and ui.mode == "market", "clicking actual boat opens selling modal")
	ui.overlay.hide()
	check(not ui.overlay.visible, "closing trade modal restores map")
	inventory.add_resource("milk", 15)
	var milk: ItemData = placement.catalog.item_for("milk")
	var before_money: int = inventory.money
	check(not boat.dispatch(milk, 16) and inventory.get_resource_amount("milk") == 15, "overcapacity/insufficient goods rejection changes no stock")
	check(boat.dispatch(milk, 5) and boat.state == "LOADING" and inventory.get_resource_amount("milk") == 10 and inventory.money == before_money, "dispatch reserves exactly five goods; no immediate cash")
	check(not boat.dispatch(milk, 1) and inventory.get_resource_amount("milk") == 10, "busy boat rejects repeated sale without extra reservation")
	boat._process(0.8)
	await boat_reload()
	check(boat.state == "LOADING" and boat.quantity == 5 and inventory.get_resource_amount("milk") == 10, "loading reload retains cargo without removing goods again")
	next_stage()
	boat._process(6)
	await boat_reload()
	check(boat.state == "OUTBOUND" and boat.cargo_visual.visible and inventory.money == before_money and boat.vessel.position.z < boat.home_position.z, "outbound reload retains visible goods and motion without payment")
	next_stage()
	boat._process(0.5)
	await boat_reload()
	check(boat.state == "SELLING" and inventory.money == before_money, "market handoff reload has not yet paid")
	next_stage()
	check(boat.state == "RETURNING" and inventory.money == before_money + 75 and boat.revenue == 0 and not boat.cargo_visual.visible, "completed handoff pays once; boat returns empty")
	boat._process(4)
	await boat_reload()
	await boat_reload()
	check(boat.state == "RETURNING" and inventory.money == before_money + 75, "repeat returning reload cannot pay again")
	next_stage()
	check(boat.state == "IDLE" and boat.quantity == 0, "returned boat waits empty and ready")
	check(boat.dispatch(milk, 10), "second trip can load remaining ten goods")
	for stage in range(4): next_stage()
	check(inventory.money == before_money + 225 and inventory.get_resource_amount("milk") == 0, "repeat trip sells remaining stock exactly once")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
	data.erase("boat")
	data["version"] = 3
	var count := all_buildings().size()
	var file := FileAccess.open(save.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	await reload()
	check(boat.state == "IDLE" and all_buildings().size() == count and inventory.money == before_money + 225, "version-three farm loads with idle boat and preserved buildings/balance")
	print("BOAT + SHOP RESULT: %s failures" % failures)
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
