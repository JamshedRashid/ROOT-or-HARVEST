extends "res://Tests/full_plan_integration.gd"

func finish_project(services: SoloServices) -> void:
 for i: int in range(2000):
  services._process(0.1)
  if not services.busy(): return
 check(false, "builder finishes the project within deadline")

func run() -> void:
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-six-role-test.json"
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
 var services: SoloServices = main.get_node("SoloServices")
 inventory.resources["rope"] = 20
 inventory.resources["wood"] = 200
 inventory.money = 10000
 var pond := place("pond", Vector2i(16, 13)) as FishingPond
 var road := place("mud-road", Vector2i(13, 13))
 var home := place("fisherman_home", Vector2i(13, 12)) as FarmerHome
 check(pond != null and home != null, "pond and material-backed fisherman courtyard place")
 placement.finish_placement()
 complete_building_sites()
 freeze()
 pond._process(20)
 check(not pond.fish_ready(), "pond does not create fish before replenishment")
 check(save.save_game(), "partial fish replenishment saves")
 await boat_reload()
 pond = by_type("pond") as FishingPond
 check(is_equal_approx(pond.fish_progress, 20), "partial fish replenishment restores")
 pond._process(25)
 check(pond.fish_ready(), "pond supplies a ready catch after 45 seconds")
 assign(worker("fisherman"), pond)
 until_cargo(worker("fisherman"))
 check(worker("fisherman").cargo.get("fish", 0) == 2 and inventory.get_resource_amount("fish") == 0, "caught fish stay in fisherman cargo until home")
 check(not pond.fish_ready(), "fishing consumes one pond catch")
 await boat_reload()
 check(worker("fisherman").cargo.get("fish", 0) == 2, "saved fisherman restores carried fish")
 until_home(worker("fisherman"))
 check(inventory.get_resource_amount("fish") == 2, "fisherman delivers two fish exactly once")
 await boat_reload()
 check(inventory.get_resource_amount("fish") == 2, "fish delivery does not duplicate on reload")
 var kitchen_road := place("mud-road", Vector2i(20, 11))
 var kitchen := place("fish_kitchen", Vector2i(20, 12)) as ProductionBuilding
 placement.finish_placement()
 complete_building_sites()
 inventory.add_resource("salt", 1)
 check(kitchen != null, "river kitchen construction uses timber and rope")
 await produce("fish_kitchen", "smoked_fish")
 check(inventory.get_resource_amount("smoked_fish") == 2, "fisherman, woodcutter and imported salt combine into smoked fish")
 var money_before: int = inventory.money
 check(boat.dispatch(placement.catalog.item_for("smoked_fish"), 2), "trader exports processed fish")
 next_stage(); next_stage(); next_stage(); next_stage()
 check(inventory.money == money_before + 130, "fish exports pay the solo account once")
 var yard_road := place("mud-road", Vector2i(24, 11))
 var yard := place("builder_yard", Vector2i(24, 12)) as BuilderYard
 placement.finish_placement()
 complete_building_sites()
 check(yard != null and yard.is_operational() and services.yard() != null, "roadside builder hut becomes operational without replacing an existing builder home")
 var resources_before: Dictionary = inventory.resources.duplicate(true)
 money_before = inventory.money
 check(services.start_project("dock"), "builder reserves a quoted dock project")
 check(inventory.money == money_before - 450 and inventory.get_resource_amount("wood") == int(resources_before.wood) - 16 and inventory.get_resource_amount("rope") == int(resources_before.rope) - 3, "dock quote deducts money, timber and farmer-supplied jute rope once")
 check(not boat.dispatch(placement.catalog.item_for("wood"), 1), "boat waits during dock construction")
 check(not services.start_project("dock"), "a second project cannot reserve materials twice")
 services._process(1)
 check(save.save_game(), "builder work checkpoint saves")
 await boat_reload()
 check(services.busy() and str(services.job.id) == "dock", "unfinished dock construction restores")
 finish_project(services)
 check(boat.dock_level == 2 and boat.capacity() == 20, "builder improves shared dock while twenty cargo remains available")
 await boat_reload()
 check(boat.capacity() == 20 and not services.busy(), "completed dock and cleared project restore without another charge")
 boat.hull_condition = 30
 check(boat.capacity() == 20, "worn hull keeps twenty-unit trade available")
 resources_before = inventory.resources.duplicate(true)
 check(services.start_project("repair"), "boat trader can book his own timber repair without a builder trip")
 finish_project(services)
 check(boat.hull_condition == 100 and boat.capacity() == 20 and inventory.get_resource_amount("wood") == int(resources_before.wood) - 3, "repair consumes timber and restores hull without changing twenty-unit cap")
 check(services.start_project("fisherman"), "builder makes improved fishing equipment")
 finish_project(services)
 check(worker("fisherman").move_speed == 4.0, "completed equipment improves fisherman delivery speed")
 await boat_reload()
 check(worker("fisherman").move_speed == 4.0, "equipment benefit persists after reload")
 var actual_path: String = save.save_path
 save.save_path = "user://missing-six-role-folder/test.json"
 resources_before = inventory.resources.duplicate(true)
 money_before = inventory.money
 check(not services.start_project("dock"), "failed project save rejects the booking")
 check(inventory.money == money_before and inventory.resources == resources_before and not services.busy(), "failed booking restores the entire quote")
 save.save_path = actual_path
 check(services.start_project("dock"), "builder can construct the final dock expansion")
 finish_project(services)
 check(boat.capacity() == 20 and boat.dock_level == 3, "final dock unlocks 20 cargo")
 inventory.add_resource(boat.demand_item(), 20)
 var demanded: ItemData = placement.catalog.item_for(boat.demand_item())
 var round_before := boat.market_round
 money_before = inventory.money
 check(boat.dispatch(demanded, 20, "demand"), "district demand accepts a full expanded boat")
 var promised := boat.revenue
 check(promised == roundi(demanded.sell_price * 1.5) * 20, "wanted goods earn a visible fifty-percent premium")
 await boat_reload()
 check(boat.revenue == promised and boat.quantity == 20, "premium quote and expanded cargo survive reload")
 next_stage(); next_stage(); next_stage()
 check(inventory.money == money_before + promised and boat.market_round == round_before + 1, "completed sale pays the locked quote and refreshes demand once")
 await boat_reload()
 check(boat.market_round == round_before + 1 and boat.revenue == 0, "market round and paid export cannot duplicate on reload")
 next_stage()
 check(boat.hull_condition == 90, "expanded boat wears only after its completed round trip")
 services.update_guide()
 check(bool(services.milestones.get("fish", false)) and bool(services.milestones.get("dock", false)), "development guide recognizes fish exports and built dock")
 root.size = Vector2i(390, 844)
 await process_frame
 services.open_projects()
 services.refresh_panel()
 await process_frame
 await process_frame
 check(services.panel.get_global_rect().end.x <= 390 and services.panel.get_global_rect().end.y <= 844, "projects and material quotes fit a phone")
 print("SIX ROLE RESULT: %d failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
