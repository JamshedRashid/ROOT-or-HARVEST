extends "res://Tests/delivery_integration.gd"
func run() -> void:
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://active-removal-test.json"
 root.add_child(main)
 await process_frame
 save=main.get_node("SaveManager")
 placement=main.get_node("BuildingPlacement")
 work=main.get_node("FarmWork")
 inventory=main.get_node("Inventory")
 ui=main.get_node("UI")
 freeze()
 var farmer := worker("farmer")
 for kind in ["crop","tree_farm","oak_tree_farm","red_oak_tree_farm"]:
  var crop := add(kind,Vector2i(16,16)) as Crop
  crop.growth_progress=1
  crop.is_finished=true
  farmer.target=crop
  farmer.preferred_job=crop
  farmer.state="HARVESTING"
  farmer.action_remaining=0.01
  work.claims[crop.get_instance_id()]=farmer
  placement.current_grid_position=crop.grid_position
  placement.mouse_is_on_ground=true
  placement.remove_building()
  await process_frame
  farmer._process(0.1)
  check(not is_instance_valid(farmer.target),"deleted harvest target released "+kind)
  check(farmer.cargo.is_empty(),"no goods invented by cancelled harvest")
 var cutter := worker("woodcutter")
 for kind in ["mango_tree","rain_tree"]:
  for phase in ["WALKING","CHOPPING"]:
   var tree := add(kind,Vector2i(16,16))
   cutter.target=tree
   cutter.preferred_job=tree
   cutter.state=phase
   cutter.action_remaining=0.01
   work.claims[tree.get_instance_id()]=cutter
   placement.current_grid_position=tree.grid_position
   placement.remove_building()
   check(cutter.target==null and cutter.preferred_job==null,"woodcutter releases deleted natural tree immediately")
   await process_frame
   cutter._process(0.1)
 var dairy := worker("dairy")
 var cow := add("cow_shed",Vector2i(16,16))
 dairy.water_delivery.animal=cow
 dairy.water_delivery.phase="POURING"
 placement.current_grid_position=cow.grid_position
 placement.remove_building()
 await process_frame
 dairy.water_delivery.step(0.1)
 check(not dairy.water_delivery.active(),"water delivery stops safely when animal removed")
 var store := add("dairy_store",Vector2i(16,16))
 dairy.feed_delivery.source=store
 dairy.feed_delivery.phase="TO_FEED"
 dairy.feed_delivery.carried=0
 placement.current_grid_position=store.grid_position
 placement.remove_building()
 await process_frame
 dairy.feed_delivery.step(0.1)
 check(not dairy.feed_delivery.active(),"feed pickup stops safely when source removed")
 var factory := add("chocolate_shop",Vector2i(17,17)) as ProductionBuilding
 factory.supply_logistics=true
 factory.ensure_runner()
 var runner := factory.supply_runner
 store=add("dairy_store",Vector2i(16,16))
 runner.source=store
 runner.state="OUTPUT_CARRYING"
 runner.output_delivery=true
 runner.cargo={"chocolate_bar":1}
 placement.current_grid_position=store.grid_position
 placement.remove_building()
 await process_frame
 runner.tick(0.1)
 check(runner.cargo=={"chocolate_bar":1},"removed storage never loses carried finished goods")
 placement.current_grid_position=factory.grid_position
 placement.remove_building()
 await process_frame
 check(not is_instance_valid(runner),"demolished factory retires runner safely")
 # Direct deletion fallback, without the normal removal notification.
 var orphan := add("crop",Vector2i(16,16))
 work.grid.remove_building(orphan.grid_position)
 farmer.target=orphan
 farmer.preferred_job=orphan
 farmer.state="HARVESTING"
 orphan.queue_free()
 await process_frame
 farmer._process(0.1)
 check(farmer.target==null,"worker tolerates externally freed targets")
 var ranch := add("turkey_ranch",Vector2i(17,17)) as ProductionBuilding
 ranch.pending_outputs={"turkey_meat":1}
 var previous_meat: int=inventory.get_resource_amount("turkey_meat")
 dairy.target=ranch
 dairy.state="MILKING"
 dairy.action_remaining=0.01
 placement.current_grid_position=ranch.grid_position
 placement.remove_building()
 await process_frame
 dairy._process(0.1)
 check(dairy.target==null and dairy.cargo.is_empty(),"ranch pickup target is cleared before deletion")
 check(inventory.get_resource_amount("turkey_meat")==previous_meat+1,"demolished ranch refunds ready product exactly once")
 main.queue_free()
 await process_frame
 print("ACTIVE REMOVAL RESULT: ",failures," failures")
 quit(1 if failures else 0)
