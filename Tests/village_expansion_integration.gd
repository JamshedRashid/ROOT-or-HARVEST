extends "res://Tests/delivery_integration.gd"
func run() -> void:
 fixture_production=false
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://village-expansion-test.json"
 root.add_child(main)
 await process_frame
 save=main.get_node("SaveManager")
 work=main.get_node("FarmWork")
 placement=main.get_node("BuildingPlacement")
 inventory=main.get_node("Inventory")
 ui=main.get_node("UI")
 freeze()
 work.storage_deliveries=true
 add("large_building",Vector2i(19,13))
 add("woodshed",Vector2i(21,13))
 var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Content/village_expansion_manifest.json"))
 check(placement.catalog.validate().is_empty(),"expanded catalog validates")
 check(placement.catalog.buildings.size()==87 and placement.catalog.produce.size()==110,"all 33 entries and 23 items registered")
 var farmer := worker("farmer")
 for entry: Array in manifest.crops:
  var crop := add(entry[0],Vector2i(16,16)) as Crop
  check(crop.crop_data.growth_time==entry[4] and crop.crop_data.harvest_amount==1,"screenshot timer and one-unit yield "+str(entry[0]))
  check(is_equal_approx(crop.stage_1.position.y,-0.1),"model ground origin "+str(entry[0]))
  crop._process(float(entry[4])-0.01)
  check(not crop.is_finished,"no early harvest "+str(entry[0]))
  crop._process(0.02)
  check(crop.is_finished,"crop matures "+str(entry[0]))
  if entry[0]=="clover_field":
   check(not work.eligible(farmer,crop),"nectar reserved for bees, not Silo harvest")
  else:
   inventory.resources={}
   assign(farmer,crop)
   until_cargo(farmer)
   check(farmer.cargo=={str(entry[2]):1},"farmer cuts one "+str(entry[2]))
   until_home(farmer)
   check(inventory.get_resource_amount(entry[2])==1 and not crop.is_finished,"delivery and automatic regrowth "+str(entry[0]))
  work.grid.remove_building(crop.grid_position)
  crop.queue_free()
  await process_frame
 var trough := add("trough",Vector2i(16,16))
 check(trough is StorageBuilding and trough.building_data.storage_slots==5,"trough adds five feed slots")
 check(work.nearest_storage(work.world(Vector2i(16,17)),"dairy","milk")!=trough,"milk cannot route to trough")
 var universal_capacity: int=inventory.storage_capacity("dairy")-5
 inventory.resources={"milk":universal_capacity}
 check(not inventory.can_store({"milk":1}),"feed-only slots cannot hold milk")
 check(inventory.can_store({"animal_feed":5}),"trough accepts five feed when ordinary goods storage full")
 work.grid.remove_building(trough.grid_position)
 trough.queue_free()
 await process_frame
 var bee_house := add("beekeeper_house",Vector2i(15,13))
 var hive := add("beehive",Vector2i(17,17)) as ProductionBuilding
 var clover := add("clover_field",Vector2i(16,16)) as Crop
 clover.growth_progress=1
 clover.is_finished=true
 hive.ensure_runner()
 check(hive.supply_runner.source_for("nectar")==clover,"bee finds mature clover directly")
 check(inventory.get_resource_amount("nectar")==0,"no nectar stored in Silo")
 hive.supplies={"ceramic_bowl":1,"lumber":1}
 inventory.resources={}
 hive.start_recipe("honey")
 for harvest in range(3):
  clover.growth_progress=1
  clover.is_finished=true
  for tick in range(3000):
   hive._process(0.1)
   if int(hive.supplies.get("nectar",0))>=harvest+1 or not hive.batch.is_empty(): break
 check(not hive.batch.is_empty(),"three direct nectar collections start honey")
 hive._process(2160)
 for tick in range(3000):
  hive._process(0.1)
  if inventory.get_resource_amount("honey")==1: break
 check(inventory.get_resource_amount("honey")==1,"honey delivered to existing goods storage")
 hive.set_enabled(false)
 for recipe_id in ["honeycomb","wax"]:
  hive.supplies={"ceramic_bowl":1,"lumber":1}
  hive.batch.clear()
  hive.collecting_recipe.clear()
  hive.supply_runner.cargo.clear()
  hive.supply_runner.state="RESTING"
  hive.supply_runner.output_delivery=false
  hive.start_recipe(recipe_id)
  for harvest in range(3):
   clover.growth_progress=1
   clover.is_finished=true
   for tick in range(3000):
    hive._process(0.1)
    if int(hive.supplies.get("nectar",0))>=harvest+1 or not hive.batch.is_empty(): break
  check(not hive.batch.is_empty(),"direct clover collections start "+recipe_id)
  hive._process(4320 if recipe_id=="honeycomb" else 2160)
  for tick in range(3000):
   hive._process(0.1)
   if inventory.get_resource_amount(recipe_id)==1: break
  check(inventory.get_resource_amount(recipe_id)==1,"one hive output delivered "+recipe_id)
  hive.set_enabled(false)
 hive.supplies={"nectar":2}
 hive.cancel_batch()
 check(inventory.get_resource_amount("nectar")==0,"cancelling never refunds nectar into Silo")
 work.grid.remove_building(bee_house.grid_position)
 bee_house.queue_free()
 check(hive.context().contains("beekeeper"),"hive requires the beekeeper service")
 bee_house=add("beekeeper_house",Vector2i(15,13))
 for type: String in ["farm_tractor","logger_house","atv"]:
  var home := add(type,Vector2i(23,20)) as FarmerHome
  home._process(0)
  home.worker.set_process(false)
  check(home.worker.move_speed>=4.5 and home.building_data.worker_action_multiplier<1,"faster existing worker "+type)
  if type!="logger_house": check(not home.worker.avatar.visible,"vehicle replaces walking avatar "+type)
  work.grid.remove_building(home.grid_position)
  home.queue_free()
  await process_frame
 var atv_home := add("atv",Vector2i(26,17)) as FarmerHome
 atv_home._process(0)
 atv_home.worker.set_process(false)
 # Independently check every new recipe through existing supply runners.
 for entry: Array in manifest.buildings:
  if (entry[5] as Array).is_empty() or entry[0]=="beehive": continue
  var factory := add(entry[0],Vector2i(23,20)) as ProductionBuilding
  factory.ensure_runner()
  for recipe: RecipeData in factory.building_data.recipes:
   inventory.resources=recipe.inputs.duplicate(true)
   inventory.resources.erase("well_water")
   factory.supplies.clear()
   factory.batch.clear()
   factory.pending_outputs.clear()
   factory.collecting_recipe.clear()
   factory.supply_runner.cargo.clear()
   factory.supply_runner.state="RESTING"
   factory.supply_runner.output_delivery=false
   factory.start_recipe(recipe.recipe_id)
   for tick in range(7000):
    factory._process(0.1)
    if not factory.batch.is_empty(): break
   check(not factory.batch.is_empty(),"worker collection starts "+recipe.recipe_id)
   factory._process(recipe.duration)
   if not factory.building_data.harvest_worker_role.is_empty():
    var rancher: Node3D = atv_home.worker if recipe.recipe_id=="turkey_meat" else worker("dairy")
    assign(rancher,factory)
    until_cargo(rancher)
    check(rancher.cargo==recipe.outputs,"ATV or dairy keeper physically collects "+recipe.recipe_id)
    until_home(rancher)
   for tick in range(4000):
    factory._process(0.1)
    if inventory.get_resource_amount(recipe.outputs.keys()[0])>=1: break
   check(inventory.get_resource_amount(recipe.outputs.keys()[0])==1,"one completed output "+recipe.recipe_id)
   factory.set_enabled(false)
  work.grid.remove_building(factory.grid_position)
  factory.queue_free()
  await process_frame
 var pump := add("wind_pump",Vector2i(23,20)) as ProductionBuilding
 inventory.resources={}
 pump.start_recipe("irrigation_water")
 pump._process(0.1)
 var blocker := add("large_building",Vector2i(24,20))
 check(pump.environment_efficiency<1,"wind blocking slows the water pump")
 pump._process(540)
 check(pump.pending_outputs.is_empty() and not pump.batch.is_empty(),"blocked pump cannot finish at optimal duration")
 work.grid.remove_building(blocker.grid_position)
 blocker.queue_free()
 check(is_equal_approx(pump.environment_efficiency,1),"removing wind blocker restores efficiency")
 pump._process(540)
 for tick in range(4000):
  pump._process(0.1)
  if inventory.get_resource_amount("irrigation_water")==1: break
 check(inventory.get_resource_amount("irrigation_water")==1,"pump makes one irrigation bucket")
 work.grid.remove_building(pump.grid_position)
 pump.queue_free()
 await process_frame
 for i in range(3):
  var home := add(["farm_tractor","logger_house","atv"][i],Vector2i(23+i*3,23)) as FarmerHome
  home._process(0)
  home.worker.set_process(false)
 check(save.save_game(),"expanded village saves")
 await reload()
 check(by_type("beehive")!=null and by_type("clover_field")!=null,"expansion survives reload")
 for id: String in ["farm_tractor","logger_house","atv"]:
  check((by_type(id) as FarmerHome).worker.move_speed>=4.5,"worker upgrade survives reload "+id)
 main.queue_free()
 await process_frame
 print("VILLAGE EXPANSION RESULT: ",failures," failures")
 quit(1 if failures else 0)
