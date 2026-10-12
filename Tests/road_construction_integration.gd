extends "res://Tests/construction_integration.gd"

func run() -> void:
	use_legacy_fixture = false
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-road-construction-test.json"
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
	inventory.resources = {"wood": 60}
	inventory.money = 10000
	var hut := add("builder_yard", Vector2i(13, 7)) as BuilderYard
	hut.legacy_road_exempt = false
	var money_before: int = inventory.money
	var road := place("mud-road", Vector2i(13, 9)) as MudRoad
	check(road != null and placement.finish_placement(), "new road placement confirms as a construction job")
	check(not road.is_operational() and road.construction.reserved.get("wood", 0) == 1 and inventory.get_resource_amount("wood") == 59 and inventory.money == money_before - 5, "road reserves one wood and its coin price exactly once")
	check(not hut.road_access_active() and services.yard() == hut, "builder can bootstrap its own adjacent road without enabling other workers")
	check(road.construction.duration == 3.0 and road.construction.delivered.is_empty(), "road has real building time and no instantly delivered timber")
	wait_for_cargo()
	check(services.construction.cargo.get("wood", 0) == 1 and not road.is_operational(), "builder collects the road timber and carries it visibly")
	check(save.save_game() and save.load_game(), "road and carried timber checkpoint reload")
	freeze()
	road = work.grid.get_building(Vector2i(13, 9)) as MudRoad
	check(services.construction.cargo.get("wood", 0) == 1 and not road.is_operational(), "reload preserves one reserved road load")
	for i in range(1200):
		step()
		if road.construction.delivered.get("wood", 0) == 1: break
	check(not road.is_operational() and road.construction.elapsed == 0.0, "timber deposit does not skip road construction time")
	step(10)
	check(not road.is_operational() and float(road.construction.elapsed) < 3.0, "road remains a marked worksite during building")
	finish_sites()
	check(road.is_operational() and inventory.get_resource_amount("wood") == 59 and inventory.money == money_before - 5, "road finishes once without another charge")
	hut = by_type("builder_yard") as BuilderYard
	check(hut.road_access_active(), "completed road now supplies normal building access")
	# A building may rely on a planned road in the same placement session.
	var old_support := work.grid.remove_building(Vector2i(11, 10))
	old_support.queue_free()
	var store_lane := place("mud-road", Vector2i(11, 10)) as MudRoad
	var lane := place("mud-road", Vector2i(15, 9)) as MudRoad
	var store := place("farmer_home", Vector2i(15, 8))
	check(store != null and lane != null and placement.finish_placement(), "worker home and supporting road confirm together")
	check(not store.road_access_active(), "an unfinished lane cannot activate worker home")
	check(services.construction.sites()[0].building_data.is_road and services.construction.sites().back() == store, "road work takes priority over its dependent building")
	check(not by_type("woodshed").road_access_active(), "store waits for its replacement lane while builder may fetch reserved road materials")
	finish_sites()
	check(store_lane.is_operational() and lane.is_operational() and store.road_access_active(), "completed supporting lane activates the worker home")
	# Cancellation returns prepaid wood even after pickup.
	var before_wood: int = inventory.get_resource_amount("wood")
	money_before = inventory.money
	var cancelled := place("mud-road", Vector2i(16, 9))
	check(cancelled != null and placement.finish_placement(), "cancellable road confirms")
	wait_for_cargo()
	placement.pending_removals.assign([cancelled])
	check(placement.confirm_removals(), "road cancellation uses confirmation")
	check(inventory.get_resource_amount("wood") == before_wood and inventory.money == money_before and services.construction.cargo.is_empty(), "canceled road returns wood and money once, including carried wood")
	check(not placement.confirm_removals(), "road cannot refund twice")
	# Unfinished support is not an operating road and may be canceled safely.
	var old_hut_road := work.grid.remove_building(Vector2i(13, 9))
	old_hut_road.queue_free()
	before_wood = inventory.get_resource_amount("wood")
	money_before = inventory.money
	var replacement := place("mud-road", Vector2i(13, 9))
	check(replacement != null and placement.finish_placement(), "builder-hut access lane can be replaced")
	wait_for_cargo()
	placement.pending_removals.assign([replacement])
	check(placement.confirm_removals() and work.grid.get_building(Vector2i(13, 9)) == null, "unfinished supporting lane can be canceled without pretending it was operational")
	check(inventory.get_resource_amount("wood") == before_wood and inventory.money == money_before, "canceled supporting lane refunds all prepaid costs")
	await process_frame
	var restored_lane := place("mud-road", Vector2i(13, 9))
	check(restored_lane != null and placement.finish_placement(), "replacement lane can be commissioned after cancellation")
	finish_sites()
	check(restored_lane.is_operational(), "builder resumes normally after an access-lane cancellation")
	check(save.save_game() and save.load_game(), "finished roads save and reload")
	check(work.grid.get_building(Vector2i(13, 9)).is_operational(), "existing completed roads remain built on reload")
	main.queue_free()
	await process_frame
	print("ROAD CONSTRUCTION RESULT: %s failures" % failures)
	quit(1 if failures else 0)
