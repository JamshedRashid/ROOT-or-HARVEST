extends "res://Tests/delivery_integration.gd"
func freeze() -> void:
 super.freeze()
 work.storage_deliveries = true
func run() -> void:
 fixture_production = false
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-storage-routes-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var dummy := work.grid.remove_building(Vector2i(10, 5))
 dummy.queue_free()
 await process_frame
 var silo := add("large_building", Vector2i(15, 13))
 var store := add("dairy_store", Vector2i(21, 13))
 add("woodshed", Vector2i(19, 13))
 var mill := add("mill", Vector2i(17, 17)) as ProductionBuilding
 var crop := add("crop", Vector2i(16, 20)) as Crop
 inventory.resources = {"wood": 5}
 check(silo.building_data.display_name == "Silo" and store.building_data.display_name == "Storehouse", "old storage identities now present as Silo and Storehouse")
 check(inventory.storage_kind("wheat") == "crops" and inventory.storage_kind("brine") == "crops" and inventory.storage_kind("flour") == "dairy" and inventory.storage_kind("eggs") == "dairy", "raw crops and finished goods use separate capacities")
 crop.finish_growing()
 var farmer := worker("farmer")
 assign(farmer, crop)
 until_cargo(farmer)
 check(inventory.get_resource_amount("wheat") == 0, "harvest stays carried until Silo arrival")
 for i in range(4000):
  tick(farmer, 1)
  if inventory.get_resource_amount("wheat") > 0: break
 check(work.grid.world_to_grid(farmer.global_position) in work.access_cells(silo) and inventory.get_resource_amount("wheat") > 0, "farmer unloads raw wheat at Silo rather than home")
 var cow := by_type("cow_shed") as MilkCow
 cow.milk_ready = true
 var keeper := worker("dairy")
 assign(keeper, cow)
 until_cargo(keeper)
 for i in range(4000):
  tick(keeper, 1)
  if inventory.get_resource_amount("milk") > 0: break
 check(inventory.get_resource_amount("milk") == 1 and work.grid.world_to_grid(keeper.global_position) in work.access_cells(store), "milk arrives at general Storehouse")
 inventory.add_resource("wheat", 1)
 mill.start_recipe("default")
 for i in range(4000):
  mill._process(0.1)
  if not mill.batch.is_empty(): break
 mill._process(30)
 check(inventory.get_resource_amount("flour") == 0 and int(mill.pending_outputs.get("flour", 0)) == 1, "finished flour waits at workshop before Storehouse delivery")
 mill.set_enabled(false)
 for i in range(4000):
  mill._process(0.1)
  if mill.supply_runner.state == "OUTPUT_CARRYING": break
 check(int(mill.supply_runner.cargo.get("flour", 0)) == 1 and inventory.get_resource_amount("flour") == 0, "paused workshop still dispatches completed goods")
 check(save.save_game(), "output cargo saves mid-trip")
 await reload()
 mill = work.grid.get_building(Vector2i(17, 17)) as ProductionBuilding
 for i in range(4000):
  mill._process(0.1)
  if mill.supply_runner.state == "OUTPUT_UNLOADING": break
 var path: String = save.save_path
 save.save_path = "user://missing-storehouse-directory/farm.json"
 mill._process(1.1)
 check(inventory.get_resource_amount("flour") == 0 and int(mill.supply_runner.cargo.get("flour", 0)) == 1, "failed output save retains goods in cargo without credit")
 save.save_path = path
 mill._process(1.1)
 check(inventory.get_resource_amount("flour") == 1 and mill.supply_runner.cargo.is_empty(), "output retry credits Storehouse exactly once")
 check(save.save_game(), "completed storage delivery saves")
 await reload()
 check(inventory.get_resource_amount("flour") == 1 and inventory.get_resource_amount("milk") == 1 and inventory.get_resource_amount("wood") == 4, "reload preserves old and delivered goods with exact material costs")
 var coop := add("chicken_coop", Vector2i(24, 17)) as ProductionBuilding
 coop.start_recipe("eggs")
 coop._process(0)
 check(not coop.batch.is_empty(), "supplied chicken coop starts an egg batch")
 coop._process(float(coop.batch.duration))
 check(inventory.get_resource_amount("eggs") == 0 and not coop.pending_outputs.is_empty(), "eggs wait at farm for Storehouse delivery")
 coop.set_enabled(false)
 for i in range(4000):
  coop._process(0.1)
  if inventory.get_resource_amount("eggs") > 0: break
 check(inventory.get_resource_amount("eggs") > 0 and coop.pending_outputs.is_empty(), "farm eggs reach the same general Storehouse")
 var feed_mill := add("feed_mill", Vector2i(25, 23))
 store = work.grid.get_building(Vector2i(21, 13))
 keeper = worker("dairy")
 check(keeper.feed_delivery.valid_source(store) and not keeper.feed_delivery.valid_source(feed_mill), "animal feed is collected from Storehouse after production")
 cow = by_type("cow_shed") as MilkCow
 cow.feed_exempt = false
 cow.feed_reserved = false
 cow.milk_ready = false
 cow.feed_stock = 0
 inventory.add_resource("animal_feed", 1)
 check(keeper.feed_delivery.begin(), "dairy keeper accepts Storehouse feed job")
 for i in range(4000):
  tick(keeper, 1)
  if keeper.feed_delivery.carried > 0: break
 check(keeper.feed_delivery.carried == 1 and work.grid.world_to_grid(keeper.global_position) in work.access_cells(store), "feed pickup happens at Storehouse")
 for i in range(4000):
  tick(keeper, 1)
  if cow.feed_stock > 0: break
 check(cow.feed_stock == 1 and inventory.get_resource_amount("animal_feed") == 0, "Storehouse feed reaches the animal exactly once")
 check(placement.catalog.validate().is_empty(), "catalog permits all categorized goods")
 main.queue_free()
 await process_frame
 print("STORAGE ROUTES RESULT: ", failures, " failures")
 quit(1 if failures else 0)
