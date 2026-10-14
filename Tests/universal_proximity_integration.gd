extends "res://Tests/delivery_integration.gd"
func freeze() -> void:
 super.freeze()
 work.storage_deliveries=true
func run() -> void:
 fixture_production=false
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://universal-proximity-test.json"
 root.add_child(main)
 await process_frame
 save=main.get_node("SaveManager")
 work=main.get_node("FarmWork")
 placement=main.get_node("BuildingPlacement")
 inventory=main.get_node("Inventory")
 ui=main.get_node("UI")
 freeze()
 for building: Building in all_buildings():
  if building.get_building_type() not in ["farmer_home","large_building","woodshed","mud-road"]:
   work.grid.remove_building(building.grid_position)
   building.queue_free()
 await process_frame
 var system: ProximitySystem = placement.crop_influence.proximity
 add("woodshed",Vector2i(15,13))
 var farms: Array[Crop] = []
 var definitions := [["tree_farm","wood",20.0,500],["oak_tree_farm","oak_wood",60.0,1000],["red_oak_tree_farm","red_oak_wood",90.0,1000]]
 var farmer := worker("farmer")
 inventory.resources={}
 for i in range(3):
  var crop := add(definitions[i][0],Vector2i(12+i*4,20)) as Crop
  farms.append(crop)
  check(is_equal_approx(crop.stage_1.global_position.y,work.height()),"tree farm soil origin sits on ground")
  check(crop.crop_data.growth_time==definitions[i][2] and crop.crop_data.build_cost==definitions[i][3],"exact farm price and base timer "+str(definitions[i][0]))
  check(is_equal_approx(crop.growth_speed,1.0),"neutral requirements preserve optimal timer")
  crop._process(definitions[i][2]-0.01)
  check(not crop.is_finished,"no early farm harvest")
  crop._process(0.02)
  assign(farmer,crop)
  until_cargo(farmer)
  check(int(farmer.cargo.get(definitions[i][1],0))==1,"existing farmer harvests one correct timber item")
  until_home(farmer)
  check(inventory.get_resource_amount(definitions[i][1])==1 and not crop.is_finished,"timber delivered and farm regrows")
 var target := farms[0]
 var pond := add("pond",Vector2i(13,20))
 check(system.sample(target.grid_position,target).water==2,"adjacent pond provides two passive units")
 check(target.growth_speed==1.0,"passive water is not an automatic speed boost")
 check(system.sample(Vector2i(12,21)).water==1,"second Manhattan ring provides one water")
 check(system.sample(Vector2i(11,21)).water==0,"third ring has no water")
 var second := add("pond",Vector2i(14,20))
 check(system.sample(target.grid_position,target).water==3,"two sources combine once each")
 work.grid.remove_building(pond.grid_position)
 pond.queue_free()
 check(system.sample(target.grid_position,target).water==1,"removing pond updates water immediately")
 work.grid.remove_building(second.grid_position)
 second.queue_free()
 var wide_data: BuildingData=save.get_building_data("pond").duplicate()
 wide_data.footprint=Vector2i(2,2)
 var wide: Building = save.create_building(wide_data,Vector2i(13,20),{})
 wide.set_process(false)
 check(system.sample(target.grid_position,target).water==2,"wide emitter counted once rather than per footprint cell")
 work.grid.remove_building(wide.grid_position)
 wide.queue_free()
 var short := add("mud-road",Vector2i(12,19))
 short.building_data=short.building_data.duplicate()
 short.building_data.height_class="low"
 short.building_data.shade_strength=0.2
 placement.update_all_crop_speeds()
 var tall := add("mud-road",Vector2i(13,20))
 tall.building_data=tall.building_data.duplicate()
 tall.building_data.height_class="tall"
 tall.building_data.shade_strength=0.6
 placement.update_all_crop_speeds()
 check(is_equal_approx(system.sample(target.grid_position,target).shade,0.6),"overlapping shade uses strongest source once")
 check(float(system.sample(Vector2i(14,20)).shade)>0 and float(system.sample(Vector2i(15,20)).shade)<0.6,"tall shade decreases through farther rings")
 target.building_data=target.building_data.duplicate()
 target.building_data.environment_profile=target.building_data.environment_profile.duplicate()
 placement.update_all_crop_speeds()
 target.building_data.environment_profile.shade_sensitivity=1.0
 check(is_equal_approx(target.growth_speed,0.4),"configurable tree shade sensitivity updates automatically")
 target.building_data.environment_profile.required_water=2
 target.building_data.environment_profile.shortage_behavior="pause"
 check(target.environment_paused,"missing required water can pause without inventing speed bonuses")
 pond=add("pond",Vector2i(12,21))
 check(not target.environment_paused and target.environment_state.remaining_water==0,"passive units satisfy configured water requirement")
 var emissions := ProximityProfile.new()
 emissions.effect_rings={"pollution":[0.2]}
 tall.building_data.proximity_profile=emissions
 target.building_data.environment_profile.wind_sensitivity=0.2
 target.building_data.environment_profile.pollution_sensitivity=1.0
 check(is_equal_approx(target.growth_speed,0.288),"water shade wind and pollution combine without duplicate penalties")
 work.grid.remove_building(tall.grid_position)
 tall.queue_free()
 check(target.growth_speed>0.288,"demolition immediately removes penalties")
 var oak_source := add("mud-road",Vector2i(17,20))
 oak_source.building_data=oak_source.building_data.duplicate()
 oak_source.building_data.height_class="tall"
 oak_source.building_data.shade_strength=0.6
 farms[1].building_data=farms[1].building_data.duplicate()
 farms[1].building_data.environment_profile=farms[1].building_data.environment_profile.duplicate()
 placement.update_all_crop_speeds()
 farms[1].building_data.environment_profile.shade_sensitivity=0.5
 check(is_equal_approx(farms[1].growth_speed,0.7),"Oak has independently configurable shade sensitivity")
 check(is_equal_approx(farms[2].growth_speed,1.0) and farms[2].crop_data.growth_time==90,"Red Oak keeps ninety-second optimal timer")
 var plain := add("crop",Vector2i(29,29)) as Crop
 check(is_equal_approx(plain.growth_speed,1.0),"existing crop without sources retains original base rate")
 var unsafe := EnvironmentProfile.new()
 unsafe.minimum_efficiency=0
 unsafe.maximum_efficiency=0
 var test_data := CropData.new()
 test_data.environment_profile=unsafe
 var safe: Dictionary = system.evaluate(Vector2i(31,31),test_data,0)
 check(is_finite(safe.final_time) and safe.final_time>0 and safe.efficiency>0,"zero limits and base cannot divide by zero or create negative timers")
 for x in range(2,31,2):
  for y in range(2,18,2):
   if work.grid.can_place_footprint(Vector2i(x,y),Vector2i.ONE): add("tree_farm",Vector2i(x,y))
 system.evaluations=0
 pond.building_data.proximity_profile=pond.building_data.proximity_profile.duplicate()
 pond.building_data.proximity_profile.effect_rings={"water":[2.0,1.0]}
 check(system.evaluations<all_buildings().size(),"local property change avoids recalculating distant farms")
 farms[2].growth_progress=0.4
 check(save.save_game(),"farms and growth state save")
 await reload()
 var restored := by_type("red_oak_tree_farm") as Crop
 check(is_equal_approx(restored.growth_progress,0.4) and restored.crop_data.growth_time==90 and is_equal_approx(restored.growth_speed,1.0),"base time and progress survive load with proximity recomputed")
 check(placement.catalog.validate().is_empty(),"expanded catalog is valid")
 main.queue_free()
 await process_frame
 print("UNIVERSAL PROXIMITY RESULT: ",failures," failures")
 quit(1 if failures else 0)
