extends "res://Tests/friends_lobby_input_integration.gd"

const Missions = preload("res://Scripts/Multiplayer/Client/valley_starter_missions.gd")
const Motion = preload("res://Scripts/Multiplayer/valley_motion.gd")

func run() -> void:
	root.size = Vector2i(1280, 1000)
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24844
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.world != null and host.received_snapshots > 0: break
	host.select_profession.rpc_id(1, "woodcutter")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if ui.session_active(): break

	check(ui.session_active(), "Stress host joins real isolated ENet session")
	if not ui.session_active(): host.close(); ui.stop_local_test(); quit(1); return
	var code := host.local_room
	var identity := host.identity_token.sha256_text()
	var room: Dictionary = ui.local_server.rooms[code]
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	var wallet: Dictionary = economy.data().accounts[identity]
	wallet.inventory = {"wood": 193, "wheat": 128, "animal_feed": 3, "well_water": 3}
	var save: Node = room.world.get_node("SaveManager")
	var save_file: String = save.save_path
	ui.local_server.publish_world(code)
	await create_timer(0.15).timeout
	var interface: Node = ui.game_interface
	var stock_before: Dictionary = wallet.inventory.duplicate(true)
	var bursts := 0
	for role: String in ["woodcutter", "farmer", "builder", "dairy"]:
		host.select_profession.rpc_id(1, role)
		await create_timer(0.12).timeout
		for mode in range(3):
			ui.camera_mode = mode
			for frame in range(12):
				for burst in range(15): interface.select_slot((frame + burst) % 9); bursts += 1
				if frame % 4 == 0: host.equip_offhand.rpc_id(1, frame % 8 == 0)
				await create_timer(0.02).timeout
			check(interface.bar.get_child_count() == 9, role + " camera %s retains nine slots during rapid selection" % mode)
		for name: String in ["Store", "Backpack", "Wallet", "Village bank", "Missions", "Profession", "Settings", "Multiplayer lobby"]:
			interface.open_menu(name)
			await process_frame
			interface.close_menu()
			ui.gameplay_settings.close()
			await process_frame
			check(not ui.actions_panel.visible and not interface.overlay.visible, role + " closes " + name)
	check(wallet.inventory == stock_before, "2160 rapid selections/camera/role changes do not consume or duplicate resources")
	print("INPUT BURSTS: ", bursts)
	for index in range(50): interface.select_slot(index % 9)
	var requested_item: String = interface.bindings[49 % 9].get("id", "")
	await create_timer(0.2).timeout
	check(str(wallet.get("equipped", "")) == requested_item, "The last selection in a rapid input burst reaches the host")
	var slots: Array = interface.slots(interface.own())
	var total_wood := 0
	var wood_stacks := 0
	for entry: Dictionary in slots:
		if entry.get("id", "") == "wood":
			var amount := mini(64, 193 - int(entry.offset))
			check(amount > 0 and amount <= 64, "Wood stack stays within 1-64")
			total_wood += amount
			wood_stacks += 1
	check(total_wood == 193 and wood_stacks == 4, "193 wood becomes three full stacks and one partial stack")
	interface.open_menu("Backpack")
	await create_timer(0.15).timeout
	for index in range(36):
		var button: Control
		for value: Node in ui.actions_body.find_children("*", "Button", true, false):
			if value.get_script() != null and value.get_script().resource_path.ends_with("valley_inventory_slot.gd") and value.slot_index == index: button = value; break
		if is_instance_valid(button): await click(button)
		else: check(false, "Inventory button exists for slot %s" % index)
		await process_frame
	check(interface.menu == "Backpack" and interface.bar.get_child_count() == 9, "Actual mouse clicks on all 36 inventory slots keep the backpack stable")
	for index in range(20):
		interface.swap_slots(index % 9, 9 + index % 9)
		await process_frame
	await create_timer(0.2).timeout
	check(wallet.inventory == stock_before and interface.bar.get_child_count() == 9, "Repeated drag rearrangements preserve quantities and slot count")
	interface.close_menu()
	# Targeting and approach checks use a genuine existing tree and the real client replica.
	host.select_profession.rpc_id(1, "woodcutter")
	await create_timer(0.1).timeout
	var tree: WoodTree = save.create_building(save.get_building_data("rain_tree"), Vector2i(13, 20), {})
	tree.growth_progress = 1
	var near: Vector3 = room.world.get_node("FarmWork").world(Vector2i(13, 21))
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	person.position = [near.x, near.z]
	ui.local_server.publish_world(code)
	ui.local_server.publish_players(code)
	await create_timer(0.15).timeout
	var replica: Building = ui.world.get_node("GridManager").get_building(Vector2i(13, 20))
	var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
	ui.camera_mode = 1
	camera.global_position = near + Vector3.UP * 2.1
	camera.look_at(replica.global_position + Vector3.UP)
	ui.guidance.refresh_target()
	check(ui.guidance.target_cell == Vector2i(13, 20), "Crosshair ray selects the aimed-at tree")
	check(ui.guidance.describe(replica).action == "gather", "Ready nearby tree offers a harvest action")
	var wood_before: int = wallet.inventory.wood
	ui.guidance.activate()
	await create_timer(0.2).timeout
	check(wallet.inventory.wood > wood_before, "Targeted interaction actually collects wood")
	check(not bool(ui.guidance.describe(ui.world.get_node("GridManager").get_building(Vector2i(13, 20))).allowed), "Approaching a regrowing tree is safe and says not ready")
	# Approach every bootstrap object at close and far distances without holding object pointers.
	var inspected: Dictionary = {}
	for value: Variant in ui.world.get_node("GridManager").occupied_positions.values():
		if not is_instance_valid(value) or inspected.has(value.get_instance_id()): continue
		inspected[value.get_instance_id()] = true
		var description: Dictionary = ui.guidance.describe(value)
		check(description.has("text") and description.has("allowed"), "Approach prompt is safe for " + str(value.building_data.display_name))
	# The guide holds cells, never building pointers, through full world rebuilds.
	var snapshot: Dictionary = save.capture_state()
	for repeat in range(8):
		ui.world.get_node("SaveManager").load_data(snapshot)
		ui.guidance.refresh_target()
		await process_frame
	check(is_instance_valid(ui.guidance), "Target guide survives repeated replica object replacement")
	var far: Vector3 = room.world.get_node("FarmWork").world(Vector2i(1, 1))
	# Stop test-client movement packets while injecting a distant server position.
	var physics_enabled: bool = ui.is_physics_processing()
	ui.set_physics_process(false)
	await create_timer(0.05).timeout
	person.position = [far.x, far.z]
	ui.local_server.publish_players(code)
	for attempt in range(100):
		await create_timer(0.02).timeout
		var visible: Dictionary = host.latest.get("players", {}).get(str(host.multiplayer.get_unique_id()), {})
		var current: Array = visible.get("position", [])
		if current.size() == 2 and Vector2(float(current[0]), float(current[1])).distance_to(Vector2(far.x, far.z)) < 0.1: break
	replica = ui.world.get_node("GridManager").get_building(Vector2i(13, 20))
	check(str(ui.guidance.describe(replica).text).contains("closer"), "Distant object explains approach distance")
	ui.set_physics_process(physics_enabled)
	# All primary placement blockers are explicit and use the host's helper.
	var crop: BuildingData = save.get_building_data("crop")
	var position: Vector3 = room.world.get_node("FarmWork").world(Vector2i(14, 23))
	var test_person := {"position": [position.x, position.z]}
	var quote := {"role": "farmer", "money": 0, "inventory": {}}
	check(ValleyPersonalRules.placement_problem(room.world, test_person, crop, Vector2i(14, 22), quote).contains("wallet"), "Placement explains missing cash")
	quote.money = 70000
	check(ValleyPersonalRules.placement_problem(room.world, test_person, crop, Vector2i(14, 22), quote).contains("wood"), "Placement explains missing material")
	quote.inventory = {"wood": 100}
	check(ValleyPersonalRules.placement_problem(room.world, test_person, crop, Vector2i(2, 2), quote).contains("closer"), "Placement explains distance")
	var occupied := {"position": [position.x, position.z]}
	check(ValleyPersonalRules.placement_problem(room.world, test_person, crop, Vector2i(14, 23), quote, [occupied]).contains("villager"), "Placement explains another player in the footprint")
	var blocked_position: Vector3 = room.world.get_node("FarmWork").world(Vector2i(14, 16))
	test_person.position = [blocked_position.x, blocked_position.z]
	check(not ValleyPersonalRules.placement_problem(room.world, test_person, crop, Vector2i(14, 15), quote).is_empty(), "Placement explains occupied land")
	quote.inventory = {"wood": 100, "rope": 100}
	var home: BuildingData = save.get_building_data("farmer_home")
	test_person.position = [position.x, position.z]
	check(ValleyPersonalRules.placement_problem(room.world, test_person, home, Vector2i(14, 22), quote).contains("road"), "Placement explicitly explains a missing road")
	host.select_profession.rpc_id(1, "builder")
	await create_timer(0.1).timeout
	var mill: BuildingData = save.get_building_data("mill")
	for resource: String in mill.resource_costs: wallet.inventory[resource] = maxi(int(wallet.inventory.get(resource, 0)), int(mill.resource_costs[resource]))
	save.create_building(save.get_building_data("mud-road"), Vector2i(24, 23), {})
	var builder_near: Vector3 = room.world.get_node("FarmWork").world(Vector2i(25, 25))
	person.position = [builder_near.x, builder_near.z]
	ui.local_server.publish_world(code)
	ui.local_server.publish_players(code)
	await create_timer(0.15).timeout
	ui.world.get_node("BuildingPlacement").select_building(mill)
	ui.selected_cell = Vector2i(25, 23)
	var starter_yard: BuilderYard = ui.world.get_node("SoloServices").yard()
	check(starter_yard != null, "Starter village supplies a Builder Hut for construction")
	if starter_yard != null: starter_yard.placement_confirmed = false
	check(ui.guidance.placement_problem().contains("Builder Hut"), "Placement explicitly explains a missing Builder Hut")
	if starter_yard != null: starter_yard.placement_confirmed = true
	check(not ui.guidance.placement_problem().contains("Builder Hut"), "Available starter hut removes the construction bootstrap blocker")
	ui.cancel_carry()
	check(Missions.steps({"role": "farmer", "inventory": {}, "missions": {}}).size() == 4, "Farmer has a four-step practical starter guide")
	check(Missions.steps({"role": "woodcutter", "inventory": {}, "missions": {}}).size() == 4, "Woodcutter has a four-step starter guide")
	check(Missions.steps({"role": "builder", "inventory": {}, "missions": {}}).size() == 3, "Builder has a three-step starter guide")
	check(Missions.steps({"role": "dairy", "inventory": {}, "missions": {}}).size() == 3, "Dairy Farmer has a three-step starter guide")
	# Functional loop: collected wood -> crop placement -> harvest -> sale -> bank -> restart.
	host.select_profession.rpc_id(1, "farmer")
	await create_timer(0.1).timeout
	person.position = [position.x, position.z]
	ui.local_server.publish_players(code)
	ui.request_id += 1
	host.build.rpc_id(1, "crop", Vector2i(14, 22), ui.request_id)
	await create_timer(0.15).timeout
	var planted: Crop = room.world.get_node("GridManager").get_building(Vector2i(14, 22))
	check(is_instance_valid(planted), "Full loop places a crop using collected personal wood")
	if is_instance_valid(planted):
		planted.finish_growing()
		ui.request_id += 1
		host.request_gather.rpc_id(1, planted.grid_position, ui.request_id)
		await create_timer(0.12).timeout
	ui.request_id += 1
	host.personal_transaction.rpc_id(1, "sell", "wheat", 1, ui.request_id)
	await create_timer(0.12).timeout
	var sale_boat: TradeBoat = room.world.get_node("TradeBoat")
	for phase in range(3): sale_boat._process(sale_boat.duration() + 0.01)
	ui.request_id += 1
	host.personal_transaction.rpc_id(1, "deposit", "", 10, ui.request_id)
	await create_timer(0.12).timeout
	var all_done := true
	for objective: Dictionary in Missions.steps(wallet): all_done = all_done and bool(objective.complete)
	check(all_done and wallet.missions.get("sold:farmer", 0) > 0, "Farmer starter missions complete from actual placement, harvest and sale")
	check(int(wallet.missions.get("deposited", 0)) == 10, "Bank deposit mission records the saved transaction")
	check(save.save_game(), "Stressed village saves")
	var saved_money: int = wallet.money
	var saved_wood: int = wallet.inventory.wood
	host.close()
	ui.stop_local_test()
	# Stray events after disconnect must not send offline/self RPCs.
	for index in range(30):
		interface.select_slot(index % 9)
		ui.interact()
		var event := InputEventKey.new()
		event.keycode = KEY_G
		event.pressed = true
		ui.controller.handle(event)
	await process_frame
	check(not ui.session_active(), "Disconnected gameplay ignores stray clicks and approach actions")
	ui.room_code.text = code
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.session_active() and host.received_snapshots > 0: break
	var restored: Dictionary = ui.local_server.rooms[code].world.get_node("ValleyEconomy").data().accounts[identity]
	check(restored.money == saved_money and restored.inventory.wood == saved_wood, "Host restart restores stressed wallet and resources without another grant")
	check(restored.missions.get("sold:farmer", 0) > 0 and restored.missions.get("deposited", 0) == 10, "Starter mission counters survive a host restart")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	print("STABILITY STRESS RESULT: %s failures" % failures)
	quit(1 if failures else 0)
