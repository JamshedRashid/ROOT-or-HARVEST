extends "res://Tests/friends_save_continue_integration.gd"

func run() -> void:
	test_port = 24904
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var terrain: Node3D = world.get_node("WorldAtmosphere").terrain
	check(terrain.seats.size() == 8 and terrain.seat_yaws.size() == 8,"Four benches each expose two fixed seats and facing angles")
	for index in range(8):
		var at: Vector3 = terrain.seats[index]
		for approach: Vector2 in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
			person.position = [at.x+approach.x,at.z+approach.y]
			person.yaw = approach.angle()
			host.request_seat.rpc_id(1,index)
			await create_timer(0.03).timeout
			check(int(person.get("seat",-1)) == index and person.position == [at.x,at.z] and is_equal_approx(float(person.yaw),float(terrain.seat_yaws[index])),"Seat snaps independently of approach "+str(index))
			host.request_seat.rpc_id(1,index)
			await create_timer(0.03).timeout
	var boat: TradeBoat = ui.world.get_node("TradeBoat")
	var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
	ui.set_process(false)
	ui.set_physics_process(false)
	var plank := boat.home_position+Vector3(-3.4,0.25,-1.2)
	camera.global_position = plank+Vector3.UP*12
	camera.look_at(plank,Vector3.FORWARD)
	check(boat.hit_test(camera.unproject_position(plank),camera),"Individual dock plank is clickable")
	var water := plank+Vector3(0,0,-1.0)
	check(not boat.hit_test(camera.unproject_position(water),camera),"Water beside the dock is not a Trade Depot target")
	var gap := plank+Vector3(0,0,0.17)
	check(not boat.hit_test(camera.unproject_position(gap),camera),"Gap between dock planks is not clickable")
	var person_point: Vector3 = boat.boatman.global_position+Vector3.UP*1.5
	camera.global_position = person_point+Vector3(5,3,4)
	camera.look_at(person_point)
	check(boat.hit_test(camera.unproject_position(person_point),camera),"Boatman mesh is clickable")
	var cave: Rect2 = terrain.cave_bounds.back()
	check(not terrain.walkable_point(Vector3(cave.get_center().x,0,cave.get_center().y)),"Cave rear wall blocks authoritative walking")
	await stop(host)
	print("BENCH DEPOT RESULT: %s failures" % failures)
	quit(1 if failures else 0)
