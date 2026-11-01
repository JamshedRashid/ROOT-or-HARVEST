extends "res://Tests/delivery_integration.gd"

const Motion=preload("res://Scripts/Multiplayer/valley_motion.gd")
const Visuals=preload("res://Scripts/World/world_visuals.gd")

func run() -> void:
	main=load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path="user://world-upgrade-integration.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save=main.get_node("SaveManager")
	placement=main.get_node("BuildingPlacement")
	work=main.get_node("FarmWork")
	inventory=main.get_node("Inventory")
	ui=main.get_node("UI")
	freeze()
	var atmosphere: Node3D=main.get_node("WorldAtmosphere")
	atmosphere.set_process(false)
	var terrain: Node3D=atmosphere.terrain
	check(terrain.get_child_count()>100,"Shared explorable terrain has real collision chunks and scenery")
	check(terrain.seats.size()>=4 and terrain.perches.size()>100,"Scenic seats and actual tree perches exist")
	var west:=Vector3(terrain.village.position.x-20,0,terrain.center.z)
	check(terrain.walkable_point(west),"Western forest outside the village is explorable")
	check(not terrain.walkable_point(Vector3(terrain.ocean_x+20,0,terrain.center.z)),"Ocean is not walkable")
	check(not terrain.walkable_point(Vector3(terrain.center.x-terrain.FOREST_REACH-10,0,terrain.center.z)),"Outer world boundary prevents falling off terrain")
	await physics_frame
	var h: float=terrain.height_at(west.x,west.z)
	var query:=PhysicsRayQueryParameters3D.create(Vector3(west.x,h+5,west.z),Vector3(west.x,h-5,west.z))
	var hit:=main.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and hit.collider.is_in_group("exploration_ground"),"Exploration terrain has physical collision under the player")
	check(h>=terrain.base_y and is_equal_approx(Motion.floor_height(main,west),h),"Player uses the same exploration height as terrain")
	var person: Dictionary={"position":[west.x,west.z],"direction":[-1.0,0.0]}
	for frame in range(120): Motion.step(main,person,1.0/60,7)
	check(float(person.position[0])<west.x-5,"Character actually walks into the forest outside the farming grid")
	var shed: Building=add("woodshed",Vector2i(22,24))
	check(shed is StorageBuilding,"Existing woodshed reused")
	if shed is StorageBuilding:
		inventory.resources.wood=0
		Visuals.storage(shed)
		check(int(shed.get_meta("fill_stage"))==0,"Empty real stock shows empty woodshed")
		inventory.resources.wood=inventory.storage_capacity("wood")
		Visuals.storage(shed)
		check(int(shed.get_meta("fill_stage"))==4 and shed.get_node("VisibleStock").get_child_count()==12,"Full real stock fills four staged log rows")
		inventory.resources.wood=1
		Visuals.storage(shed)
		check(int(shed.get_meta("fill_stage"))==1 and inventory.resources.wood==1,"Removing stock reduces staged visuals without changing resources")
		shed.placement_confirmed=false
		Visuals.storage(shed)
		check(not shed.get_node("VisibleStock").visible,"Unconfirmed storage keeps stock display hidden")
		shed.placement_confirmed=true
		Visuals.storage(shed)
		check(shed.get_node("VisibleStock").visible,"Completing storage restores visibility without an inventory change")
	var house: Building=add("farmer_home",Vector2i(25,24))
	var old_footprint: Vector2i=house.building_data.footprint
	Visuals.resize(house)
	check(house.building_data.footprint==old_footprint and house.get_meta("visual_height",0)>=5.5,"Larger house visuals preserve existing grid footprint")
	var crop: Building=add("crop",Vector2i(20,24))
	Visuals.resize(crop)
	check(not crop.has_node("WorldScaleVisual"),"Crop visuals are not enlarged")
	atmosphere.elapsed=1000
	atmosphere.weather_until=2000
	atmosphere.weather="thunderstorm"
	atmosphere.next_lightning=999
	atmosphere.tick_authority()
	check(atmosphere.lightning_at>atmosphere.elapsed+2.0,"Host announces brief lightning before its visible flash")
	main.get_node("DayNightCycle").day_fraction=0.75
	atmosphere.rain=0.0
	atmosphere.next_star=999
	atmosphere.tick_authority()
	check(float(atmosphere.event.start)>atmosphere.elapsed+2.0,"Host announces short shooting stars ahead of snapshot delivery")
	atmosphere.weather="thunderstorm"
	atmosphere.rain=1.0
	atmosphere.cloud=0.95
	atmosphere.elapsed=1000
	atmosphere.weather_until=2000
	atmosphere.event={"kind":"shower","start":999.0,"seed":431}
	var snapshot: Dictionary=save.capture_state()
	check(snapshot.has("atmosphere") and snapshot.atmosphere.event.kind=="shower","Weather and shared celestial event included in existing save")
	atmosphere.weather="sunny"
	atmosphere.restore(snapshot.atmosphere)
	check(atmosphere.weather=="thunderstorm" and is_equal_approx(atmosphere.rain,1.0),"Weather and transition level restore correctly")
	check(save.save_game() and save.load_game(),"Expanded world saves and reloads with existing save machinery")
	check(atmosphere.weather=="thunderstorm" and int(atmosphere.event.seed)==431,"Saved weather and major event survive disk reload")
	var player: TownPlayer=main.get_node("TownPlayer")
	player.walk_mode=true
	player.global_position=terrain.seats[1]
	player.interact()
	check(player.scenic_seat==1,"Solo player can sit on a scenic seat")
	player.interact()
	check(player.scenic_seat==-1,"Solo player can stand up")
	var old_path:=GameSettings.path
	GameSettings.path="user://world-audio-test.cfg"
	GameSettings.write("audio","music_enabled",false)
	GameSettings.write("audio","sfx_enabled",true)
	GameSettings.audio()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")),"Music mute is independent from environmental SFX")
	GameSettings.write("audio","music_enabled",true)
	GameSettings.write("audio","sfx_enabled",false)
	GameSettings.audio()
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")),"SFX mute is independent from Music")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.path))
	GameSettings.path=old_path
	GameSettings.audio()
	main.queue_free()
	await process_frame
	print("WORLD UPGRADE RESULT: %s failures" % failures)
	quit(1 if failures else 0)
