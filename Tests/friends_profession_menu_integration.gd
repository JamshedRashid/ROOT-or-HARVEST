extends "res://Tests/friends_save_continue_integration.gd"

func run() -> void:
	root.size = Vector2i(1280,800)
	test_port = 24918
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	host.select_profession.rpc_id(1,"builder")
	await create_timer(0.15).timeout
	var room: Dictionary = ui.local_server.rooms[code]
	var save: Node = room.world.get_node("SaveManager")
	var shop: ProductionBuilding = save.create_building(save.get_building_data("bakery"),Vector2i(25,20),{"legacy_road_exempt":true})
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var at: Vector3 = room.world.get_node("FarmWork").world(Vector2i(25,22))
	person.position = [at.x,at.z]
	ui.local_server.publish_world(code)
	ui.local_server.publish_players(code)
	await create_timer(0.2).timeout
	ui.selected_cell = shop.grid_position
	var request_before: int = ui.request_id
	for previous: String in ["", "Production", "Store", "Settings", "Backpack", "Production"]:
		if previous == "Production":
			ui.game_interface.open_production(shop.grid_position)
			check(ui.game_interface.menu == "Production" and ui.actions_body.get_child(-1).get_script() == load("res://Scripts/Multiplayer/Client/valley_production_view.gd"),"Bakery retains its dedicated production screen")
		elif not previous.is_empty(): ui.game_interface.open_menu(previous)
		ui.game_interface.open_menu("Profession")
		var buttons: Array[String] = []
		for child: Node in ui.actions_body.get_children():
			if child is Button: buttons.append(child.text)
		check(buttons == ["< Back to village","Farmer","Woodcutter","Builder","Dairy Farmer"],"Profession contains only navigation and four roles after " + previous)
		await process_frame
	check(ui.request_id == request_before,"Menu navigation submits no recipe requests")
	for child: Node in ui.actions_body.get_children():
		if child is Button and child.text == "Farmer": child.pressed.emit(); break
	await create_timer(0.15).timeout
	check(ui.game_interface.menu.is_empty() and ui.game_interface.own().get("role","") == "farmer","Profession selection still commits through the host and closes the menu")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history+suffix))
	print("PROFESSION MENU RESULT: %d failures" % failures)
	quit(1 if failures else 0)
