extends "res://Tests/friends_save_continue_integration.gd"
const Animals = preload("res://Scripts/Multiplayer/valley_livestock.gd")
const Care = preload("res://Scripts/Multiplayer/valley_tools.gd")

func run() -> void:
	test_port = 24903
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var save: Node = world.get_node("SaveManager")
	world.get_node("SoloServices").set_process(false)
	var first: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var wallet := ValleyPersonalRules.account(world,str(first.identity))
	wallet.role = "dairy"
	wallet.inventory = {"animal_feed":20,"well_water":20}
	var farms: Array[Building] = []
	for i in range(5):
		var kind: String = ["cow", "goat_shed", "chicken_coop", "sheep_pen", "turkey_ranch"][i]
		var data: BuildingData = save.get_building_data(kind)
		if data == null and i == 0: data = save.get_building_data("cow_shed")
		check(data != null,"Catalog contains " + kind)
		if data == null: await stop(host); quit(1); return
		var farm: Building = save.create_building(data,Vector2i(5+i*4,22),{"legacy_road_exempt":true})
		farm.set_process(false)
		farms.append(farm)
		var at: Vector3 = world.get_node("FarmWork").world(farm.grid_position+Vector2i(0,2))
		first.position = [at.x,at.z]
		var need := Animals.requirement(farm)
		wallet.equipped = "animal_feed"
		for j in range(need): check(Care.care(world,first,farm.grid_position).contains("Delivered"),kind+" accepts feed "+str(j+1))
		var stock: int = wallet.inventory.animal_feed
		Care.care(world,first,farm.grid_position)
		check(int(wallet.inventory.animal_feed) == stock,kind+" rejects extra feed")
		wallet.equipped = "tool:pail"
		for j in range(need): check(Care.care(world,first,farm.grid_position).contains("Delivered"),kind+" accepts water "+str(j+1))
		stock = wallet.inventory.well_water
		Care.care(world,first,farm.grid_position)
		check(int(wallet.inventory.well_water) == stock,kind+" rejects extra water")
		Animals.tick(farm,0.0)
		check(farm.feed_stock == 0 and farm.drinking_water == 0 and Animals.busy(farm),kind+" reserves exact cycle inputs together")
		Animals.tick(farm,5.0)
		var elapsed: float = farm.milk_progress if farm is MilkCow else float(farm.batch.elapsed)
		check(save.save_game() and save.load_game(),kind+" saves an in-progress cycle")
		farm = (world.get_node("GridManager") as GridManager).get_building(Vector2i(5+i*4,22))
		farm.set_process(false)
		wallet = ValleyPersonalRules.account(world,str(first.identity))
		var restored: float = farm.milk_progress if farm is MilkCow else float(farm.batch.elapsed)
		check(is_equal_approx(elapsed,restored) and farm.feed_stock == 0 and farm.drinking_water == 0,kind+" restores progress without consuming inputs twice")
		Animals.tick(farm,10000.0)
		check((world.get_node("FarmWork") as FarmWork).ready(farm),kind+" produces without recipe selection")
	if "--capture" in OS.get_cmdline_user_args():
		ui.local_server.publish_world(code)
		await create_timer(0.3).timeout
		ui.set_process(false)
		ui.set_physics_process(false)
		ui.root_control.hide()
		var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
		for i in range(5):
			var replica: Building = ui.world.get_node("GridManager").get_building(Vector2i(5+i*4,22))
			camera.global_position = replica.global_position+Vector3(7,7,9)
			camera.look_at(replica.global_position+Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Docs/livestock-preview-%s.png" % i)
		var placement: VillagePlacement = ui.world.get_node("BuildingPlacement")
		placement.select_building(save.get_building_data("drinking_well"))
		placement.current_grid_position = Vector2i(7,22)
		placement.current_position_is_valid = true
		var preview: Node = ui.guidance.get_node("SupplyRangePreview")
		preview.call("_process",0.0)
		var expected := Animals.allocations(ui.world,placement.selected_building_data,placement.current_grid_position)
		check(preview.get("links").size() == expected.size() and expected.size() == 2,"Placement range preview renders the exact connected farms")
		var center: Vector3 = ui.world.get_node("FarmWork").world(Vector2i(8,22))
		camera.global_position = center+Vector3(12,16,17)
		camera.look_at(center)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://Docs/supplier-preview.png")
		ui.cancel_carry()
		ui.root_control.show()
	check(save.save_game() and save.load_game(),"Animal outputs and cycle states survive disk reload")
	var grid: GridManager = world.get_node("GridManager")
	for i in range(5):
		var farm: Building = grid.get_building(Vector2i(5+i*4,22))
		farm.set_process(false)
		check((world.get_node("FarmWork") as FarmWork).ready(farm),"Ready output survives reload "+str(i))
		var at: Vector3 = world.get_node("FarmWork").world(farm.grid_position+Vector2i(0,2))
		first.position = [at.x,at.z]
		save.room_metadata.get_or_add("owners",{})["%s,%s" % [farm.grid_position.x,farm.grid_position.y]] = "another-builder"
		check(ValleyPersonalRules.gather(world,first,farm.grid_position).begins_with("Collected"),"Same-profession collection ignores farm builder "+str(i))
		check(Animals.missing(farm,false) == Animals.requirement(farm) and Animals.missing(farm,true) == Animals.requirement(farm) and farm.livestock_suppliers.is_empty(),"Collection resets both requirements and supplier grants "+str(i))
		Animals.tick(farm,10000.0)
		check(not Animals.busy(farm),"Next cycle cannot run without new inputs "+str(i))
	# Supplier capacity and overlap: four farms compete for one mill/well.
	var nearby: Array[Building] = []
	for cell: Vector2i in [Vector2i(7,7),Vector2i(10,7),Vector2i(7,10),Vector2i(10,10)]:
		var farm: Building = save.create_building(save.get_building_data("sheep_pen"),cell,{"legacy_road_exempt":true})
		farm.set_process(false)
		nearby.append(farm)
	var mill: Building = save.create_building(save.get_building_data("feed_mill"),Vector2i(9,4),{"legacy_road_exempt":true})
	var well: Building = save.create_building(save.get_building_data("drinking_well"),Vector2i(5,8),{"legacy_road_exempt":true})
	mill.set_process(false)
	mill.pending_outputs = {"animal_feed":10}
	mill.building_data = mill.building_data.duplicate()
	mill.building_data.animal_supply_radius = 6
	well.set_process(false)
	var served := 0
	for farm: Building in nearby:
		Animals.supply(farm)
		Animals.supply(farm)
		if farm.feed_stock > 0: served += 1
		check(farm.feed_stock <= 1 and farm.drinking_water <= 1,"One supplier grants at most one unit per farm per cycle")
	check(served == 0 and int(mill.pending_outputs.animal_feed) == 10,"Nearby farms never consume feed from mills automatically")
	check(Animals.allocations(world,mill.building_data,mill.grid_position).is_empty(),"Feed mill has no automatic connections")
	var mill_b: Building = save.create_building(save.get_building_data("feed_mill"),Vector2i(7,4),{"legacy_road_exempt":true})
	mill_b.set_process(false)
	mill_b.pending_outputs = {"animal_feed":10}
	var well_b: Building = save.create_building(save.get_building_data("drinking_well"),Vector2i(5,10),{"legacy_road_exempt":true})
	well_b.set_process(false)
	var sheep: Building = nearby[0]
	sheep.feed_stock = 1 # Manual contribution combines with automatic well water.
	Animals.supply(sheep)
	check(sheep.feed_stock == 1 and sheep.drinking_water == 1,"Overlapping suppliers stop at the one-feed/one-water requirement")
	Animals.supply(sheep)
	check(sheep.feed_stock == 1 and sheep.drinking_water == 1,"Repeated supplier ticks cannot overfill")
	var ledger := sheep.livestock_suppliers.duplicate(true)
	var failed_path: String = save.save_path
	save.save_path = "user://absent-livestock-directory/fail.json"
	Animals.tick(sheep,0.0)
	check(sheep.batch.is_empty() and sheep.feed_stock == 1 and sheep.drinking_water == 1 and sheep.livestock_suppliers == ledger,"Failed cycle save restores both inputs and supplier ledger")
	save.save_path = failed_path
	var before := sheep.feed_stock
	save.authoritative = false
	Animals.tick(sheep,1000.0)
	check(sheep.feed_stock == before and sheep.batch.is_empty(),"Replica cannot supply or produce")
	save.authoritative = true
	check(save.save_game() and save.load_game(),"Supplier grants survive save/reload")
	sheep = grid.get_building(Vector2i(7,7))
	sheep.set_process(false)
	check(sheep.livestock_suppliers == ledger and sheep.feed_stock == 1 and sheep.drinking_water == 1,"Reload preserves partial stocks and per-cycle grants exactly")
	# Run the existing corn recipe, consume one finished feed automatically, collect the other manually.
	var corn_mill: ProductionBuilding = save.create_building(save.get_building_data("feed_mill"),Vector2i(25,4),{"legacy_road_exempt":true})
	corn_mill.set_process(false)
	var corn_farm: Building = save.create_building(save.get_building_data("sheep_pen"),Vector2i(25,7),{"legacy_road_exempt":true})
	corn_farm.set_process(false)
	Animals.supply(corn_farm)
	check(corn_farm.feed_stock == 0,"Empty feed mill cannot invent feed")
	wallet = ValleyPersonalRules.account(world,str(first.identity))
	wallet.inventory.corn = 2
	var mill_at: Vector3 = world.get_node("FarmWork").world(Vector2i(25,6))
	first.position = [mill_at.x,mill_at.z]
	var manual = preload("res://Scripts/Multiplayer/valley_manual_production.gd")
	check(manual.select(world,first,corn_mill.grid_position,"feed").contains("added"),"Existing corn-to-feed recipe remains usable")
	check(manual.transfer(world,first,corn_mill.grid_position,"supply","corn",2).contains("delivered"),"Feed mill charges its actual corn inputs")
	manual.tick(corn_mill,0.0)
	manual.tick(corn_mill,20.0)
	Animals.supply(corn_farm)
	check(corn_farm.feed_stock == 0 and int(corn_mill.manual_orders[0].outputs.animal_feed) == 2,"Finished feed stays in the mill for manual collection")
	var feed_before := int(wallet.inventory.get("animal_feed",0))
	manual.transfer(world,first,corn_mill.grid_position,"collect","",0)
	check(int(wallet.inventory.animal_feed) == feed_before+2,"Manual collection receives all processed feed")
	corn_farm.feed_stock = 0
	Animals.supply(corn_farm)
	check(corn_farm.feed_stock == 0,"Same mill cannot supply twice during one farm cycle")
	# A remote dairy player can deliver to another player's farm through the real RPC.
	var remote := guest()
	await wait_join(remote)
	remote.select_profession.rpc_id(1,"woodcutter")
	await create_timer(0.1).timeout
	var second: Dictionary = room.players[remote.multiplayer.get_unique_id()]
	var remote_wallet := ValleyPersonalRules.account(world,str(second.identity))
	remote_wallet.inventory = {"animal_feed":3,"well_water":3}
	remote_wallet.equipped = "animal_feed"
	var target: Building = grid.get_building(Vector2i(21,22))
	target.set_process(false)
	target.pending_outputs.clear()
	target.feed_stock = 0
	target.drinking_water = 0
	var at: Vector3 = world.get_node("FarmWork").world(target.grid_position+Vector2i(0,2))
	second.position = [at.x,at.z]
	if not save.room_metadata.has("owners"): save.room_metadata["owners"] = {}
	save.room_metadata.owners["21,22"] = str(first.identity)
	var request := int(second.last_request)+100
	remote.use_tool.rpc_id(1,target.grid_position,request)
	remote.use_tool.rpc_id(1,target.grid_position,request)
	await create_timer(0.2).timeout
	check(target.feed_stock == 1 and int(remote_wallet.inventory.animal_feed) == 2,"Remote care works across owners; duplicate RPC spends exactly once")
	ui.local_server.publish_world(code)
	await create_timer(0.2).timeout
	var replica: Building = remote.get_node("ClientUI").world.get_node("GridManager").get_building(target.grid_position)
	check(replica.feed_stock == 1,"Delivered stock replicates to the remote player")
	wallet = ValleyPersonalRules.account(world,str(first.identity))
	wallet.equipped = "animal_feed"
	first.position = second.position.duplicate()
	target.feed_stock = 0
	var total_feed: int = int(wallet.inventory.get("animal_feed",0))+int(remote_wallet.inventory.animal_feed)
	host.use_tool.rpc_id(1,target.grid_position,int(first.last_request)+100)
	remote.use_tool.rpc_id(1,target.grid_position,request+1)
	await create_timer(0.2).timeout
	check(target.feed_stock == 1 and int(wallet.inventory.get("animal_feed",0))+int(remote_wallet.inventory.animal_feed) == total_feed-1,"Simultaneous contributors fill the last feed slot with one total charge")
	remote_wallet.equipped = "well_water"
	remote.use_tool.rpc_id(1,target.grid_position,request+2)
	await create_timer(0.15).timeout
	check(target.drinking_water == 1 and int(remote_wallet.inventory.well_water) == 2,"A Woodcutter can deliver held water to another player's animals")
	# Shared animal collection remains profession-gated and duplicate-safe.
	target.pending_outputs = {"turkey_meat":1}
	check(ValleyPersonalRules.gather(world,second,target.grid_position).contains("profession"),"Other professions cannot collect animal products")
	remote.select_profession.rpc_id(1,"dairy")
	await create_timer(0.15).timeout
	var meat_before: int = remote_wallet.inventory.get("turkey_meat",0)
	var collect_request := int(second.last_request)+100
	remote.request_gather.rpc_id(1,target.grid_position,collect_request)
	remote.request_gather.rpc_id(1,target.grid_position,collect_request)
	await create_timer(0.2).timeout
	check(target.pending_outputs.is_empty() and int(remote_wallet.inventory.get("turkey_meat",0)) == meat_before+1,"Remote same-profession player collects another builder's animal output exactly once")
	# Legacy recipe orders cannot trap animal buildings in removal mode.
	target.manual_orders = [
		{"identity":str(first.identity),"state":"waiting","supplies":{"animal_feed":2,"well_water":1}},
		{"identity":str(second.identity),"state":"done","outputs":{"wool":3},"supplies":{}},
		{"identity":str(first.identity),"state":"cooking","supplies":{}}
	]
	target.batch = {"inputs":{"corn":2},"outputs":{"turkey_meat":1},"duration":3240.0,"elapsed":12.0,"output":"turkey_meat","quantity":1}
	var before_feed: int = wallet.inventory.get("animal_feed",0)
	var before_water: int = wallet.inventory.get("well_water",0)
	var before_corn: int = wallet.inventory.get("corn",0)
	var before_wool: int = remote_wallet.inventory.get("wool",0)
	check(world.get_node("BuildingPlacement").removal_problem(target).is_empty(),"Legacy animal orders allow confirmed removal")
	var remove_request := int(first.last_request)+100
	host.demolish.rpc_id(1,target.grid_position,remove_request,str(target.get_instance_id()))
	host.demolish.rpc_id(1,target.grid_position,remove_request,str(target.get_instance_id()))
	await create_timer(0.2).timeout
	check(grid.get_building(Vector2i(21,22)) == null,"Confirmed removal deletes the legacy-order animal farm")
	check(int(wallet.inventory.get("animal_feed",0)) == before_feed+2 and int(wallet.inventory.get("well_water",0)) == before_water+1 and int(wallet.inventory.get("corn",0)) == before_corn+2,"Waiting and cancelled cooking inputs return to their contributor exactly once")
	check(int(remote_wallet.inventory.get("wool",0)) == before_wool+3,"Legacy finished products return to their owner exactly once")
	await stop_guest(remote)
	await stop(host)
	print("LIVESTOCK CYCLE FAILURES: ",failures)
	quit(1 if failures else 0)
