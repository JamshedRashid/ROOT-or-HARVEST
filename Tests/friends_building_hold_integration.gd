extends "res://Tests/friends_save_continue_integration.gd"
const Relocate = preload("res://Scripts/Multiplayer/valley_relocation.gd")

func run() -> void:
	root.size = Vector2i(1280,800)
	test_port = 24906
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var save: Node = world.get_node("SaveManager")
	var grid: GridManager = world.get_node("GridManager")
	world.get_node("SoloServices").set_process(false)
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var wallet := ValleyPersonalRules.account(world,str(person.identity))
	wallet.role = "dairy"
	wallet.money = 50000
	var source := Vector2i(22,22)
	var destination := Vector2i(24,22)
	var item: Building = save.create_building(save.get_building_data("goat_shed"),source,{"legacy_road_exempt":true})
	item.set_process(false)
	item.feed_stock = 1
	item.milk_progress = 7.0
	item.feed_reserved = true
	item.livestock_suppliers = {"feed:20,20":true}
	save.create_building(save.get_building_data("mud-road"),Vector2i(24,23),{})
	var standing: Vector3 = world.get_node("FarmWork").world(Vector2i(23,24))
	person.position = [standing.x,standing.z]
	save.room_metadata["owners"] = {"22,22":str(person.identity)}
	ui.local_server.publish_world(code)
	await create_timer(0.2).timeout
	ui.set_process(false)
	ui.set_physics_process(false)
	var actions: Node = ui.building_actions
	actions.set_process(false)
	ui.game_interface.close_menu()
	check(ui.game_interface.quick.get_child_count() == 6,"Top bar has six buttons without Trade Depot, Missions, Rotate or Remove")
	check(not ui.rotation_ui.button.visible and not ui.game_interface.removal.button.visible,"Rotate and Remove toolbar buttons are hidden")
	for button: Button in ui.game_interface.quick.get_children(): check(button.custom_minimum_size.y >= 48,"Remaining toolbar buttons have larger touch targets")
	var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
	var replica: Building = ui.world.get_node("GridManager").get_building(source)
	var target: Vector3 = replica.global_position+Vector3.UP
	camera.global_position = target+Vector3(6,10,12)
	camera.look_at(target)
	var pointer := camera.unproject_position(target)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pointer
	check(actions.handle(press),"Mouse press on a building begins a hold without activating it")
	actions.call("_process",1.99)
	check(not actions.panel.visible,"Menu stays closed before two seconds")
	actions.call("_process",0.02)
	check(actions.panel.visible and ui.game_interface.menu == "Building actions","Two-second mouse hold opens the three-action menu")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = pointer
	actions.call("_input",release)
	check(actions.panel.visible,"Releasing the completed hold keeps the action menu open")
	if "--capture" in OS.get_cmdline_user_args():
		actions.call("_process",0.0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://Docs/building-hold-menu.png")
	actions.close()
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = pointer
	ui.touch_controls.enabled = true
	ui.game_interface.close_menu()
	ui.game_interface.sync()
	ui.touch_controls.call("_process",0.0)
	ui.touch_controls.reset()
	ui.touch_controls.call("_input",touch)
	check(actions.holding and actions.touch_id == 0 and ui.touch_controls.look_finger == -1,"Mobile touch routing starts the hold instead of stealing it for camera movement")
	actions.call("_process",2.01)
	check(actions.panel.visible,"Touch hold opens Rotate / Remove / Move")
	actions.call("_input",touch)
	check(actions.handle(press) and not actions.cancelled,"Emulated mouse press cannot cancel or duplicate the touch hold")
	touch.pressed = false
	actions.call("_input",touch)
	actions.close()
	ui.touch_controls.enabled = false
	await create_timer(0.51).timeout
	press.position = pointer
	check(actions.handle(press),"A new hold can start after closing the menu")
	var drag := InputEventMouseMotion.new()
	drag.position = pointer+Vector2(50,0)
	actions.call("_input",drag)
	actions.call("_process",2.1)
	check(not actions.panel.visible,"Dragging cancels the hold instead of opening the menu")
	actions.call("_input",release)
	# Use the actual contextual Move action and host RPC, retaining production state.
	actions.selected_cell = source
	actions.selected_token = str(actions.client.rotation_ui.record(source).removal_token)
	for turn in range(4):
		actions.rotate_selected()
		await create_timer(0.1).timeout
		check(item.orientation == (turn+1)%4,"Context Rotate uses the host's validated quarter turn "+str(turn+1))
	actions.remove_selected()
	check(ui.game_interface.menu.begins_with("Remove ") and grid.get_building(source) == item,"Context Remove opens confirmation before changing the building")
	ui.game_interface.close_menu()
	actions.move_selected()
	check(actions.is_moving() and ui.world.get_node("BuildingPlacement").placement_mode_active,"Move starts a placement preview without changing the original building")
	ui.cancel_carry()
	check(not actions.is_moving() and grid.get_building(source) == item,"Cancel leaves the original building and wallet untouched")
	actions.move_selected()
	ui.game_interface.open_menu("Store")
	check(not actions.is_moving() and not ui.world.get_node("BuildingPlacement").placement_mode_active,"Opening Store cancels moving so a purchase cannot relocate the wrong building")
	ui.game_interface.close_menu()
	var before: int = wallet.money
	var fee: int = world.get_node("BuildingPlacement").transform_actions.fee(item)
	var token := str(item.get_instance_id())
	var request := int(person.last_request)+100
	host.move_building.rpc_id(1,source,destination,0,token,request,str(person.nonce))
	host.move_building.rpc_id(1,source,destination,0,token,request,str(person.nonce))
	await create_timer(0.2).timeout
	item = grid.get_building(destination)
	check(item != null and grid.get_building(source) == null,"Host moves the same building once without creating a duplicate")
	check(int(wallet.money) == before-fee,"Move charges the existing relocation fee to the personal wallet exactly once")
	check(item.feed_stock == 1 and item.livestock_suppliers.has("feed:20,20") and is_equal_approx(item.milk_progress,7.0) and item.feed_reserved,"Move preserves animal progress, reserved inputs and per-cycle supplier grants")
	check(save.room_metadata.owners.has("24,22") and not save.room_metadata.owners.has("22,22"),"Move preserves ownership at the new location")
	check(save.save_game() and save.load_game(),"Moved building and wallet persist through reopening the save")
	item = grid.get_building(destination)
	wallet = ValleyPersonalRules.account(world,str(person.identity))
	check(item != null and item.feed_stock == 1 and int(wallet.money) == before-fee,"Reload keeps moved production state and one fee")
	var result := Relocate.move(world,person,destination,Vector2i(0,0),item.orientation,str(item.get_instance_id()),room.players.values())
	check(result.contains("closer"),"Host rejects out-of-range destinations")
	result = Relocate.move(world,person,destination,Vector2i(24,23),item.orientation,str(item.get_instance_id()),room.players.values())
	check(result.contains("clear"),"Host rejects occupied destination without moving or charging")
	save.create_building(save.get_building_data("mud-road"),Vector2i(24,26),{})
	var saved_path: String = save.save_path
	save.save_path = "user://missing-hold-test-directory/blocked.json"
	var funds: int = wallet.money
	result = Relocate.move(world,person,destination,Vector2i(24,25),item.orientation,str(item.get_instance_id()),room.players.values())
	save.save_path = saved_path
	item = grid.get_building(destination)
	wallet = ValleyPersonalRules.account(world,str(person.identity))
	check(result.contains("restored") and item != null and grid.get_building(Vector2i(24,25)) == null,"Failed move save restores the original location")
	check(int(wallet.money) == funds and save.room_metadata.owners.has("24,22") and not save.room_metadata.owners.has("24,25"),"Failed move save restores personal funds and ownership")
	check(item.feed_stock == 1 and item.livestock_suppliers.has("feed:20,20"),"Failed move keeps animal resources and production state")
	var well: Building = save.create_building(save.get_building_data("drinking_well"),Vector2i(10,25),{})
	var sheep: Building = save.create_building(save.get_building_data("sheep_pen"),Vector2i(10,22),{"legacy_road_exempt":true})
	sheep.set_process(false)
	var animals = preload("res://Scripts/Multiplayer/valley_livestock.gd")
	animals.supply(sheep)
	var supplier_key: String = well.livestock_source_key
	check(sheep.drinking_water == 1,"Well supplies one water before moving")
	standing = world.get_node("FarmWork").world(Vector2i(11,26))
	person.position = [standing.x,standing.z]
	result = Relocate.move(world,person,Vector2i(10,25),Vector2i(11,25),0,str(well.get_instance_id()),room.players.values())
	animals.supply(sheep)
	check(result.begins_with("Building moved") and well.livestock_source_key == supplier_key and sheep.drinking_water == 1,"Moving the same supplier cannot grant a second unit during the current cycle")
	var new_well: Building = save.create_building(save.get_building_data("drinking_well"),Vector2i(10,25),{})
	animals.supply(sheep)
	check(new_well.livestock_source_key != supplier_key and sheep.drinking_water == 2,"A new supplier at the vacated location has its own identity and can contribute")
	# Reproduce the old-order rotation lock and use the real client preview to move far away.
	sheep.manual_orders = [{"identity":str(person.identity),"name":"Saved order","state":"waiting","supplies":{"animal_feed":1},"outputs":{},"recipe":{"id":"wool","inputs":{"animal_feed":8},"outputs":{"wool":1},"duration":2160.0}}]
	standing = world.get_node("FarmWork").world(Vector2i(11,23))
	person.position = [standing.x,standing.z]
	var rotation = preload("res://Scripts/Multiplayer/valley_rotation.gd")
	result = rotation.rotate(world,person,sheep.grid_position,sheep.orientation,str(sheep.get_instance_id()),room.players.values())
	check(result.begins_with("Building rotated") and sheep.manual_orders.size() == 1,"Legacy animal orders do not lock rotation or lose their supplies")
	check(sheep.orientation == 1,"Rotation does not reject a player already within the unchanged footprint")
	standing = world.get_node("FarmWork").world(Vector2i(11,24))
	person.position = [standing.x,standing.z]
	save.create_building(save.get_building_data("mud-road"),Vector2i(24,9),{})
	ui.local_server.publish_world(code)
	ui.local_server.publish_players(code)
	await create_timer(0.15).timeout
	ui.request_id = maxi(ui.request_id,int(person.last_request))
	actions.selected_cell = sheep.grid_position
	actions.selected_token = str(ui.rotation_ui.record(sheep.grid_position).removal_token)
	actions.move_selected()
	await create_timer(0.15).timeout
	check(actions.origin_ready,"Host approves pickup of a nearby animal farm with legacy orders")
	var far_destination := Vector2i(24,7)
	standing = world.get_node("FarmWork").world(Vector2i(23,9))
	person.position = [standing.x,standing.z]
	ui.local_server.publish_players(code)
	await create_timer(0.1).timeout
	target = ui.world.get_node("FarmWork").world(far_destination)
	camera.global_position = target+Vector3(0,15,8)
	camera.look_at(target)
	pointer = camera.unproject_position(target)
	ui.update_carry_preview(pointer)
	check(ui.world.get_node("BuildingPlacement").current_grid_position == far_destination,"Real move preview resolves the clicked destination")
	var restored_funds: int = wallet.money
	wallet.money = 0
	ui.confirm_carry()
	check(actions.is_moving(),"Move preview stays open while the request awaits the host")
	await create_timer(0.2).timeout
	check(actions.is_moving() and actions.pending_move_request == -1 and grid.get_building(Vector2i(10,22)) == sheep,"Rejected move keeps the preview and original farm available for retry")
	wallet.money = restored_funds
	ui.confirm_carry()
	await create_timer(0.2).timeout
	check(not actions.is_moving() and grid.get_building(far_destination) == sheep and grid.get_building(Vector2i(10,22)) == null,"Client preview confirmation places the farm after walking away from its pickup point")
	check(sheep.manual_orders.size() == 1 and int(sheep.manual_orders[0].supplies.animal_feed) == 1,"Moving preserves the old animal order and its already-paid input")
	root.size = Vector2i(360,720)
	await process_frame
	ui.game_interface.sync()
	await process_frame
	ui.game_interface.sync()
	var toolbar: Rect2 = ui.game_interface.quick.get_global_rect()
	check(toolbar.position.x >= 0 and toolbar.end.x <= 360,"Six larger toolbar buttons fit a 360-pixel phone viewport")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://Docs/building-toolbar-phone-preview.png")
	await stop(host)
	print("BUILDING HOLD RESULT: %s failures" % failures)
	quit(1 if failures else 0)
