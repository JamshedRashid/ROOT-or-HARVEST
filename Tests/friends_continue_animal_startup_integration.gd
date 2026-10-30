extends "res://Tests/friends_save_continue_integration.gd"
var missing_economy := 0

func observe_startup(node: Node) -> void:
	if not node is ProductionBuilding or node.get_parent() == null: return
	var world: Node = node.get_parent()
	var save: Node = world.get_node_or_null("SaveManager")
	if save != null and save.authoritative and save.room_id == code and not world.has_node("ValleyEconomy"): missing_economy += 1

func run() -> void:
	root.size = Vector2i(1280,800)
	test_port = 24911
	var host := launch(false,"Continue animal startup")
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var world: Node3D = ui.local_server.rooms[code].world
	var save: Node = world.get_node("SaveManager")
	var person: Dictionary = ui.local_server.rooms[code].players[host.multiplayer.get_unique_id()]
	var identity := str(person.identity)
	var wallet := ValleyPersonalRules.account(world,identity)
	wallet.inventory.wood = 10
	var farm: ProductionBuilding = save.create_building(save.get_building_data("sheep_pen"),Vector2i(25,20),{"legacy_road_exempt":true})
	farm.set_process(false)
	farm.manual_orders = [{"identity":identity,"state":"waiting","supplies":{"wood":2},"outputs":{}}]
	check(save.save_game(),"Saved village contains a legacy animal order before restarting")
	await stop(host)
	node_added.connect(observe_startup)
	for attempt in range(3):
		host = launch(true)
		await wait_join(host)
		check(host.local_room == code,"Continue Village succeeds on its first click, reopen "+str(attempt+1))
		if host.local_room.is_empty(): await stop(host); quit(1); return
		ui = host.get_node("ClientUI")
		world = ui.local_server.rooms[code].world
		save = world.get_node("SaveManager")
		await create_timer(0.15).timeout
		farm = world.get_node("GridManager").get_building(Vector2i(25,20))
		wallet = ValleyPersonalRules.account(world,identity)
		check(farm != null and farm.manual_orders.is_empty() and int(wallet.inventory.wood) == 12,"Startup migrates the saved order once without losing or duplicating ingredients")
		check(world.has_node("ValleyEconomy") and world.get_node("ValleyEconomy").is_node_ready(),"Economy is ready for resumed animal processing")
		await stop(host)
	check(missing_economy == 0,"Resumed animal buildings are attached only after the economy context exists")
	node_added.disconnect(observe_startup)
	print("CONTINUE ANIMAL STARTUP RESULT: %s failures" % failures)
	quit(1 if failures else 0)
