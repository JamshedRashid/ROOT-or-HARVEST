extends "res://Tests/friends_save_continue_integration.gd"

func inspect_models(world: Node, label: String) -> void:
	var save: Node = world.get_node("SaveManager")
	var mill: ProductionBuilding = save.create_building(save.get_building_data("mill"),Vector2i(25,20),{"legacy_road_exempt":true})
	var well: DrinkingWell = save.create_building(save.get_building_data("drinking_well"),Vector2i(28,20),{})
	mill.set_process(false)
	check(mill.building_data.footprint == Vector2i(2,2) and well.building_data.footprint == Vector2i.ONE,label+" preserves placement footprints")
	check(mill.building_data.recipes.size() == 3 and well.building_data.drinking_water_source,label+" preserves mill recipes and well source status")
	var visual := mill.find_child("KayKitWindmillVisual",true,false)
	var blades: Node3D = visual.blades
	var body: Node3D = visual.find_child("building_windmill_top_blue",true,false)
	var body_before := body.transform
	var hub_before := blades.position
	var angle := blades.rotation.z
	await create_timer(0.15).timeout
	check(not is_equal_approx(angle,blades.rotation.z),label+" blades animate independently of production processing")
	check(body.transform == body_before and blades.position == hub_before,label+" tower and rotor hub remain fixed while blades rotate")
	mill.apply_orientation(1)
	angle = blades.rotation.z
	await create_timer(0.1).timeout
	check(not is_equal_approx(angle,blades.rotation.z),label+" blades keep rotating after building rotation")
	check(well.find_child("KayKitWellVisual",true,false) != null,label+" well uses selected KayKit model")
	check(mill.get_node("WorldScaleVisual").scale == Vector3.ONE and well.get_node("WorldScaleVisual").scale == Vector3.ONE,label+" preserves authored model proportions and terrain grounding")
	check(mill.building_data.icon.resource_path == "res://Assets/Previews/mill.png" and well.building_data.icon.resource_path == "res://Assets/Previews/drinking_well.png",label+" catalog icons use matching rendered models")

func run() -> void:
	root.size = Vector2i(1280,800)
	var solo: Node = load("res://Scenes/Game/main.tscn").instantiate()
	solo.get_node("SaveManager").save_path = "user://kaykit-mill-well-solo.json"
	root.add_child(solo)
	await process_frame
	await inspect_models(solo,"Solo")
	var save: Node = solo.get_node("SaveManager")
	check(save.save_game() and save.load_game(),"Solo saves and reloads the replacement models without migration")
	var restored: Building = solo.get_node("GridManager").get_building(Vector2i(25,20))
	check(restored != null and restored.find_child("KayKitWindmillVisual",true,false) != null,"Saved Solo windmill reloads with animated new visual")
	solo.queue_free()
	await process_frame
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kaykit-mill-well-solo.json"+suffix))
	test_port = 24919
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	await inspect_models(room.world,"Friends host")
	ui.local_server.publish_world(code)
	await create_timer(0.2).timeout
	var replica: Building = ui.world.get_node("GridManager").get_building(Vector2i(25,20))
	check(replica != null and replica.find_child("KayKitWindmillVisual",true,false) != null,"Friends client receives the replacement model through existing snapshots")
	var fan: Node3D = replica.find_child("KayKitWindmillVisual",true,false).blades
	var before := fan.rotation.z
	await create_timer(0.1).timeout
	check(not is_equal_approx(before,fan.rotation.z),"Friends client animates blades locally with no animation RPC")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history+suffix))
	print("KAYKIT MILL / WELL RESULT: %d failures" % failures)
	quit(1 if failures else 0)
