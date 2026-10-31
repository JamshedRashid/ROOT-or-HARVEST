extends "res://Tests/friends_save_continue_integration.gd"

func run() -> void:
	root.size = Vector2i(1280,800)
	var worker := VoxelFarmer.new()
	worker.role = "woodcutter"
	root.add_child(worker)
	worker.pose("IDLE",0.1,0,{})
	check(worker.axe.visible and worker.axe.get_child_count() == 1 and worker.axe.has_node("KayKitWoodcutterAxe"),"Solo worker uses selected single-bladed axe instead of old box model")
	var grip := worker.axe.transform
	worker.pose("HARVESTING",0.1,0.15,{})
	var position := worker.axe.global_transform
	worker.pose("HARVESTING",0.1,0.45,{})
	check(worker.axe.transform == grip and worker.axe.global_transform != position,"Existing chopping pose moves axe while keeping its grip anchored")
	worker.pose("DELIVERING",0.1,0,{"wood":1})
	check(not worker.axe.visible and worker.logs.visible,"Carrying wood still hides the axe")
	worker.queue_free()
	await process_frame
	test_port = 24922
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	host.select_profession.rpc_id(1,"woodcutter")
	await create_timer(0.15).timeout
	host.equip_item.rpc_id(1,"tool:axe")
	await create_timer(0.15).timeout
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.game_interface.close_menu()
	ui.camera_mode = 1
	ui.controller.render(0.016)
	var own: VoxelFarmer = ui.actors[str(host.multiplayer.get_unique_id())]
	check(own.axe.has_node("KayKitWoodcutterAxe"),"Co-op avatar uses the same selected axe")
	check(ui.controller.held != null and ui.controller.held.has_node("KayKitWoodcutterAxe"),"First-person hand copy preserves the imported axe model")
	host.equip_offhand.rpc_id(1,true)
	await create_timer(0.1).timeout
	ui.controller.render(0.016)
	check(own.axe.get_parent() == own.left_elbow,"Existing left-hand equipment support still works")
	var remote := guest()
	await wait_join(remote)
	await create_timer(0.15).timeout
	var other: ValleyClientUI = remote.get_node("ClientUI")
	var seen: VoxelFarmer = other.actors[str(host.multiplayer.get_unique_id())]
	check(seen.axe.has_node("KayKitWoodcutterAxe"),"Other player sees the replacement axe through existing equipment sync")
	await stop_guest(remote)
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for history: String in [host_history,guest_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(history+suffix))
	print("KAYKIT AXE RESULT: %d failures" % failures)
	quit(1 if failures else 0)
