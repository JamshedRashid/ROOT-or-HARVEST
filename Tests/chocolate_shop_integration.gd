extends "res://Tests/delivery_integration.gd"
func run() -> void:
 fixture_production=false
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://chocolate-shop-integration.json"
 root.add_child(main)
 await process_frame
 save=main.get_node("SaveManager")
 placement=main.get_node("BuildingPlacement")
 work=main.get_node("FarmWork")
 inventory=main.get_node("Inventory")
 ui=main.get_node("UI")
 freeze()
 check(placement.catalog.item_for("fancy_cake").sell_price==80 and placement.catalog.item_for("decorated_cake").sell_price==100,"temporary low cake sale prices")
 check(placement.catalog.validate().is_empty(),"Chocolate Shop catalog validates")
 add("large_building",Vector2i(15,13))
 add("dairy_store",Vector2i(21,13))
 add("woodshed",Vector2i(19,13))
 var cafe := add("chocolate_shop",Vector2i(17,17)) as ProductionBuilding
 check(cafe != null and cafe.building_data.recipes.size()==3,"Chocolate Shop has three recipes")
 var expected := [{"cocoa":3,"sugar":2,"milk":1},{"cake":1,"chocolate_bar":3,"strawberries":2},{"cake":1,"chocolate_bar":3,"candy_canes":1}]
 var times := [3240,1080,2160]
 for i in range(3):
  var recipe: RecipeData=cafe.building_data.recipes[i]
  check(recipe.inputs==expected[i] and recipe.duration==times[i] and recipe.outputs.values()==[1],"exact recipe and timer " + recipe.recipe_id)
 cafe.ensure_runner()
 var runner := cafe.supply_runner
 check(runner.source_for("well_water")==by_type("drinking_well"),"clean water source is Well")
 var well := by_type("drinking_well")
 well.building_data=well.building_data.duplicate()
 well.building_data.drinking_water_source=false
 inventory.resources={"well_water":20,"coffee_beans":5}
 check(runner.source_for("well_water")==null,"stocked water and Pond cannot substitute for Well")
 well.building_data.drinking_water_source=true
 inventory.resources={}
 cafe.start_recipe("fancy_cake")
 for tick in range(60): cafe._process(0.1)
 check(cafe.batch.is_empty(),"missing ingredients never start production")
 for i in range(3):
  var recipe: RecipeData=cafe.building_data.recipes[i]
  inventory.resources=recipe.inputs.duplicate(true)
  inventory.resources.erase("well_water")
  cafe.supplies.clear()
  cafe.batch.clear()
  cafe.collecting_recipe.clear()
  cafe.pending_outputs.clear()
  runner.cargo.clear()
  runner.state="RESTING"
  runner.output_delivery=false
  check(cafe.start_recipe(recipe.recipe_id),"Make activates " + recipe.recipe_id)
  for t in range(9000):
   cafe._process(0.1)
   if not cafe.batch.is_empty(): break
  check(not cafe.batch.is_empty(),"worker collects ingredients " + recipe.recipe_id)
  cafe._process(recipe.duration)
  for t in range(3000):
   cafe._process(0.1)
   if inventory.get_resource_amount(recipe.outputs.keys()[0])==1: break
  check(inventory.get_resource_amount(recipe.outputs.keys()[0])==1,"one finished product delivered " + recipe.recipe_id)
  cafe.set_enabled(false)
 check(cafe.building_data.build_cost==0 and cafe.building_data.resource_costs=={"wood":20},"Chocolate Shop costs exactly twenty Wood")
 ui.selection_actions.open_recipes(cafe)
 check(ui.selection_actions.recipes_row.get_child_count()==3,"three craft cards in requested order")
 ui.selection_actions.close_recipes()
 check(save.save_game(),"Chocolate Shop and goods save")
 await reload()
 check(by_type("chocolate_shop") != null,"Chocolate Shop survives reload")
 main.queue_free()
 await process_frame
 print("CHOCOLATE SHOP RESULT: ",failures," failures")
 quit(1 if failures else 0)
