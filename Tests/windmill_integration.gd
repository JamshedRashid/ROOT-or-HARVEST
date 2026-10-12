extends "res://Tests/delivery_integration.gd"
func run() -> void:
 fixture_production = false
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-windmill-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 check(placement.catalog.validate().is_empty(), "catalog and all recipe references are valid")
 add("large_building", Vector2i(15, 13))
 add("woodshed", Vector2i(19, 13))
 var mill := add("mill", Vector2i(17, 17)) as ProductionBuilding
 var field := add("brine_field", Vector2i(17, 20)) as Crop
 check(mill.building_data.display_name == "Windmill" and mill.building_data.recipes.size() == 3, "Windmill has three selectable recipes")
 check(field.building_data.display_name == "Salt Field" and field.crop_data.produced_item.item_id == "brine", "Salt Field produces brine")
 inventory.resources = {"wheat": 2, "wood": 10, "sugarcane": 6}
 field.finish_growing()
 var farmer := worker("farmer")
 assign(farmer, field)
 until_cargo(farmer)
 check(int(farmer.cargo.get("brine", 0)) == 1 and inventory.get_resource_amount("brine") == 0, "farmer collects one brine into carried cargo")
 until_home(farmer)
 check(inventory.get_resource_amount("brine") == 1 and not field.is_finished, "brine delivered once and field renews")
 inventory.resources["brine"] = 4
 var expected := {"default": {"wheat": 2, "wood": 1}, "sugar": {"sugarcane": 6, "wood": 2}, "salt": {"brine": 4, "wood": 2}}
 for id: String in expected:
  check(mill.start_recipe(id), "Make activates " + id)
  var recipe := mill.active_recipe()
  check(recipe.inputs == expected[id] and recipe.duration == 30.0, id + " matches exact ingredients and thirty-second duration")
  var output: String = recipe.outputs.keys()[0]
  for i in range(5000):
   mill._process(0.1)
   if inventory.get_resource_amount(output) == 1: break
  check(inventory.get_resource_amount(output) == 1, output + " uses physical ingredient collection and produces one batch")
  mill.set_enabled(false)
 check(inventory.get_resource_amount("wood") == 5 and inventory.get_resource_amount("wheat") == 0 and inventory.get_resource_amount("sugarcane") == 0 and inventory.get_resource_amount("brine") == 0, "all three recipes consume exact quantities without duplicates")
 for data: BuildingData in placement.catalog.buildings:
  for recipe: RecipeData in data.recipes:
   if recipe.outputs.has("sugar"): check(data.building_type == "mill", "only Windmill can produce sugar")
 check(save.save_game(), "new resources and recipes save")
 await reload()
 check(inventory.get_resource_amount("salt") == 1 and (work.grid.get_building(Vector2i(17, 20)) as Crop).crop_data.produced_item.item_id == "brine", "salt and salt field survive reload")
 var workshop := add("gur_workshop", Vector2i(23, 17)) as ProductionBuilding
 var cane: int = inventory.get_resource_amount("sugarcane")
 workshop.restore_production({"enabled": true, "selected_recipe": "sugar", "batch": {"id": "sugar", "inputs": {"sugarcane": 2}, "outputs": {"sugar": 1}, "output": "sugar", "quantity": 1, "duration": 30, "elapsed": 10}})
 check(workshop.selected_recipe == "gur" and workshop.batch.is_empty() and inventory.get_resource_amount("sugarcane") == cane + 2, "old Gur sugar batch refunds ingredients and switches to gur")
 ui.selection_actions.open_recipes(work.grid.get_building(Vector2i(17, 17)))
 check(ui.selection_actions.recipes_row.get_child_count() == 3, "Craft shows flour sugar and salt cards")
 main.queue_free()
 await process_frame
 print("WINDMILL RESULT: ", failures, " failures")
 quit(1 if failures else 0)
