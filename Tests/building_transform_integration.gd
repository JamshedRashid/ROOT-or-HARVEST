extends "res://Tests/delivery_integration.gd"
func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-transform-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var pond := add("pond", Vector2i(16, 16))
 var actions: BuildingTransform = placement.transform_actions
 var money: int = inventory.money
 var fee: int = actions.fee(pond)
 check(actions.begin(pond), "relocation opens destination selection")
 placement.current_grid_position = Vector2i(22, 16)
 actions.stage()
 check(actions.staged and pond.grid_position == Vector2i(16, 16) and inventory.money == money, "staging preserves original position and money")
 placement.cancel_placement_session()
 check(pond.grid_position == Vector2i(16, 16) and inventory.money == money and actions.relocating == null, "cancel keeps original building and coins")
 check(actions.begin(pond), "relocation can restart")
 placement.current_grid_position = Vector2i(22, 16)
 actions.stage()
 check(actions.confirm(), "valid destination confirms")
 check(pond.grid_position == Vector2i(22, 16) and work.grid.get_building(Vector2i(16, 16)) == null and inventory.money == money - fee, "confirm updates occupancy and charges exactly once")
 check(actions.rotate(pond) and pond.orientation == 1, "rotation updates orientation")
 await reload()
 pond = work.grid.get_building(Vector2i(22, 16))
 check(pond != null and pond.orientation == 1 and inventory.money == money - fee, "relocation and rotation survive reload")
 check(actions.begin(pond), "existing building can preview another move")
 placement.current_grid_position = Vector2i(6, 9)
 actions.stage()
 check(not actions.staged and pond.grid_position == Vector2i(22, 16), "occupied destination rejected")
 placement.cancel_placement_session()
 var path: String = save.save_path
 var saved_money: int = inventory.money
 check(actions.begin(pond), "relocation can test durable rollback")
 placement.current_grid_position = Vector2i(25, 17)
 actions.stage()
 save.save_path = "user://missing-transform-directory/farm.json"
 check(not actions.confirm(), "failed save rejects relocation")
 save.save_path = path
 pond = work.grid.get_building(Vector2i(22, 16))
 check(pond != null and work.grid.get_building(Vector2i(25, 17)) == null and inventory.money == saved_money, "failed save restores original occupancy and coins")
 main.queue_free()
 await process_frame
 print("BUILDING TRANSFORM RESULT: ", failures, " failures")
 quit(1 if failures else 0)
