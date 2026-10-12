extends "res://Tests/boat_shop_integration.gd"

func select_for_removal(item: Building) -> void:
	placement.current_grid_position = item.grid_position
	placement.mouse_is_on_ground = true
	placement.handle_left_click()

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-removal-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	boat = main.get_node("TradeBoat")
	freeze()
	var pond := add("pond", Vector2i(15, 14))
	var crop := add("crop", Vector2i(16, 14))
	check(save.save_game(), "fixture saves before removal selection")
	var before_file := FileAccess.get_file_as_string(save.save_path)
	var before_money: int = inventory.money
	var before_goods: Dictionary = inventory.resources.duplicate(true)
	check(not ui.remove_button.visible, "main toolbar has no removal button")
	placement.inspected_building = pond
	placement.inspected_cell = pond.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	check(ui.selection_actions.bar.visible and ui.selection_actions.remove_button.tooltip_text.contains("$50"), "selected building exposes its selling refund")
	ui.selection_actions.remove_button.pressed.emit()
	check(placement.pending_removals.has(pond) and not pond.is_queued_for_deletion() and inventory.money == before_money, "contextual Sell stages confirmation without changing the building")
	ui.cancel_action.pressed.emit()
	check(not placement.removal_mode and is_instance_valid(pond), "contextual selling can be canceled")
	ui.toggle_removal()
	check(ui.placement_actions.visible and not ui.normal_actions.visible and ui.confirm_action.disabled and ui.cancel_action.visible and not ui.more_action.visible, "removal uses placement-style Confirm and Cancel buttons, initially disabled until selection")
	select_for_removal(pond)
	select_for_removal(crop)
	check(placement.pending_removals.size() == 2 and is_instance_valid(pond) and work.grid.get_building(pond.grid_position) == pond and not pond.is_queued_for_deletion(), "clicks select multiple buildings without deleting anything")
	check(inventory.money == before_money and inventory.resources == before_goods and FileAccess.get_file_as_string(save.save_path) == before_file, "selection changes neither goods, money nor saved village")
	check(not ui.confirm_action.disabled and placement.removal_markers.get_child_count() == 8, "selected buildings have orange footprint markers and enable confirmation")
	select_for_removal(crop)
	check(placement.pending_removals.size() == 1, "clicking a selected building again deselects it")
	ui.cancel_action.pressed.emit()
	check(not placement.removal_mode and placement.pending_removals.is_empty() and work.grid.get_building(pond.grid_position) == pond and inventory.money == before_money, "Cancel keeps every building and grants no refund")
	ui.toggle_removal()
	select_for_removal(pond)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	placement._unhandled_input(escape)
	check(not placement.removal_mode and not pond.is_queued_for_deletion(), "Escape cancels removal without mutation")
	ui.toggle_removal()
	select_for_removal(pond)
	select_for_removal(crop)
	var refund := int(pond.building_data.build_cost / 2) + int(crop.building_data.build_cost / 2)
	ui.confirm_action.pressed.emit()
	check(work.grid.get_building(Vector2i(15, 14)) == null and work.grid.get_building(Vector2i(16, 14)) == null and inventory.money == before_money + refund and not placement.removal_mode, "Confirm removes only selected buildings and pays their refund once")
	ui.confirm_action.pressed.emit()
	check(inventory.money == before_money + refund, "repeated Confirm cannot refund removed buildings again")
	await reload()
	check(work.grid.get_building(Vector2i(15, 14)) == null and work.grid.get_building(Vector2i(16, 14)) == null, "confirmed demolition survives reload")
	pond = add("pond", Vector2i(15, 14))
	ui.toggle_removal()
	select_for_removal(pond)
	var old_path: String = save.save_path
	var resources_before: Dictionary = inventory.resources.duplicate(true)
	var funds_before: int = inventory.money
	save.save_path = "user://missing-removal-test-directory/save.json"
	check(not placement.confirm_removals(), "failed save declines demolition")
	save.save_path = old_path
	check(work.grid.get_building(Vector2i(15, 14)) != null and inventory.money == funds_before and inventory.resources == resources_before, "failed save restores buildings, inventory and money")
	freeze()
	var home := by_type("farmer_home") as FarmerHome
	home.worker.state = "RESTING"
	home.worker.cargo.clear()
	ui.toggle_removal()
	select_for_removal(home)
	home.worker.cargo = {"wheat": 3}
	check(not placement.confirm_removals() and work.grid.get_building(home.grid_position) == home, "confirmation rechecks worker cargo rather than trusting selection time")
	ui.cancel_placement()
	home.worker.cargo.clear()
	ui.toggle_removal()
	select_for_removal(work.grid.get_building(Vector2i(6, 10)))
	check(placement.pending_removals.is_empty(), "a road supporting an unselected home cannot be selected for removal")
	ui.cancel_placement()
	print("REMOVAL RESULT: %s failures" % failures)
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
