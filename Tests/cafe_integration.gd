extends "res://Tests/delivery_integration.gd"
func run() -> void:
 fixture_production=false
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://cafe-integration.json"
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
 var cafe := add("cafe",Vector2i(17,17)) as ProductionBuilding
 check(cafe != null and cafe.building_data.recipes.size()==5,"Café has five recipes")
 var expected := [{"coffee_beans":5,"well_water":1},{"chocolate_bar":2,"milk":1,"ceramic_mug":1,"well_water":1,"marshmallow":1},{"coffee_beans":5,"hot_cocoa":1,"chocolate_bar":1,"well_water":1},{"salmon":1,"baguette":1,"cheese":1,"tomatoes":2},{"hot_cocoa":1,"peppermint":2}]
 var times := [7200,4320,7200,1620,5040]
 for i in range(5):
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
 for i in range(5):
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
  for t in range(6000):
   cafe._process(0.1)
   if not cafe.batch.is_empty(): break
  check(not cafe.batch.is_empty(),"worker collects ingredients " + recipe.recipe_id)
  cafe._process(recipe.duration)
  for t in range(3000):
   cafe._process(0.1)
   if inventory.get_resource_amount(recipe.outputs.keys()[0])==1: break
  check(inventory.get_resource_amount(recipe.outputs.keys()[0])==1,"one finished product delivered " + recipe.recipe_id)
  cafe.set_enabled(false)
 cafe.cancel_batch()
 inventory.resources={"coffee_beans":5}
 cafe.start_recipe("cup_of_coffee")
 well=by_type("drinking_well")
 well.building_data.drinking_water_source=false
 for t in range(3000): cafe._process(0.1)
 check(cafe.batch.is_empty() and int(cafe.supplies.get("coffee_beans",0))==5,"available beans held while waiting for Well")
 check(save.save_game(),"partial ingredients save")
 await reload()
 cafe=by_type("cafe") as ProductionBuilding
 check(cafe.batch.is_empty() and int(cafe.supplies.get("coffee_beans",0))==5,"partial ingredients survive reload")
 cafe.ensure_runner()
 for t in range(4000):
  cafe._process(0.1)
  if not cafe.batch.is_empty(): break
 check(not cafe.batch.is_empty(),"restored worker completes supplies from Well")
 inventory.resources["butter"]=inventory.storage_capacity("dairy")
 cafe._process(7200)
 check(not cafe.batch.is_empty() and inventory.get_resource_amount("cup_of_coffee")==0,"full Storehouse holds completed batch safely")
 cafe.cancel_batch()
 check(inventory.get_resource_amount("well_water")==0 and inventory.get_resource_amount("coffee_beans")==5,"cancellation refunds beans without inventing stored water")
 ui.selection_actions.open_recipes(cafe)
 check(ui.selection_actions.recipes_row.get_child_count()==5,"five craft cards")
 check(save.save_game(),"Café state saves")
 await reload()
 check(by_type("cafe") != null,"Café survives reload")
 ui.selection_actions._process(0.21)
 check(not ui.selection_actions.recipe_panel.visible,"reload closes stale craft menu safely")
 main.queue_free()
 await process_frame
 print("CAFE RESULT: ",failures," failures")
 quit(1 if failures else 0)
