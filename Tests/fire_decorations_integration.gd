extends "res://Tests/friends_save_continue_integration.gd"
const TYPES := ["fire_oven","fire_forge","campfire","fire_torch"]

func verify_prop(item: Building, label: String) -> void:
	check(item != null and not item is ProductionBuilding,label+" is decorative, with no recipe queue")
	check(item.is_operational() and item.building_data.menu_category == "Decoration",label+" is ready without road or construction")
	var visual := item.find_child("FireDecorationVisual",true,false)
	check(visual != null and visual.materials.size() == 1 and visual.lights.size() == 1,label+" has its animated flame and local light")
	var before: float = visual.clock
	await create_timer(0.06).timeout
	check(visual.clock > before,label+" animation is live")
	check(item.get_node("WorldScaleVisual").scale == Vector3.ONE,label+" keeps authored proportions")

func run() -> void:
	root.size = Vector2i(1280,800)
	var solo: Node = load("res://Scenes/Game/main.tscn").instantiate()
	solo.get_node("SaveManager").save_path = "user://fire-decoration-solo.json"
	root.add_child(solo)
	await process_frame
	var save: Node = solo.get_node("SaveManager")
	var placement: Node = solo.get_node("BuildingPlacement")
	check(placement.catalog.validate().is_empty(),"Shared catalog validates")
	var ui: Node = solo.get_node("UI")
	var has_category := false
	for i in range(ui.categories.item_count): has_category = has_category or ui.categories.get_item_text(i) == "Decoration"
	check(has_category,"Solo store exposes Decoration category")
	for i in range(TYPES.size()):
		var data: BuildingData = save.get_building_data(TYPES[i])
		var before: int = solo.get_node("Inventory").money
		placement.select_building(data)
		placement.current_grid_position = Vector2i(24+i,24)
		placement.current_world_position = solo.get_node("GridManager").grid_to_world(placement.current_grid_position)
		placement.mouse_is_on_ground = true
		placement.place_building()
		check(placement.finish_placement(),"Solo confirms "+TYPES[i])
		placement.stop_placement()
		check(solo.get_node("Inventory").money == before-data.build_cost,"Solo purchase charges exactly once")
		await verify_prop(solo.get_node("GridManager").get_building(Vector2i(24+i,24)),"Solo "+TYPES[i])
	check(save.save_game() and save.load_game(),"Solo decorations save/reload")
	for i in range(TYPES.size()): check(solo.get_node("GridManager").get_building(Vector2i(24+i,24)).get_building_type() == TYPES[i],"Solo restores "+TYPES[i])
	solo.queue_free()
	await process_frame
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fire-decoration-solo.json"+suffix))
	test_port = 24921
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var client: ValleyClientUI = host.get_node("ClientUI")
	client.set_physics_process(false)
	var room: Dictionary = client.local_server.rooms[code]
	var world: Node = room.world
	save = world.get_node("SaveManager")
	world.get_node("SoloServices").set_process(false)
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var wallet := ValleyPersonalRules.account(world,str(person.identity))
	wallet.money = 5000
	for i in range(TYPES.size()):
		wallet.role = ValleyPersonalRules.ROLES[i]
		var cell := Vector2i(24+i,24)
		var at: Vector3 = world.get_node("GridManager").grid_to_world(cell)
		person.position = [at.x,at.z+6]
		var data: BuildingData = save.get_building_data(TYPES[i])
		check(ValleyPersonalRules.allowed(data,str(wallet.role)),"Every profession can purchase decorations")
		var before: int = wallet.money
		host.build.rpc_id(1,TYPES[i],cell,100+i)
		await create_timer(0.12).timeout
		check(wallet.money == before-data.build_cost,"Friends purchase charges contributor once")
		host.build.rpc_id(1,TYPES[i],cell,100+i)
		await create_timer(0.06).timeout
		check(wallet.money == before-data.build_cost,"Duplicate purchase request is not charged twice")
		await verify_prop(world.get_node("GridManager").get_building(cell),"Friends "+TYPES[i])
		check(client.world.get_node("GridManager").get_building(cell) != null,"Decoration replicates to client")
	client.game_interface.open_menu("Store")
	has_category = false
	for picker: Node in client.actions_body.find_children("*","OptionButton",true,false):
		for i in range(picker.item_count): has_category = has_category or picker.get_item_text(i) == "Decoration"
	check(has_category,"Friends store exposes Decoration category")
	var camp: Building = world.get_node("GridManager").get_building(Vector2i(26,24))
	var at: Vector3 = world.get_node("GridManager").grid_to_world(Vector2i(26,25))
	person.position = [at.x,at.z]
	var message: String = preload("res://Scripts/Multiplayer/valley_rotation.gd").rotate(world,person,camp.grid_position,0,str(camp.get_instance_id()),room.players.values())
	check(message.begins_with("Building rotated"),"Decoration rotates through existing host validation")
	message = preload("res://Scripts/Multiplayer/valley_relocation.gd").move(world,person,camp.grid_position,Vector2i(26,26),camp.orientation,str(camp.get_instance_id()),room.players.values())
	check(message.begins_with("Building moved"),"Decoration moves through existing host validation")
	check(save.save_game() and save.load_game(),"Friends decorations save/reload")
	check(world.get_node("GridManager").get_building(Vector2i(26,26)).get_building_type() == "campfire","Moved decoration restores at saved destination")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history+suffix))
	print("FIRE DECORATION RESULT: %d failures" % failures)
	quit(1 if failures else 0)
