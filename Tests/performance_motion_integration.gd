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
 boat._process(1)
 var boat_position: Vector3 = boat.vessel.position
 boat.elapsed = 0
 for step in range(10): boat._process(0.1)
 check(boat.vessel.position.distance_to(boat_position) < 0.08, "boat route remains independent of frame length")
 boat.state = "IDLE"
 var visual := Node3D.new()
 main.add_child(visual)
 var first := FarmVisuals.box(visual, Vector3.ZERO, Vector3.ONE, Color("738a51"))
 var second := FarmVisuals.box(visual, Vector3(2, 0, 0), Vector3.ONE, Color("738a51"))
 var different := FarmVisuals.box(visual, Vector3(4, 0, 0), Vector3.ONE, Color("b46f43"))
 first.position.y = 1
 check(first.mesh == second.mesh and first.position != second.position and different.mesh != first.mesh, "shared geometry keeps independent transforms and distinct colors")
 var catalog: GameCatalog = placement.catalog
 check(catalog.item_for("bamboo").storage_category == "crops", "indexed item lookup keeps Silo bamboo category")
 var extra := ItemData.new()
 extra.item_id = "performance_extension"
 catalog.produce.append(extra)
 check(catalog.item_for(extra.item_id) == extra, "indexed lookup discovers newly appended content")
 catalog.produce.pop_back()
 check(catalog.item_for(extra.item_id) == null, "indexed lookup removes deleted content")
 check(save.save_game(), "smoothed movement retains safe checkpoint saving")
 main.queue_free()
 await process_frame
 print("PERFORMANCE MOTION RESULT: ", failures, " failures")
 quit(1 if failures else 0)
