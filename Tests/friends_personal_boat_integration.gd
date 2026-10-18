extends "res://Tests/friends_lobby_input_integration.gd"

func run() -> void:
	root.size=Vector2i(1280,900)
	var host: ValleyNetwork=load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI=host.get_node("ClientUI")
	ui.host_port=24850
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if host.received_snapshots > 0 and not host.local_room.is_empty(): break
	host.select_profession.rpc_id(1, "woodcutter")
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.session_active() and host.received_snapshots>0: break
	if not ui.session_active(): check(false,"Personal boat host starts"); quit(1); return
	var code:=host.local_room
	var room: Dictionary=ui.local_server.rooms[code]
	var save: Node=room.world.get_node("SaveManager")
	var boat: TradeBoat=room.world.get_node("TradeBoat")
	var identity: String=room.players[host.multiplayer.get_unique_id()].identity
	var person: Dictionary=room.players[host.multiplayer.get_unique_id()]
	host.select_profession.rpc_id(1,"woodcutter")
	await create_timer(0.15).timeout
	var wallet: Dictionary=ValleyPersonalRules.account(room.world,identity)
	wallet.inventory={"wood":12}
	var money_before: int=wallet.money
	var treasury_before: int=room.world.get_node("Inventory").money
	var price: int=room.world.get_node("BuildingPlacement").catalog.item_for("wood").sell_price
	ui.local_server.publish_world(code)
	await create_timer(0.15).timeout
	for attempt in range(150):
		await create_timer(0.02).timeout
		if int(ui.game_interface.own().get("inventory", {}).get("wood", 0))==12: break
	ui.game_interface.open_menu("Wallet")
	await process_frame
	var screen: TradeScreen=ui.game_interface.trade_view
	check(is_instance_valid(screen) and screen.get_script().resource_path=="res://Scripts/UI/trade_screen.gd","Friends Wallet reuses the actual Solo Trade Depot screen")
	screen.selected=room.world.get_node("BuildingPlacement").catalog.item_for("wood")
	screen.refresh()
	check(screen.amount==10 and screen.picture.texture==screen.selected.icon and not screen.sell.disabled,"Trade Depot shows personal stock, original item image and ten-unit shipment")
	if OS.get_cmdline_user_args().has("--capture-trade"):
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-trade-depot-test.png")
		print("TRADE CAPTURE ",ProjectSettings.globalize_path("user://friends-trade-depot-test.png"))
	await click(screen.sell)
	for attempt in range(100):
		await create_timer(0.02).timeout
		if boat.state=="LOADING": break
	check(boat.state=="LOADING" and boat.personal_owner==identity and wallet.inventory.wood==2,"Actual Sell click reserves goods and starts Boatman loading")
	check(wallet.money==money_before and room.world.get_node("Inventory").money==treasury_before,"Dispatch does not pay instantly or touch the shared bank")
	var shipped_request: int=ui.request_id
	host.personal_transaction.rpc_id(1,"sell","wood",10,shipped_request)
	ui.request_id+=1
	host.personal_transaction.rpc_id(1,"sell","wood",1,ui.request_id)
	await create_timer(0.15).timeout
	check(wallet.inventory.wood==2 and boat.quantity==10,"Replayed request and busy-boat sale cannot consume more goods")
	ui.game_interface.close_menu()
	await process_frame
	check(ui.game_interface.trade_view==null and ui.game_interface.menu.is_empty(),"Closing Trade Depot removes its panel and restores gameplay")
	boat._process(boat.duration()+0.01)
	ui.local_server.publish_world(code)
	await create_timer(0.15).timeout
	var replica: TradeBoat=ui.world.get_node("TradeBoat")
	var start: Vector3=replica.vessel.position
	await create_timer(0.25).timeout
	check(boat.state=="OUTBOUND" and replica.state=="OUTBOUND" and replica.vessel.position.distance_to(start)>0.1,"Authoritative boat departs and client animates between snapshots")
	check(save.save_game(),"Personal shipment and reduced stock save together mid-trip")
	var snapshot: Dictionary=save.capture_state()
	check(save.load_data(snapshot),"Mid-trip personal shipment reloads")
	wallet=ValleyPersonalRules.account(room.world,identity)
	check(boat.personal_owner==identity and wallet.inventory.wood==2 and wallet.money==money_before,"Reload keeps cargo ownership and does not pay early")
	boat._process(boat.duration()+0.01)
	var payment_path: String=save.save_path
	save.save_path="user://missing-personal-settlement-directory/save.json"
	boat._process(boat.duration()+0.01)
	save.save_path=payment_path
	wallet=ValleyPersonalRules.account(room.world,identity)
	check(boat.state=="SELLING" and wallet.money==money_before and boat.revenue==10*price,"Failed settlement save restores unpaid sale and owner balance for retry")
	boat._process(boat.duration()+0.01)
	check(boat.state=="RETURNING" and wallet.money==money_before+10*price and room.world.get_node("Inventory").money==treasury_before,"Market completion credits only the seller and boat returns")
	check(int(wallet.missions.get("sold:woodcutter",0))==10,"Saved sale mission advances at settlement only")
	snapshot=save.capture_state()
	check(save.load_data(snapshot),"Paid return phase reloads")
	wallet=ValleyPersonalRules.account(room.world,identity)
	boat._process(boat.duration()+0.01)
	check(boat.state=="IDLE" and boat.personal_owner.is_empty() and wallet.money==money_before+10*price,"Return and reload never pay a second time")
	var old_path: String=save.save_path
	save.save_path="user://missing-personal-boat-directory/save.json"
	var failure: String=ValleyPersonalRules.transact(room.world,person,"sell","wood",1)
	save.save_path=old_path
	wallet=ValleyPersonalRules.account(room.world,identity)
	check(failure.contains("restored") and boat.state=="IDLE" and wallet.inventory.wood==2,"Failed dispatch save restores both cargo and idle boat")
	var result: String=ValleyPersonalRules.transact(room.world,person,"sell","wood",1)
	check(result.contains("loading"),"Fresh shipment remains available after rollback")
	var offline_before: int=wallet.money
	host.close()
	await create_timer(0.1).timeout
	for phase in range(4): boat._process(boat.duration()+0.01)
	check(wallet.money==offline_before+price and boat.state=="IDLE","Disconnected seller receives exactly one payment in their saved account")
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	print("PERSONAL BOAT RESULT: %s failures" % failures)
	quit(1 if failures else 0)
