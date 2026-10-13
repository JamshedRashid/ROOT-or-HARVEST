extends "res://Tests/delivery_integration.gd"
func freeze() -> void:
 super.freeze()
 work.storage_deliveries = true
func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-specialty-plants-test.json"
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
 inventory.resources = {}
 var definitions := [["cocoa_tree", "cocoa", 2160.0], ["peppermint_field", "peppermint", 6480.0], ["coffee_plant", "coffee_beans", 12960.0]]
 var cells: Array[Vector2i] = [Vector2i(16, 20), Vector2i(18, 20), Vector2i(20, 20), Vector2i(22, 20)]
 var farmer := worker("farmer")
 for index in range(definitions.size()):
  var definition: Array = definitions[index]
  var type: String = definition[0]
  var item: String = definition[1]
  var seconds: float = definition[2]
  var crop := add(type, cells[index]) as Crop
  check(crop != null and crop.crop_data.growth_time == seconds and crop.crop_data.harvest_amount == 1, type + " has exact growth time and single harvest")
  check(inventory.storage_kind(item) == "crops" and placement.catalog.item_for(item).icon != null, item + " has Silo storage and icon")
  crop.growth_speed = 1.0
  crop._process(seconds - 0.1)
  check(not crop.is_finished, type + " waits for full base growth time")
  crop._process(0.11)
  check(crop.is_finished, type + " matures at requested base growth time")
  inventory.resources = {"wheat": inventory.storage_capacity("crops")}
  check(work.claim_specific(farmer, crop).is_empty() and crop.is_finished, type + " remains ripe when Silo is full")
  inventory.resources = {}
  assign(farmer, crop)
  until_cargo(farmer)
  check(int(farmer.cargo.get(item, 0)) == 1 and inventory.get_resource_amount(item) == 0, type + " harvested by existing farmer into one carried unit")
  for step in range(4000):
   tick(farmer, 1)
   if inventory.get_resource_amount(item) == 1: break
  check(inventory.get_resource_amount(item) == 1 and work.grid.world_to_grid(farmer.global_position) in work.access_cells(silo), item + " credited only at physical Silo delivery")
  until_home(farmer)
  check(not crop.is_finished and crop.growth_progress == 0.0, type + " renews after harvest")
  crop._process(seconds)
  check(crop.is_finished, type + " can grow a second harvest")
  assign(farmer, crop)
  until_cargo(farmer)
  until_home(farmer)
  check(inventory.get_resource_amount(item) == 2 and not crop.is_finished, type + " repeatedly produces exactly one per harvest")
  crop.growth_progress = 0.4
 for definition: Array in definitions:
  var scene := load("res://Scenes/Crops/"+str(definition[0])+"_stage_3.tscn") as PackedScene
  var first := scene.instantiate()
  var second := scene.instantiate()
  main.add_child(first)
  main.add_child(second)
  check(first.get_child_count()==1 and second.get_child_count()==1 and first.get_child(0).mesh==second.get_child(0).mesh,"copies share batched static mesh " + str(definition[0]))
  first.queue_free()
  second.queue_free()
 check(save.save_game(), "new plants and Silo goods save")
 await reload()
 for index in range(definitions.size()):
  var crop := work.grid.get_building(cells[index]) as Crop
  check(crop != null and is_equal_approx(crop.growth_progress, 0.4) and crop.crop_data.produced_item.item_id == definitions[index][1], "new plant identity and growth survive reload")
 check(placement.catalog.validate().is_empty(), "expanded catalog remains valid")
 main.queue_free()
 await process_frame
 print("SPECIALTY PLANTS RESULT: ", failures, " failures")
 quit(1 if failures else 0)
