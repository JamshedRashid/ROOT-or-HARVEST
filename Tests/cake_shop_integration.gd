extends "res://Tests/delivery_integration.gd"
func run() -> void:
 fixture_production=false
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://cake-shop-integration.json"
 root.add_child(main)
 await process_frame
 save=main.get_node("SaveManager")
 placement=main.get_node("BuildingPlacement")
 work=main.get_node("FarmWork")
 inventory=main.get_node("Inventory")
 ui=main.get_node("UI")
 freeze()
 check(placement.catalog.validate().is_empty(),"Café catalog validates")
 add("large_building",Vector2i(15,13))
 add("dairy_store",Vector2i(21,13))
 add("woodshed",Vector2i(19,13))
 var cafe := add("cake_shop",Vector2i(17,17)) as ProductionBuilding
 check(cafe != null and cafe.building_data.recipes.size()==7,"Café has five recipes")
 var expected := [{"flour":5,"eggs":1,"butter":1},{"batter":3,"sugar":10,"energy":3},{"pumpkins":10,"sugarcane":15,"wheat":15,"wood":30},{"chocolate_bar":1,"batter":1,"energy":3},{"apples":3,"batter":1,"energy":3},{"strawberries":3,"batter":1,"energy":3},{"cheese":1,"batter":1,"energy":3}]
 var times := [1080,2160,6480,6480,3240,1440,4320]
 for i in range(7):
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
 for i in range(7):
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
 check(cafe.building_data.build_cost==0 and cafe.building_data.resource_costs=={"wood":10},"Cake Shop costs exactly ten Wood")
 ui.selection_actions.open_recipes(cafe)
 check(ui.selection_actions.recipes_row.get_child_count()==7,"seven craft cards in requested order")
 ui.selection_actions.close_recipes()
 check(save.save_game(),"Cake Shop and goods save")
 await reload()
 check(by_type("cake_shop") != null,"Cake Shop survives reload")
 main.queue_free()
 await process_frame
 print("CAKE SHOP RESULT: ",failures," failures")
 quit(1 if failures else 0)
