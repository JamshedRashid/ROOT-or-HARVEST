extends "res://Tests/delivery_integration.gd"

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-selection-cards-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	main.get_node("CameraPivot").fit_town()
	await process_frame
	var farmer := worker("farmer")
	farmer.global_position = work.world(Vector2i(16, 16))
	farmer.status.text = "Carrying wheat home"
	farmer.cargo = {"wheat": 2}
	var camera: Camera3D = placement.camera
	var pixel := camera.unproject_position(farmer.global_position + Vector3(0, 1.2, 0))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = pixel
	press.pressed = true
	placement._unhandled_input(press)
	press.pressed = false
	placement._unhandled_input(press)
	ui.inspector.refresh()
	check(placement.inspected_worker == farmer and ui.inspector.visible, "real worker click opens a selection card")
	check(ui.inspector.status.text == "Carrying wheat home" and ui.inspector.detail.text.contains("2 wheat") and not ui.inspector.sell_button.visible, "worker card shows current activity and goods without building sale controls")
	check(not farmer.status.visible and not farmer.home.home_label.visible, "worker and home text stay hidden above the map")
	var before: Vector2 = ui.inspector.position
	farmer.global_position += Vector3(12, 0, 0)
	ui.inspector.update_anchor()
	check(ui.inspector.position != before, "floating card follows a moving worker")
	var camera_position := camera.global_position
	var projected_before := camera.unproject_position(farmer.global_position + Vector3(0, 3.2, 0))
	before = ui.inspector.position
	camera.global_position += Vector3(8, 0, 0)
	ui.inspector.update_anchor()
	var projected_after := camera.unproject_position(farmer.global_position + Vector3(0, 3.2, 0))
	check((ui.inspector.position - before).distance_to(projected_after - projected_before) < 0.1, "camera panning moves the card exactly with its world target")
	camera.global_position += Vector3(1000, 0, 0)
	ui.inspector.update_anchor()
	check(not ui.inspector.visible and not ui.inspector.glass.visible, "offscreen targets hide both the card and glass instead of pinning them to the screen")
	camera.global_position = camera_position
	ui.inspector.refresh()
	check(ui.inspector.visible and ui.inspector.glass.visible, "returning to the selected target restores its card")
	placement.clear_selection()
	ui.inspector.refresh()
	check(not ui.inspector.visible and placement.inspected_worker == null, "deselection closes worker details")
	placement.inspected_building = by_type("farmer_home")
	placement.inspected_cell = placement.inspected_building.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	check(ui.inspector.visible and ui.selection_actions.bar.visible and ui.selection_actions.remove_button.visible and ui.inspector.status.visible, "selecting a building restores its actions and status")
	main.queue_free()
	await process_frame
	print("SELECTION CARDS RESULT: %s failures" % failures)
	quit(1 if failures else 0)
