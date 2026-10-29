extends SceneTree
var failures := 0
func check(value: bool, caption: String) -> void:
	print(("PASS: " if value else "FAIL: ") + caption)
	if not value: failures += 1
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24837
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.world != null and host.received_snapshots > 0: break
	check(ui.world != null, "Isolated test host joins")
	if ui.world == null: host.close(); ui.stop_local_test(); quit(1); return
	host.select_profession.rpc_id(1, "farmer")
	await create_timer(0.2).timeout
	var interface: Node = ui.game_interface
	for repeat in range(3):
		for name: String in ["Store", "Backpack", "Wallet", "Village bank", "Missions", "Profession", "Multiplayer lobby", "Settings"]:
			interface.open_menu(name)
			await process_frame
			check(not ui.hud_panel.visible and not ui.movement_row.visible, name + " hides legacy controls")
			interface.close_menu()
			ui.gameplay_settings.close()
			await process_frame
			check(not ui.actions_panel.visible and not interface.overlay.visible, name + " closes without leftover overlay")
	check(not ui.world.get_node("UI").visible, "Solo replica HUD stays hidden")
	check(interface.bar.get_child_count() == 9, "Nine hotbar slots")
	check(interface.quick.get_child_count() == 10 and interface.quick.get_children().count(interface.removal.button) == 1 and interface.quick.get_children().count(ui.rotation_ui.button) == 1, "Menu access buttons are not duplicated")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	print("MENUS RESULT: %s failures" % failures)
	quit(1 if failures else 0)
