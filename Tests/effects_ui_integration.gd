extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-effects-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	check(BuildingEffects.shade_color(1.0) == BuildingEffects.GREEN and BuildingEffects.shade_color(0.75) == BuildingEffects.YELLOW and BuildingEffects.shade_color(0.5) == BuildingEffects.RED, "shade thresholds map to green, yellow and red")
	check(BuildingEffects.timer(107) == "1m 47s" and BuildingEffects.timer(0) == "0s", "countdown formats minutes and seconds")
	var crop := add("crop", Vector2i(15, 14)) as Crop
	crop.growth_progress = 0.5
	placement.inspected_building = crop
	placement.inspected_cell = crop.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	check(ui.inspector.timer_label.text == "30s" and ui.inspector.shade_bar.value == 0, "crop countdown and shade use live state")
	var shade_source := add("large_building", Vector2i(15, 13))
	placement.update_all_crop_speeds()
	ui.inspector.refresh()
	check(crop.growth_speed == 0.5 and ui.inspector.shade_bar.value == 50, "nearby building shades the existing crop")
	placement.pending_removals.append(shade_source)
	check(placement.confirm_removals(), "shade source is sold through confirmed removal")
	placement.inspected_building = crop
	placement.inspected_cell = crop.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	check(crop.growth_speed == 1.0 and crop.growth_progress == 0.5 and ui.inspector.shade_bar.value == 0 and ui.inspector.shade_value.text.contains("Clear sunlight") and ui.inspector.timer_label.text == "30s", "selling the last shade source restores sunlight and timer without resetting crop progress")
	var store := add("woodshed", Vector2i(16, 14)) as StorageBuilding
	inventory.add_resource("wood", 100)
	var alerts: StorageAlerts
	for child: Node in ui.get_children():
		if child is StorageAlerts: alerts = child
	alerts._process(0.4)
	check(alerts.markers.has(store) and alerts.markers[store].visible, "full connected storage shows an exclamation mark")
	var before: Vector3 = alerts.markers[store].position
	alerts._process(0.1)
	check(before != alerts.markers[store].position, "storage exclamation mark waves")
	inventory.remove_resource("wood", 100)
	alerts._process(0.4)
	check(not alerts.markers[store].visible, "full alert clears after space opens")
	check(BuildingEffects.labor(main, "woodcutter").begins_with("$0"), "solo worker wage reflects current economy")
	save.world_kind = "friends_valley"
	check(BuildingEffects.labor(main, "woodcutter").begins_with("$10") and BuildingEffects.labor(main, "trader").begins_with("$25"), "multiplayer worker and boatman display authoritative fees")
	ui.category = "Fields"
	ui.open_menu("shop")
	var card: PanelContainer = ui.card_panels["crop"]
	var info: Button = card.find_child("InformationButton", true, false)
	var information: Control = card.find_child("ContentInformation", true, false)
	check(info != null and information != null and not information.visible, "crop card includes an information button")
	info.pressed.emit()
	check(information.visible and information.get_child(0).text.contains("1m 00s") and information.get_child(0).text.contains("Wheat"), "information flip shows actual crop output and time")
	info.pressed.emit()
	check(not information.visible, "information button returns to the illustrated card")
	ui.overlay.hide()
	placement.select_building(placement.catalog.building_for("crop"))
	placement.current_grid_position = Vector2i(22, 18)
	placement.current_world_position = work.world(Vector2i(22, 18))
	placement.mouse_is_on_ground = true
	var proximity: CropPlacementEffects
	for child: Node in ui.root_control.get_children():
		if child is CropPlacementEffects: proximity = child
	proximity._process(0)
	check(proximity.visible and proximity.water.text.contains("Passive water") and proximity.time.text.contains("1m 00s"), "crop placement previews actual water and base growth time")
	add("large_building", Vector2i(23, 18))
	proximity._process(0)
	check(proximity.shade.text.contains("50%") and proximity.time.text.contains("2m 00s"), "moving near heavy shade doubles projected growth time")
	placement.stop_placement()
	proximity._process(0)
	check(not proximity.visible, "placement effects hide when placement ends")
	main.queue_free()
	await process_frame
	print("EFFECTS UI RESULT: %s failures" % failures)
	quit(1 if failures else 0)
