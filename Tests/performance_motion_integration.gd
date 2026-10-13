extends "res://Tests/delivery_integration.gd"
func prepare_walk(farmer: Node3D) -> void:
 farmer.release_job()
 farmer.cargo.clear()
 farmer.state = "RETURNING"
 farmer.at_home = false
 farmer.scan_remaining = 999
 farmer.global_position = work.world(Vector2i(6, 10))
 farmer.path.assign([Vector2i(7, 10), Vector2i(8, 10), Vector2i(9, 10)])
func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-performance-motion-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var farmer := worker("farmer")
 prepare_walk(farmer)
 farmer._process(1.5)
 var slower_frame_position: Vector3 = farmer.global_position
 check(is_equal_approx(slower_frame_position.distance_to(work.world(Vector2i(6, 10))), farmer.move_speed * 1.5), "farmer spends movement time across a waypoint without stopping for a frame")
 prepare_walk(farmer)
 for step in range(15): farmer._process(0.1)
 check(farmer.global_position.distance_to(slower_frame_position) < 0.001, "farmer travels same distance with short and long frames")
 check(work.walkable(work.grid.world_to_grid(farmer.global_position)), "smoothed walking stays on walkable tiles")
 var boat: TradeBoat = main.get_node("TradeBoat")
 boat.state = "OUTBOUND"
 boat.elapsed = 0
 boat.phase = 0
 boat.boatman.phase = 0
 boat._process(1)
 var boat_position: Vector3 = boat.vessel.position
 var pole_rotation := boat.pole.rotation.x
 boat.elapsed = 0
 boat.phase = 0
 boat.boatman.phase = 0
 for step in range(10): boat._process(0.1)
 check(boat.vessel.position.distance_to(boat_position) < 0.001, "boat route remains independent of frame length")
 check(is_equal_approx(boat.pole.rotation.x, pole_rotation), "boatman rowing animation stays smooth across different frame lengths")
 boat.state = "IDLE"
 var visual := Node3D.new()
 main.add_child(visual)
 var first := FarmVisuals.box(visual, Vector3.ZERO, Vector3.ONE, Color("738a51"))
 var second := FarmVisuals.box(visual, Vector3(2, 0, 0), Vector3.ONE, Color("738a51"))
 var different := FarmVisuals.box(visual, Vector3(4, 0, 0), Vector3.ONE, Color("b46f43"))
 first.position.y = 1
 check(first.mesh == second.mesh and first.position != second.position and different.mesh != first.mesh, "shared geometry keeps independent transforms and distinct colors")
 var cow := by_type("cow_shed") as MilkCow
 cow.feed_exempt = false
 cow.feed_reserved = false
 cow.feed_stock = 0
 cow.milk_ready = false
 cow.wait_remaining = 0
 cow.yard_target = Vector3(2.6, 0, 0)
 var before_animal: Vector3 = cow.cow_visual.position
 cow._process(0.5)
 check(cow.cow_visual.position.distance_to(before_animal) > 0.1 and cow.milk_progress == 0, "cow moves smoothly while waiting for feed without producing milk")
 var animal_position: Vector3 = cow.cow_visual.position
 cow.cow_visual.position = before_animal
 cow.wait_remaining = 0
 for step in range(5): cow._process(0.1)
 check(cow.cow_visual.position.distance_to(animal_position) < 0.001, "cow yard movement covers the same distance at different frame lengths")
 var goat := add("goat_shed", Vector2i(24, 23)) as MilkCow
 goat.feed_exempt = false
 goat.feed_reserved = false
 goat.feed_stock = 0
 goat.milk_ready = false
 goat.wait_remaining = 0
 goat.yard_target = Vector3(2.6, 0, 0)
 var before_goat: Vector3 = goat.cow_visual.position
 goat._process(0.5)
 check(goat.cow_visual.position.distance_to(before_goat) > 0.1 and goat.milk_progress == 0, "goat animation also continues independently of missing production inputs")
 var builder: Node3D = main.get_node("SoloServices")
 builder.global_position = work.world(Vector2i(6, 10))
 var builder_path: Array[Vector2i] = [Vector2i(7, 10), Vector2i(8, 10)]
 work.advance_path(builder, builder_path, 4, 1.25)
 check(is_equal_approx(builder.global_position.distance_to(work.world(Vector2i(6, 10))), 5.0), "builder shares smooth waypoint traversal")
 var carrier := Node3D.new()
 main.add_child(carrier)
 carrier.global_position = work.world(Vector2i(6, 10))
 var carry_path: Array[Vector2i] = [Vector2i(7, 10), Vector2i(8, 10)]
 work.advance_path(carrier, carry_path, 3.2, 1.5)
 check(is_equal_approx(carrier.global_position.distance_to(work.world(Vector2i(6, 10))), 4.8), "delivery actors use the same continuous path movement")
 var catalog: GameCatalog = placement.catalog
 check(catalog.item_for("bamboo").storage_category == "crops", "indexed item lookup keeps Silo bamboo category")
 var extra := ItemData.new()
 extra.item_id = "performance_extension"
 catalog.produce.append(extra)
 check(catalog.item_for(extra.item_id) == extra, "indexed lookup discovers newly appended content")
 catalog.produce.pop_back()
 check(catalog.item_for(extra.item_id) == null, "indexed lookup removes deleted content")
 var cutter := worker("woodcutter")
 cutter.release_job()
 inventory.resources = {"wood": 0}
 var first_job: Dictionary = work.claim_nearest(cutter)
 check(not first_job.is_empty(), "optimized scan finds reachable timber job")
 if not first_job.is_empty():
  var tree: Building = first_job.target
  var baseline: Array[Vector2i] = work.route(cutter.global_position, work.access_cells(tree))
  check(first_job.path == baseline, "shared search preserves ordinary BFS route and access tile")
  var barriers: Array[Building] = []
  for cell: Vector2i in work.access_cells(tree):
   if work.grid.can_place_footprint(cell, Vector2i.ONE): barriers.append(add("bamboo", cell))
  var blocked_job: Dictionary = work.claim_nearest(cutter)
  check(blocked_job.is_empty() or blocked_job.target != tree, "next scan detects newly blocked access rather than reusing stale paths")
  for barrier: Building in barriers:
   placement.remove_crop_reference(barrier)
   work.grid.remove_building(barrier.grid_position)
   barrier.queue_free()
  var reopened_job: Dictionary = work.claim_nearest(cutter)
  check(not reopened_job.is_empty() and reopened_job.target == tree, "removing blockers restores the nearest job on the next scan")
 work.release(cutter)
 check(save.save_game(), "smoothed movement retains safe checkpoint saving")
 main.queue_free()
 await process_frame
 print("PERFORMANCE MOTION RESULT: ", failures, " failures")
 quit(1 if failures else 0)
