extends "res://Tests/delivery_integration.gd"
func read_dialogue(guide: PanelContainer) -> void:
	for i in range(8):
		if guide.dialogue_page() >= guide.DIALOGUE.messages[mini(guide.guide_step(), 6)].size() - 1: return
		guide.begin()
	check(false, "conversation advances through its short messages")

func run() -> void:
	use_legacy_fixture = false
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-opening-guide-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	var guide: PanelContainer = ui.opening_guide
	guide.refresh()
	check(by_type("builder_yard") == null and by_type("woodcutter_home") == null, "new town contains no supplied builder or woodcutter hut")
	check(by_type("woodshed") != null and by_type("large_building") != null and by_type("farmer_home") != null, "starter farm and both stores remain")
	guide.update_hand()
	check(guide.button_hand.visible and guide.world_hand.visible, "pointing hands mark the next action and village target")
	guide.finish()
	check(int(save.opening_guide.step) == 0, "guide cannot be dismissed before its six steps finish")
	check(guide.visible and guide.action.text == "Continue", "guide begins with existing farmer rather than supplied worker huts")
	check(guide.portrait.texture != null and guide.heading.text == "Rahim · Village guide" and not guide.heading.text.contains("/"), "original character presents dialogue without a numbered checklist")
	var message_click := InputEventMouseButton.new()
	message_click.button_index = MOUSE_BUTTON_LEFT
	message_click.pressed = true
	guide.scroll.gui_input.emit(message_click)
	check(int(save.opening_guide.step) == 0 and guide.dialogue_page() == 1, "clicking the message advances dialogue without pretending the gameplay action is done")
	check(save.load_game(), "conversation page saves and reloads")
	freeze()
	guide.refresh()
	check(guide.dialogue_page() == 1 and guide.action.text == "Meet our farmer", "reload resumes the exact message and next action")
	guide.begin()
	check(int(save.opening_guide.step) == 1 and placement.inspected_building is FarmerHome, "show farmer selects the real home and advances the first step")
	placement.clear_selection()
	var home := by_type("farmer_home") as FarmerHome
	var crop := by_type("crop") as Crop
	crop._process(100.0)
	read_dialogue(guide)
	guide.begin()
	check(placement.inspected_building == crop, "wheat action selects the field and requests a farmer")
	for index in range(1600):
		home.worker._process(0.1)
		if home.worker.state == "DELIVERING" and not home.worker.cargo.is_empty(): break
	var original_path: String = save.save_path
	var before_wheat: int = inventory.get_resource_amount("wheat")
	save.save_path = "user://missing-opening-guide-folder/save.json"
	home.worker.deliver()
	check(not bool(save.opening_guide.get("wheat_delivered", false)) and inventory.get_resource_amount("wheat") == before_wheat and not home.worker.cargo.is_empty(), "failed delivery save rolls back goods and tutorial completion together")
	save.save_path = original_path
	for index in range(1600):
		home.worker._process(0.1)
		if bool(save.opening_guide.get("wheat_delivered", false)): break
	check(bool(save.opening_guide.get("wheat_delivered", false)) and inventory.get_resource_amount("wheat") > 0, "actual farmer home delivery completes harvest requirement")
	placement.clear_selection()
	guide.refresh()
	check(int(save.opening_guide.step) == 2, "harvest step advances only after delivery")
	read_dialogue(guide)
	guide.begin()
	check(int(save.opening_guide.step) == 3 and placement.inspected_building.get_building_type() == "large_building", "storage action opens crop store details before construction")
	placement.clear_selection()
	read_dialogue(guide)
	guide.begin()
	check(placement.selected_building_data.building_type == "builder_yard", "builder action selects the catalog building")
	placement.cancel_placement_session()
	placement.stop_placement()
	add("mud-road", Vector2i(13, 10))
	add("mud-road", Vector2i(13, 9))
	var hut := place("builder_yard", Vector2i(13, 7))
	ui.sync_placement()
	guide.refresh()
	guide.update_hand()
	check(guide.button_hand.visible and guide.button_hand.get_global_rect().intersects(ui.confirm_action.get_global_rect()), "placement hand points to Confirm without intercepting clicks")
	check(hut != null and placement.finish_placement() and hut.is_operational(), "first hut is confirmed by the player and opens immediately")
	guide.refresh()
	check(int(save.opening_guide.step) == 4, "confirmed builder advances instructions")
	check(save.load_game(), "guide progress reloads")
	freeze()
	guide.refresh()
	check(int(save.opening_guide.step) == 4 and guide.action.text == "Continue", "reload resumes at woodcutter step")
	read_dialogue(guide)
	guide.begin()
	add("mud-road", Vector2i(3, 13))
	var cutter := place("woodcutter_home", Vector2i(3, 12))
	check(cutter != null and placement.finish_placement() and not cutter.is_operational(), "woodcutter becomes a real construction job")
	guide.refresh()
	check(int(save.opening_guide.step) == 4, "unfinished hut does not complete instruction")
	complete_building_sites()
	guide.refresh()
	check(int(save.opening_guide.step) == 5, "finished construction advances to first sale")
	placement.clear_selection()
	read_dialogue(guide)
	guide.begin()
	check(ui.overlay.visible and ui.mode == "market", "sale action opens the existing market")
	ui.overlay.hide()
	var boat: TradeBoat = main.get_node("TradeBoat")
	check(boat.dispatch(load("res://Content/Items/wheat_item.tres"), 1), "real boat accepts first wheat sale")
	guide.refresh()
	check(int(save.opening_guide.step) == 5, "dispatch alone does not finish the sale step")
	for index in range(5):
		if boat.state == "IDLE": break
		boat._process(boat.duration() + 0.1)
	guide.refresh()
	check(int(save.opening_guide.step) == 6 and guide.visible, "completed sale presents free-play celebration")
	read_dialogue(guide)
	guide.begin()
	check(int(save.opening_guide.step) == 7 and not guide.visible, "free-play action dismisses the completed guide")
	check(save.load_game() and int(save.opening_guide.step) == 7, "finished guide remains dismissed after reload")
	# Only the completed celebration can dismiss; its save must still be atomic.
	save.opening_guide = {"version": 2, "step": 6, "dialogue_page": 1}
	var good_path: String = save.save_path
	save.save_path = "user://missing-opening-guide-folder/save.json"
	guide.finish()
	check(int(save.opening_guide.step) == 6, "failed completion save keeps the guide for retry")
	save.save_path = good_path
	guide.finish()
	check(int(save.opening_guide.step) == 7, "completed guide saves free-play state")
	var state: Dictionary = save.capture_state()
	state.erase("opening_guide")
	check(save.load_data(state), "existing save remains loadable")
	guide.refresh()
	check(not guide.visible and save.opening_guide.is_empty(), "old saves are not forced into the introduction")
	main.queue_free()
	await process_frame
	print("OPENING GUIDE RESULT: %s failures" % failures)
	quit(1 if failures else 0)
