extends "res://Tests/delivery_integration.gd"
var bakery: ProductionBuilding
func complete_recipe(id: String) -> void:
 check(bakery.start_recipe(id), "Make selects " + id)
 var recipe := bakery.active_recipe()
 var product: String = recipe.outputs.keys()[0]
 var before: int = inventory.get_resource_amount(product)
 for i in range(10000):
  bakery._process(0.1)
  if not bakery.batch.is_empty(): break
 check(not bakery.batch.is_empty(), id + " starts after physical ingredient collection")
 bakery._process(recipe.duration - 0.1)
 check(bakery.pending_outputs.is_empty(), id + " waits for exact production time")
 bakery._process(0.11)
 check(int(bakery.pending_outputs.get(product, 0)) == 1 and inventory.get_resource_amount(product) == before, id + " produces one unit waiting for delivery")
 bakery.set_enabled(false)
 for i in range(10000):
  bakery._process(0.1)
  if inventory.get_resource_amount(product) == before + 1: break
 check(inventory.get_resource_amount(product) == before + 1, id + " arrives once in Storehouse")
 var store: Building = bakery.supply_runner.source_for(product)
 check(store != null and store.building_data.storage_category == "dairy" and work.grid.world_to_grid(bakery.supply_runner.global_position) in work.access_cells(store), id + " physically unloads at Storehouse")
 for i in range(3000):
  bakery._process(0.1)
  if bakery.supply_runner.state == "RESTING": break
func run() -> void:
 fixture_production = false
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-bakery-menu-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 add("dairy_store", Vector2i(21, 13))
 add("large_building", Vector2i(15, 13))
 bakery = add("bakery", Vector2i(17, 17)) as ProductionBuilding
 var ids: Array[String] = []
 for recipe: RecipeData in bakery.building_data.recipes: ids.append(recipe.recipe_id)
 check(ids == ["dough", "bread", "butter_bread", "egg_buns"], "Bakery has exactly four recipes in requested order")
 var expected := {
  "dough": [{"flour": 4, "eggs": 2, "mustard_oil": 1}, 60.0],
  "bread": [{"dough": 1, "eggs": 1}, 90.0],
  "butter_bread": [{"dough": 1, "eggs": 2, "butter": 1}, 120.0],
  "egg_buns": [{"flour": 2, "eggs": 2, "gur": 1}, 40.0]}
 for recipe: RecipeData in bakery.building_data.recipes:
  check(recipe.inputs == expected[recipe.recipe_id][0] and recipe.duration == expected[recipe.recipe_id][1], recipe.display_name + " has exact ingredients and duration")
  inventory.resources = recipe.inputs.duplicate(true)
  await complete_recipe(recipe.recipe_id)
 check(placement.catalog.item_for("butter_bread").display_name == "Butter Bun", "Butter Bun retains old goods identity for saved stock")
 var oil: BuildingData = placement.catalog.building_for("oil_mill")
 check(oil.recipes[0].inputs == {"mustard": 2} and oil.recipes[0].outputs == {"mustard_oil": 1, "oil_cake": 1} and oil.recipes[0].duration == 25.0, "existing Oil Mill recipe remains unchanged and supplies Mustard Oil")
 inventory.resources = {"flour": 4, "eggs": 3}
 bakery.start_recipe("dough")
 for i in range(10000):
  bakery._process(0.1)
  if int(bakery.supplies.get("flour", 0)) == 4 and int(bakery.supplies.get("eggs", 0)) == 2: break
 check(bakery.batch.is_empty() and int(bakery.supplies.get("flour", 0)) == 4, "Dough holds flour and eggs while waiting for Mustard Oil")
 check(save.save_game(), "partial Dough ingredients save")
 await reload()
 bakery = work.grid.get_building(Vector2i(17, 17)) as ProductionBuilding
 inventory.add_resource("mustard_oil", 1)
 await complete_recipe("dough")
 await complete_recipe("bread")
 check(inventory.get_resource_amount("bread") == 1 and inventory.get_resource_amount("dough") == 0 and inventory.get_resource_amount("eggs") == 0, "Dough to Bread chain consumes exact ingredients through Storehouse")
 check(save.save_game(), "Bakery production saves")
 await reload()
 check(inventory.get_resource_amount("bread") == 1, "Bread survives reload without duplicates")
 check(placement.catalog.validate().is_empty(), "all Bakery ingredients and outputs remain valid")
 main.queue_free()
 await process_frame
 print("BAKERY MENU RESULT: ", failures, " failures")
 quit(1 if failures else 0)
