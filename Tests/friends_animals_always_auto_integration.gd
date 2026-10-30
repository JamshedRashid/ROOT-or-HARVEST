extends "res://Tests/friends_save_continue_integration.gd"
const Animals = preload("res://Scripts/Multiplayer/valley_livestock.gd")

func run() -> void:
	root.size = Vector2i(1280,800)
	test_port = 24910
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var save: Node = world.get_node("SaveManager")
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var wallet := ValleyPersonalRules.account(world,str(person.identity))
	wallet.role = "dairy"
	wallet.equipped = "animal_feed"
	wallet.inventory = {"animal_feed":10,"well_water":10,"wood":5,"turkey_meat":0}
	var farm: ProductionBuilding = save.create_building(save.get_building_data("turkey_ranch"),Vector2i(25,20),{"legacy_road_exempt":true})
	farm.set_process(false)
	farm.enabled = false
	farm.manual_orders = [
		{"identity":str(person.identity),"state":"waiting","supplies":{"animal_feed":3,"wood":2}},
		{"identity":str(person.identity),"state":"done","supplies":{},"outputs":{"turkey_meat":2}},
		{"identity":str(person.identity),"state":"cooking","supplies":{}}
	]
	farm.batch = {"id":"turkey_meat","inputs":{"animal_feed":8,"well_water":2,"wood":1},"outputs":{"turkey_meat":1},"output":"turkey_meat","quantity":1,"elapsed":100.0,"duration":3240.0}
	check(not farm.manual_mode(),"Animal farms never use manual production, even with old saved orders")
	check(farm.active_recipe().inputs == {"animal_feed":1,"well_water":1},"Turkey fixed production uses exactly one feed and one water with no wood")
	var at: Vector3 = world.get_node("FarmWork").world(Vector2i(25,22))
	person.position = [at.x,at.z]
	ui.local_server.publish_world(code)
	ui.local_server.publish_players(code)
	await create_timer(0.15).timeout
	var replica: Building = ui.world.get_node("GridManager").get_building(farm.grid_position)
	check(ui.guidance.describe(replica).get("action","") != "production","Clicking an animal with legacy orders cannot open a recipe menu")
	ui.game_interface.open_production(farm.grid_position)
	check(ui.game_interface.menu != "Production","Direct production-menu entry is blocked for animal farms")
	var original_path: String = save.save_path
	save.save_path = "user://absent-auto-animal-migration/blocked.json"
	Animals.tick(farm,0.0)
	save.save_path = original_path
	wallet = ValleyPersonalRules.account(world,str(person.identity))
	check(farm.manual_orders.size() == 3 and int(wallet.inventory.animal_feed) == 10 and int(wallet.inventory.wood) == 5,"Failed migration save restores orders and ingredients without duplicate refunds")
	Animals.tick(farm,0.0)
	check(farm.enabled and farm.manual_orders.is_empty(),"Old paused farm becomes always-on and clears its recipe queue automatically")
	check(int(wallet.inventory.animal_feed) == 20 and int(wallet.inventory.well_water) == 11 and int(wallet.inventory.wood) == 8,"Unstarted ingredients, surplus feed/water and old wood return to their owner")
	check(int(wallet.inventory.turkey_meat) == 2,"Completed old products return directly to their owner")
	check(float(farm.batch.elapsed) == 100.0 and farm.batch.inputs == {"animal_feed":1,"well_water":1},"Paid cooking progress survives migration without a wood requirement")
	Animals.tick(farm,4000.0)
	check(int(wallet.inventory.turkey_meat) == 3 and farm.batch.is_empty(),"Old paid batch finishes once and credits its original owner")
	check(save.save_game() and save.load_game(),"Automatic-only animal migration survives save/reopen")
	wallet = ValleyPersonalRules.account(world,str(person.identity))
	farm = world.get_node("GridManager").get_building(Vector2i(25,20))
	farm.set_process(false)
	Animals.tick(farm,0.0)
	check(int(wallet.inventory.animal_feed) == 20 and int(wallet.inventory.wood) == 8 and int(wallet.inventory.turkey_meat) == 3,"Reopening cannot duplicate old refunds or products")
	for kind: String in ["sheep_pen","turkey_ranch","chicken_coop"]:
		var data: BuildingData = save.get_building_data(kind)
		var candidate: ProductionBuilding = data.building_scene.instantiate()
		candidate.setup(Vector2i.ZERO,data)
		world.add_child(candidate)
		candidate.set_process(false)
		check(candidate.active_recipe().inputs == {"animal_feed":1,"well_water":1},kind+" needs only one feed and one water")
		for child: Node in candidate.get_children():
			if child is LivestockWaterMarker:
				child._process(0.0)
				check(child.feed_count.text == "1" and child.water_count.text == "1",kind+" floating counters show one remaining feed and water")
		candidate.queue_free()
	await stop(host)
	print("ALWAYS AUTO ANIMALS RESULT: %s failures" % failures)
	quit(1 if failures else 0)
