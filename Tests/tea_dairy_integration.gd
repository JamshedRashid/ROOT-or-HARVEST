extends "res://Tests/delivery_integration.gd"
func freeze() -> void:
 super.freeze()
 work.storage_deliveries = true
func run() -> void:
 fixture_production = false
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-tea-dairy-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var silo := add("large_building", Vector2i(15, 13))
 var woodshed := add("woodshed", Vector2i(19, 13))
 var store := add("dairy_store", Vector2i(21, 13))
 var farmer := worker("farmer")
 inventory.resources = {}
 var grove := by_type("bamboo") as Crop
 grove.finish_growing()
 assign(farmer, grove)
 until_cargo(farmer)
 check(int(farmer.cargo.get("bamboo", 0)) == 1 and not farmer.cargo.has("wood"), "farmer harvests exactly one bamboo")
 until_home(farmer)
 check(inventory.get_resource_amount("bamboo") == 1 and inventory.storage_kind("bamboo") == "crops", "farmer delivers bamboo to Silo")
 var legacy_grove := add("bamboo", Vector2i(12, 20), {"growth_progress": 0.7}) as Crop
 check(is_equal_approx(legacy_grove.growth_progress, 0.7), "existing bamboo grove progress migrates into crop without reset")
 check(not work.eligible(worker("woodcutter"), legacy_grove), "woodcutters no longer harvest bamboo crops")
 inventory.resources = {}
 var cutter := worker("woodcutter")
 cutter.release_job()
 cutter.cargo = {"wood": 2, "bamboo": 2}
 cutter.begin_return()
 for step in range(4000):
  tick(cutter, 1)
  if inventory.get_resource_amount("wood") == 2: break
 check(inventory.get_resource_amount("bamboo") == 0 and int(cutter.cargo.get("bamboo", 0)) == 2 and work.grid.world_to_grid(cutter.global_position) in work.access_cells(woodshed), "old mixed cargo unloads wood only at Woodshed")
 check(save.save_game(), "old bamboo cargo saves between storage stops")
 await reload()
 cutter = worker("woodcutter")
 silo = work.grid.get_building(Vector2i(15, 13))
 for step in range(4000):
  tick(cutter, 1)
  if inventory.get_resource_amount("bamboo") == 2: break
 check(inventory.get_resource_amount("wood") == 2 and inventory.get_resource_amount("bamboo") == 2 and work.grid.world_to_grid(cutter.global_position) in work.access_cells(silo), "old carried bamboo safely reaches Silo after reload without duplicating wood")
 inventory.money = 10000
 inventory.resources = {"wood": 6, "bamboo": 4, "rope": 2}
 add("builder_yard", Vector2i(13, 3))
 add("mud-road", Vector2i(17, 19))
 var construction_money: int = inventory.money
 var tea := place("tea_stall", Vector2i(17, 17)) as ProductionBuilding
 check(tea != null and tea.building_data.resource_costs == {"wood": 6, "bamboo": 4, "rope": 2}, "Tea Stall purchase uses exact construction materials")
 check(inventory.money == construction_money, "Tea Stall charges only requested materials, no additional coins")
 placement.cancel_placement_session()
 await process_frame
 check(inventory.resources == {"wood": 6, "bamboo": 4, "rope": 2}, "cancelled Tea Stall returns every material")
 tea = place("tea_stall", Vector2i(17, 17)) as ProductionBuilding
 check(placement.finish_placement() and not tea.is_operational(), "confirmed Tea Stall waits for builder")
 var services: SoloServices = main.get_node("SoloServices")
 var delivered_bamboo := false
 for step in range(10000):
  services._process(0.1)
  delivered_bamboo = delivered_bamboo or int(services.construction.cargo.get("bamboo", 0)) > 0
  if not services.construction.busy(): break
 check(tea.is_operational() and delivered_bamboo and inventory.get_resource_amount("bamboo") == 0, "builder carries bamboo and finishes Tea Stall")
 var dairy := add("dairy_workshop", Vector2i(24, 17)) as ProductionBuilding
 var dairy_ids: Array[String] = []
 for recipe: RecipeData in dairy.building_data.recipes: dairy_ids.append(recipe.recipe_id)
 var tea_ids: Array[String] = []
 for recipe: RecipeData in tea.building_data.recipes: tea_ids.append(recipe.recipe_id)
 check(dairy_ids == ["condensed_milk", "cream", "butter"], "Dairy Workshop menu order is exact")
 check(tea_ids == ["green_tea", "regular_tea", "masala_tea", "malai_tea"], "Tea Stall has exactly four drinks in requested order")
 var expected := {
  "condensed_milk": [{"milk": 2, "sugar": 1, "wood": 1}, 60.0],
  "cream": [{"milk": 3, "wood": 1}, 60.0],
  "butter": [{"cream": 2, "salt": 2, "sugar": 1}, 120.0],
  "green_tea": [{"tea_leaves": 2, "sugar": 1}, 30.0],
  "regular_tea": [{"tea_leaves": 2, "milk": 1, "condensed_milk": 1}, 60.0],
  "masala_tea": [{"tea_leaves": 2, "ginger": 1, "lemon": 2}, 180.0],
  "malai_tea": [{"tea_leaves": 2, "milk": 2, "cream": 1}, 180.0]}
 for factory: ProductionBuilding in [dairy, tea]:
  for recipe: RecipeData in factory.building_data.recipes:
   check(recipe.inputs == expected[recipe.recipe_id][0] and recipe.duration == expected[recipe.recipe_id][1] and recipe.outputs == {recipe.recipe_id: 1}, recipe.recipe_id + " matches exact ingredients duration and single output")
   inventory.resources = recipe.inputs.duplicate(true)
   check(factory.start_recipe(recipe.recipe_id), "Make starts " + recipe.recipe_id)
   for step in range(10000):
    factory._process(0.1)
    if not factory.batch.is_empty(): break
   check(not factory.batch.is_empty() and inventory.resources.values().all(func(value): return int(value) == 0), recipe.recipe_id + " physically fetches and consumes exact inputs")
   factory._process(recipe.duration - 0.1)
   check(factory.pending_outputs.is_empty(), recipe.recipe_id + " respects production timer")
   factory._process(0.11)
   check(int(factory.pending_outputs.get(recipe.recipe_id, 0)) == 1 and inventory.get_resource_amount(recipe.recipe_id) == 0, recipe.recipe_id + " waits for Storehouse transport")
   factory.set_enabled(false)
   for step in range(10000):
    factory._process(0.1)
    if inventory.get_resource_amount(recipe.recipe_id) == 1: break
   check(inventory.get_resource_amount(recipe.recipe_id) == 1 and factory.pending_outputs.is_empty(), recipe.recipe_id + " delivered once to Storehouse")
   for step in range(2000):
    factory._process(0.1)
    if factory.supply_runner.state == "RESTING": break
 inventory.resources = {"milk": 2, "wood": 1}
 dairy.start_recipe("condensed_milk")
 for step in range(10000):
  dairy._process(0.1)
  if int(dairy.supplies.get("milk", 0)) == 2 and int(dairy.supplies.get("wood", 0)) == 1: break
 check(dairy.batch.is_empty() and int(dairy.supplies.get("milk", 0)) == 2, "Dairy holds available ingredients while waiting for sugar")
 check(save.save_game(), "partial dairy supplies save")
 await reload()
 dairy = work.grid.get_building(Vector2i(24, 17)) as ProductionBuilding
 tea = work.grid.get_building(Vector2i(17, 17)) as ProductionBuilding
 check(int(dairy.supplies.get("milk", 0)) == 2 and tea.is_operational(), "partial ingredients and completed Tea Stall survive reload")
 inventory.add_resource("sugar", 1)
 for step in range(10000):
  dairy._process(0.1)
  if not dairy.batch.is_empty(): break
 check(not dairy.batch.is_empty(), "missing sugar arrival starts dairy batch")
 dairy._process(60)
 dairy.set_enabled(false)
 for step in range(10000):
  dairy._process(0.1)
  if inventory.get_resource_amount("condensed_milk") == 1: break
 check(inventory.get_resource_amount("condensed_milk") == 1, "resumed dairy output arrives exactly once")
 inventory.resources = {"tea_leaves": 2, "milk": 1, "condensed_milk": 1}
 tea.start_recipe("regular_tea")
 for step in range(10000):
  tea._process(0.1)
  if not tea.batch.is_empty(): break
 check(not tea.batch.is_empty(), "Tea Stall uses new dairy product through existing Storehouse runner")
 inventory.resources["butter"] = inventory.storage_capacity("dairy")
 tea._process(60)
 check(not tea.batch.is_empty() and tea.pending_outputs.is_empty(), "full Storehouse keeps completed tea batch safely waiting")
 inventory.resources["butter"] = 0
 tea._process(0.1)
 tea.set_enabled(false)
 for step in range(10000):
  tea._process(0.1)
  if inventory.get_resource_amount("regular_tea") == 1: break
 check(inventory.get_resource_amount("regular_tea") == 1, "complete dairy-to-tea chain delivers tea")
 check(placement.catalog.validate().is_empty(), "all new recipes and construction resources are obtainable in valid catalog")
 check(save.save_game(), "finished tea chain saves")
 await reload()
 check(inventory.get_resource_amount("regular_tea") == 1, "finished drink survives reload")
 main.queue_free()
 await process_frame
 print("TEA DAIRY RESULT: ", failures, " failures")
 quit(1 if failures else 0)
