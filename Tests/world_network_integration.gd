extends "res://Tests/friends_gameplay_integration.gd"

func run() -> void:
	var host: ValleyNetwork=load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI=host.get_node("ClientUI")
	ui.host_port=24838
	ui.start_lan_host()
	await wait_join(host)
	host.select_profession.rpc_id(1, "farmer")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if ui.session_active(): break
	if not ui.session_active(): check(false,"World host starts"); quit(1); return
	# Movement checks begin after the optional host shortcut dialog is dismissed.
	var dismissed := false
	for attempt in range(200):
		await create_timer(0.02).timeout
		for child: Node in ui.actions_body.find_children("*", "Button", true, false):
			if child.text == "NOT NOW":
				child.pressed.emit()
				dismissed = true
				break
		if dismissed: break
	check(dismissed, "dismiss host shortcut offer before movement")
	var code:=host.local_room
	var second:=guest("WeatherGuest",code)
	await wait_join(second)
	check(not second.local_room.is_empty(),"World guest joins existing multiplayer architecture")
	var room: Dictionary=ui.local_server.rooms[code]
	var atmosphere: Node3D=room.world.get_node("WorldAtmosphere")
	atmosphere.set_process(false)
	atmosphere.weather="thunderstorm"
	atmosphere.rain=0.9
	atmosphere.elapsed=5000
	atmosphere.weather_until=5800
	atmosphere.event={"kind":"shower","start":4999.0,"seed":719}
	atmosphere.lightning_at=4999.0
	room.world.get_node("DayNightCycle").day_fraction=0.76
	ui.local_server.publish_world(code)
	await create_timer(0.2).timeout
	check(second.latest.world.atmosphere.weather=="thunderstorm" and second.latest.world.atmosphere.event.seed==719,"Guest receives host weather and major celestial event")
	check(absf(float(second.latest.world.day_cycle.fraction)-0.76)<0.002,"Guest receives host world time")
	var replica: Node3D=ui.world.get_node("WorldAtmosphere")
	check(replica.weather=="thunderstorm" and absf(replica.rain-0.9)<0.03,"Rendered replica uses host weather transition level")
	check(not ui.world.get_node("DayNightCycle").is_processing(),"Replica has no independent gameplay clock")
	var people: Dictionary=room.players
	var own: Dictionary=people[host.multiplayer.get_unique_id()]
	var other: Dictionary=people[second.multiplayer.get_unique_id()]
	var seat: Vector3=atmosphere.terrain.seats[1]
	own.position=[seat.x,seat.z]
	other.position=[seat.x,seat.z]
	host.request_seat.rpc_id(1,1)
	await create_timer(0.1).timeout
	check(int(own.get("seat",-1))==1,"Host validates and reserves nearby seat")
	second.request_seat.rpc_id(1,1)
	await create_timer(0.1).timeout
	check(int(own.get("seat",-1))==1,"Second player cannot take occupied seat")
	# Occupied-seat requests now select the free place on the same bench.
	check(int(other.get("seat",-1))==0 and other.position != own.position,"Friends fall back to separate bench places without overlapping")
	second.request_seat.rpc_id(1,0)
	await create_timer(0.1).timeout
	ui.local_server.publish_players(code)
	for attempt in range(100):
		await create_timer(0.02).timeout
		if int(second.latest.players[str(host.multiplayer.get_unique_id())].motion.get("seat",-1))==1: break
	check(int(second.latest.players[str(host.multiplayer.get_unique_id())].motion.get("seat",-1))==1,"Sitting state synchronizes to other player")
	ui.pad=Vector2.RIGHT
	for attempt in range(100):
		await create_timer(0.02).timeout
		if int(own.get("seat",-1))==-1: break
	ui.pad=Vector2.ZERO
	check(int(own.get("seat",-1))==-1,"Movement releases seat")
	second.request_seat.rpc_id(1,1)
	await create_timer(0.1).timeout
	check(int(other.get("seat",-1))==1,"Released seat can be used by friend")
	second.close()
	await create_timer(0.15).timeout
	check(room.players.size()==1,"Disconnect releases seated player reservation")
	var save: Node=room.world.get_node("SaveManager")
	var shed: Building=save.create_building(save.get_building_data("woodshed"),Vector2i(23,25),{"legacy_road_exempt":true})
	var stock: Node=room.world.get_node("Inventory")
	stock.resources.wood=stock.storage_capacity("wood")
	ui.local_server.publish_world(code)
	await create_timer(0.15).timeout
	replica.refresh_buildings()
	var replica_shed: Building=ui.world.get_node("GridManager").get_building(Vector2i(23,25))
	check(is_instance_valid(replica_shed) and int(replica_shed.get_meta("fill_stage",-1))==4,"Shared authoritative stock fills client's woodshed")
	stock.resources.wood=0
	ui.local_server.publish_world(code)
	await create_timer(0.15).timeout
	replica.refresh_buildings()
	check(int(replica_shed.get_meta("fill_stage",-1))==0,"Removing shared stock empties client's staged display")
	check(save.save_game(),"Authoritative environmental state saves with village")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	for branch: Node in branches: branch.queue_free()
	await process_frame
	print("WORLD NETWORK RESULT: %s failures" % failures)
	quit(1 if failures else 0)
