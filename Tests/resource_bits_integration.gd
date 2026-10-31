extends "res://Tests/friends_save_continue_integration.gd"
const Bits = preload("res://Scripts/Characters/resource_bits_visuals.gd")
const Visuals = preload("res://Scripts/World/world_visuals.gd")

func run() -> void:
	root.size = Vector2i(1280,800)
	var variants := {}
	for seed_value in range(20):
		var item := Bits.held("wood",seed_value)
		variants[int(item.get_meta("variant"))] = true
		check(int(item.get_meta("variant")) == Bits.variant(seed_value),"Wood variation is repeatable for a shared seed")
		item.free()
	check(variants.size() == 2,"Randomized single logs include leaf and plain models")
	var solo: Node = load("res://Scenes/Game/main.tscn").instantiate()
	solo.get_node("SaveManager").save_path = "user://resource-bits-solo.json"
	root.add_child(solo)
	await process_frame
	await process_frame
	var save: Node = solo.get_node("SaveManager")
	var inventory: Node = solo.get_node("Inventory")
	var player: TownPlayer = solo.get_node("TownPlayer")
	player.set_process(false)
	player.set_physics_process(false)
	inventory.resources = {"wood":20,"oak_wood":20,"well_water":2}
	for id: String in ["wood","oak_wood","well_water"]:
		player.inventory_view.order = [{"id":id,"offset":0}]
		player.inventory_view.selected = 0
		player.update_equipment()
		check(player.held_resource != null and not player.held_resource is Sprite3D,"Solo holds actual 3D "+id)
	var shed: StorageBuilding = save.create_building(save.get_building_data("woodshed"),Vector2i(25,20),{"legacy_road_exempt":true})
	Visuals.storage(shed)
	var seen := {}
	for item: Node in shed.get_node("VisibleStock").get_children(): seen[str(item.get_meta("item",""))] = true
	check(seen.has("wood") and seen.has("oak_wood"),"Mixed woodshed displays logs and oak planks")
	var unchanged: Dictionary = inventory.resources.duplicate(true)
	Visuals.storage(shed)
	check(inventory.resources == unchanged,"Storage rendering never changes resource amounts")
	inventory.resources = {"wood":0,"oak_wood":40}
	Visuals.storage(shed)
	seen.clear()
	for item: Node in shed.get_node("VisibleStock").get_children(): seen[str(item.get_meta("item",""))] = true
	check(seen.has("oak_wood") and not seen.has("wood"),"Same-fullness content swap refreshes the correct timber models")
	check(save.save_game() and save.load_game(),"Timber amounts and storage survive Solo save/reload")
	check(int(inventory.resources.get("oak_wood",0)) == 40,"Save/load preserves exact oak amount")
	var worker := VoxelFarmer.new()
	worker.role = "dairy"
	root.add_child(worker)
	check(worker.water_pail.find_child("bucket_metal",true,false) != null,"Dairy water tool uses the corrected RPGToolsBits metal bucket")
	check(worker.milk_pail.find_child("bucket_metal",true,false) == null,"Existing milk pail remains separate")
	worker.queue_free()
	solo.queue_free()
	await process_frame
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://resource-bits-solo.json"+suffix))
	test_port = 24923
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	host.select_profession.rpc_id(1,"woodcutter")
	await create_timer(0.1).timeout
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var wallet := ValleyPersonalRules.account(room.world,host.identity_token.sha256_text())
	wallet.inventory = {"wood":3,"oak_wood":2,"well_water":2}
	ui.local_server.publish_world(code)
	for id: String in ["wood","oak_wood","well_water","tool:pail"]:
		if id == "tool:pail":
			host.select_profession.rpc_id(1,"dairy")
			await create_timer(0.08).timeout
		host.equip_item.rpc_id(1,id)
		await create_timer(0.1).timeout
		ui.camera_mode = 1
		ui.controller.render(0.016)
		check(ui.controller.held != null and not ui.controller.held is Sprite3D,"Friends first-person uses 3D "+id)
	var avatar: VoxelFarmer = ui.actors[str(host.multiplayer.get_unique_id())]
	check(avatar.water_pail.visible,"Co-op pail tool shows metal water bucket")
	check(wallet.inventory == {"wood":3,"oak_wood":2,"well_water":2},"Changing held models consumes no resources")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history+suffix))
	print("RESOURCE BITS RESULT: %d failures" % failures)
	quit(1 if failures else 0)
