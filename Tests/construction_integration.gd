extends "res://Tests/delivery_integration.gd"
var services: SoloServices

func step(count: int = 1) -> void:
	for i in range(count):
		services._process(0.1)
		check_walk()

func check_walk() -> void:
	if services.builder.visible and not work.walkable(work.grid.world_to_grid(services.global_position)):
		check(false, "builder never enters an occupied footprint")

func wait_for_cargo() -> void:
	for i in range(1200):
		step()
		if not services.construction.cargo.is_empty(): return
	check(false, "builder reaches storage and picks up cargo")

func finish_sites() -> void:
	for i in range(4000):
		step()
		if not services.construction.busy(): return
	check(false, "queued construction completes in bounded time")

func run() -> void:
	use_legacy_fixture = false
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-construction-test.json"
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
	add("mud-road", Vector2i(13, 10))
	add("mud-road", Vector2i(13, 9))
	var first_hut := place("builder_yard", Vector2i(13, 7))
	check(first_hut != null and placement.finish_placement() and first_hut.is_operational(), "first player-placed Builder Hut opens without circular dependency")
	step()
	check(services.yard() != null and services.builder.visible, "confirmed Builder Hut supplies a visible builder")
	add("dairy_store", Vector2i(16, 4))
	inventory.resources = {"wood": 100, "rope": 20}
	add("mud-road", Vector2i(15, 10))
	var costs: Dictionary = save.get_building_data("fish_kitchen").resource_costs
	var money: int = inventory.money
	var site := place("fish_kitchen", Vector2i(15, 8))
	check(site != null and not site.placement_confirmed and not save.save_game(), "tentative construction cannot autosave")
	placement.cancel_placement_session()
	await process_frame
	check(inventory.money == money and inventory.get_resource_amount("wood") == 100 and inventory.get_resource_amount("rope") == 20, "unconfirmed cancellation returns both costs once")
	site = place("fish_kitchen", Vector2i(15, 8))
	check(placement.finish_placement() and not site.is_operational(), "confirmed workshop remains an inactive construction site")
	check(site.construction.reserved == costs and inventory.get_resource_amount("wood") == 100 - int(costs.wood), "declared costs are charged once and held in site escrow")
	check(inventory.storage_used("wood") == 100 and not site.context().is_empty(), "uncollected reserved timber still occupies storage and workshop cannot run")
	check(not services.available("dock"), "ordinary construction and upgrade projects cannot use the builder simultaneously")
	var remaining_before: Dictionary = site.construction.reserved.duplicate(true)
	var good_path: String = save.save_path
	save.save_path = "user://missing-construction-folder/save.json"
	for i in range(250):
		step()
		if services.construction.phase == "FETCHING" and services.construction.path.is_empty(): break
	check(services.construction.cargo.is_empty() and site.construction.reserved == remaining_before, "failed pickup save returns cargo to reserved materials")
	save.save_path = good_path
	wait_for_cargo()
	check(services.construction.cargo.values()[0] <= BuildingConstruction.CARGO_LIMIT, "builder carries at most three units of one material per trip")
	var cargo_before := services.construction.cargo.duplicate(true)
	var position_before := services.global_position
	check(save.save_game() and save.load_game(), "in-transit construction saves and reloads")
	freeze()
	site = by_type("fish_kitchen")
	check(services.construction.cargo == cargo_before and services.global_position.is_equal_approx(position_before) and not site.is_operational(), "reload preserves builder cargo, location and inactive site")
	for i in range(1200):
		step()
		if int(site.construction.delivered.get("wood", 0)) > 0: break
	check(int(site.construction.delivered.get("wood", 0)) > 0 and not site.is_operational(), "builder visibly delivers timber without opening an unfinished building")
	add("mud-road", Vector2i(3, 13))
	var next := place("woodcutter_home", Vector2i(3, 12))
	check(placement.finish_placement() and not next.is_operational(), "a second confirmed site waits in the construction queue")
	var paid: int = inventory.money
	finish_sites()
	check(site.is_operational() and next.is_operational() and inventory.money == paid, "successive timber and rope trips complete queued buildings without charging twice")
	check(inventory.get_resource_amount("rope") == 20 - int(costs.get("rope", 0)), "rope is charged only by the declared construction cost")
	check(save.save_game() and save.load_game(), "completed construction survives reload")
	freeze()
	check(by_type("fish_kitchen").is_operational() and services.construction.cargo.is_empty(), "reloading completed sites does not repeat construction or cargo")
	add("mud-road", Vector2i(1, 13))
	var cancelled := place("dairy_home", Vector2i(1, 12))
	check(placement.finish_placement(), "cancellable site confirms")
	wait_for_cargo()
	var refund_before: int = inventory.get_resource_amount("wood")
	var refund_money: int = inventory.money
	placement.pending_removals.assign([cancelled])
	check(placement.confirm_removals(), "confirmed cancellation removes a site even while its materials are carried")
	check(services.construction.cargo.is_empty() and inventory.get_resource_amount("wood") == refund_before + int(cancelled.building_data.resource_costs.wood) and inventory.money == refund_money + cancelled.building_data.build_cost, "cancelled site returns all prepaid materials and money exactly once")
	check(not placement.confirm_removals(), "a second cancellation cannot refund the site again")
	# Missing supplies reject the purchase without changing balances.
	await process_frame
	add("mud-road", Vector2i(1, 9))
	var old_wood: int = inventory.get_resource_amount("wood")
	inventory.resources.wood = 0
	var balance: int = inventory.money
	check(place("farmer_home", Vector2i(1, 8)) == null and inventory.money == balance, "exhausted free stock cannot start or charge a construction purchase")
	placement.stop_placement()
	inventory.resources.wood = old_wood
	var before_file := FileAccess.get_file_as_string(save.save_path)
	var pending := place("farmer_home", Vector2i(1, 8))
	save.save_path = "user://missing-construction-folder/save.json"
	check(not placement.finish_placement() and not pending.placement_confirmed and pending.construction.is_empty() and not placement.session_buildings.is_empty(), "failed confirmation stays tentative and can still be cancelled")
	save.save_path = good_path
	check(FileAccess.get_file_as_string(save.save_path) == before_file, "failed confirmation leaves the last durable save untouched")
	placement.cancel_placement_session()
	await process_frame
	var blocked := place("farmer_home", Vector2i(1, 8))
	check(placement.finish_placement(), "blocked-route test site confirms")
	var barriers: Array[Building] = []
	for cell: Vector2i in [Vector2i(0, 8), Vector2i(1, 7), Vector2i(2, 8), Vector2i(0, 9), Vector2i(2, 9), Vector2i(1, 10)]:
		barriers.append(add("bamboo", cell))
	step(20)
	check(not blocked.is_operational() and services.construction.message.contains("unreachable") and services.construction.cargo.is_empty(), "unreachable sites pause without consuming reserved goods")
	for barrier: Building in barriers:
		if barrier is Crop: placement.remove_crop_reference(barrier)
		work.grid.remove_building(barrier.grid_position)
		barrier.queue_free()
	await process_frame
	var woodshed := by_type("woodshed")
	work.grid.remove_building(woodshed.grid_position)
	woodshed.queue_free()
	step(20)
	check(services.construction.message.contains("Woodshed") and services.construction.cargo.is_empty(), "missing material storage pauses construction safely")
	add("woodshed", Vector2i(11, 9))
	wait_for_cargo()
	var deposited: Dictionary = blocked.construction.delivered.duplicate(true)
	var carried := services.construction.cargo.duplicate(true)
	save.save_path = "user://missing-construction-folder/save.json"
	for i in range(1200):
		step()
		if services.construction.path.is_empty(): break
	check(blocked.construction.delivered == deposited and services.construction.cargo == carried, "failed deposit save keeps carried goods and does not duplicate site materials")
	save.save_path = good_path
	for i in range(2000):
		step()
		if services.construction.phase == "BUILDING": break
	check(services.construction.phase == "BUILDING" and blocked.construction.delivered.get("wood", 0) == 8, "clearing the route resumes deliveries and starts building only after all materials arrive")
	check(save.save_game() and save.load_game(), "deposited materials and building progress save together")
	freeze()
	blocked = work.grid.get_building(Vector2i(1, 8))
	check(not blocked.is_operational() and int(blocked.construction.delivered.wood) == 8, "reload preserves deposited material without refetching it")
	save.save_path = "user://missing-construction-folder/save.json"
	step(100)
	check(not blocked.is_operational() and not is_instance_valid(blocked.worker), "failed completion save keeps the home inactive with no worker spawned")
	save.save_path = good_path
	finish_sites()
	check(blocked.is_operational() and services.available("dock"), "saved completion opens the building and releases the builder for dock projects")
	main.queue_free()
	await process_frame
	print("CONSTRUCTION RESULT: %s failures" % failures)
	quit(1 if failures else 0)
