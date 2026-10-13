extends "res://Tests/delivery_integration.gd"
func run() -> void:
 fixture_production=false
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://candy-shop-integration.json"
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
 var cafe := add("candy_shop",Vector2i(17,17)) as ProductionBuilding
 check(cafe != null and cafe.building_data.recipes.size()==5,"Café has five recipes")
 var expected := [{"peppermint":5,"sugar":3,"energy":5},{"chocolate_bar":2,"strawberries":6,"energy":2},{"corn_starch":3,"sugar":3,"energy":5},{"chocolate_bar":3,"candy_corn":1,"cotton_yarn":1},{"sugar":1,"corn_starch":1,"salt":1,"well_water":1}]
 var times := [4320,1620,4320,1440,12960]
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
 for i in range(6):
  var recipe: RecipeData=cafe.building_data.recipes[i if i<5 else 3]
  inventory.resources=recipe.inputs.duplicate(true)
  if i==5:
   inventory.resources.erase("cotton_yarn")
   inventory.resources["wool_yarn"]=1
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
  if i==5: check(cafe.batch.inputs.has("wool_yarn") and not cafe.batch.inputs.has("cotton_yarn"),"bag accepts Wool Yarn without Cotton Yarn")
  cafe._process(recipe.duration)
  for t in range(3000):
   cafe._process(0.1)
   if inventory.get_resource_amount(recipe.outputs.keys()[0])==1: break
  check(inventory.get_resource_amount(recipe.outputs.keys()[0])==1,"one finished product delivered " + recipe.recipe_id)
  cafe.set_enabled(false)
 cafe.cancel_batch()
 cafe.selected_recipe="trick_or_treat_bag"
 cafe.collecting_recipe.clear()
 inventory.resources={"cotton_yarn":1}
 cafe.supply_runner.cargo={"wool_yarn":1}
 check(cafe.supply_recipe().inputs.has("wool_yarn") and not cafe.supply_recipe().inputs.has("cotton_yarn"),"held Wool Yarn wins over newly available Cotton Yarn")
 cafe.cancel_batch()
 inventory.resources={"chocolate_bar":3,"candy_corn":1}
 cafe.start_recipe("trick_or_treat_bag")
 for t in range(4000): cafe._process(0.1)
 check(cafe.batch.is_empty() and int(cafe.supplies.get("chocolate_bar",0))==3 and int(cafe.supplies.get("candy_corn",0))==1,"bag holds other ingredients while waiting for either yarn")
 check(save.save_game(),"partial bag ingredients save")
 await reload()
 cafe=by_type("candy_shop") as ProductionBuilding
 inventory.resources["wool_yarn"]=1
 for t in range(4000):
  cafe._process(0.1)
  if not cafe.batch.is_empty(): break
 check(cafe.batch.inputs.has("wool_yarn"),"saved bag resumes with newly supplied Wool Yarn")
 cafe.set_enabled(false)
 ui.selection_actions.open_recipes(cafe)
 check(ui.selection_actions.recipes_row.get_child_count()==5,"five Candy Shop craft cards")
 check(cafe.building_data.build_cost==0 and cafe.building_data.resource_costs=={"wood":10},"construction requires exactly ten Wood")
 check(save.save_game(),"Candy Shop saves")
 ui.selection_actions.close_recipes()
 await reload()
 check(by_type("candy_shop") != null,"Candy Shop survives reload")
 main.queue_free()
 await process_frame
 print("CANDY SHOP RESULT: ",failures," failures")
 quit(1 if failures else 0)
