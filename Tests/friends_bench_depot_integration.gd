extends "res://Tests/friends_save_continue_integration.gd"

func run() -> void:
	root.size = Vector2i(1280,800)
	test_port = 24904
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	host.select_profession.rpc_id(1,"dairy")
	await create_timer(0.15).timeout
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var person: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var terrain: Node3D = world.get_node("WorldAtmosphere").terrain
	ui.set_process(false)
	ui.set_physics_process(false)
	check(terrain.seats.size() == 8 and terrain.seat_yaws.size() == 8,"Four benches each expose two fixed seats and facing angles")
	for index in range(8):
		var at: Vector3 = terrain.seats[index]
		for approach: Vector2 in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
			person.position = [at.x+approach.x,at.z+approach.y]
			person.yaw = approach.angle()
			ui.camera_yaw = approach.angle()
			person.sneak = true
			host.request_seat.rpc_id(1,index)
			await create_timer(0.03).timeout
			check(int(person.get("seat",-1)) == index and person.position == [at.x,at.z] and is_equal_approx(float(person.yaw),float(terrain.seat_yaws[index])),"Seat snaps independently of approach "+str(index))
			ui.controller.pending.clear()
			ui.controller.pending.append({"seq":int(person.get("input_sequence",0))+1000,"direction":Vector2.ZERO,"yaw":approach.angle()+0.37,"sprint":false,"sneak":true,"jump":false,"delta":0.016})
			ui.local_server.publish_players(code)
			await create_timer(0.03).timeout
			ui.controller.render(0.016)
			var avatar: VoxelFarmer = ui.actors[str(host.multiplayer.get_unique_id())]
			var expected_yaw: float = float(terrain.seat_yaws[index])+PI
			check(absf(wrapf(avatar.rotation.y-expected_yaw,-PI,PI))<0.001,"Rendered player keeps the seat facing while old approach inputs are replayed "+str(index))
			check(avatar.global_position.is_equal_approx(at) and is_equal_approx(avatar.left_leg.rotation.x,-PI/2) and is_equal_approx(avatar.right_knee.rotation.x,PI/2) and is_equal_approx(avatar.rig.position.y,0.1),"Rendered seat position, hips and legs ignore approach crouching "+str(index))
			check(absf(wrapf(ui.camera_yaw-float(terrain.seat_yaws[index]),-PI,PI))<0.001,"Camera initially faces outwards when sitting "+str(index))
			if "--capture" in OS.get_cmdline_user_args() and index == 0 and approach == Vector2(1,0):
				var seat_camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
				seat_camera.global_position = at+Vector3(6,3.2,4.5)
				seat_camera.look_at(at+Vector3.UP)
				ui.root_control.hide()
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://Docs/chair-facing-fixed.png")
				ui.root_control.show()
			ui.controller.pending.clear()
			host.request_seat.rpc_id(1,index)
			await create_timer(0.03).timeout
	var boat: TradeBoat = ui.world.get_node("TradeBoat")
	var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
	ui.set_process(false)
	ui.set_physics_process(false)
	var landing: MeshInstance3D
	for node: Node in boat.dock_deck.get_children():
		if node is MeshInstance3D and bool(node.get_meta("trade_landing",false)):landing=node
	var faces:=landing.mesh.get_faces()
	var plank: Vector3=landing.to_global((faces[0]+faces[1]+faces[2])/3.0)
	camera.global_position = plank+Vector3.UP*12
	camera.look_at(plank,Vector3.FORWARD)
	check(boat.hit_test(camera.unproject_position(plank),camera),"Individual dock plank is clickable")
	var water := plank+Vector3(0,0,-5.0)
	check(not boat.hit_test(camera.unproject_position(water),camera),"Water beside the dock is not a Trade Depot target")
	var gap := plank+Vector3(0,0,5.0)
	check(not boat.hit_test(camera.unproject_position(gap),camera),"Space outside the end landing is not clickable")
	var person_point: Vector3 = boat.boatman.global_position+Vector3.UP*1.5
	camera.global_position = person_point+Vector3(5,3,4)
	camera.look_at(person_point)
	check(boat.hit_test(camera.unproject_position(person_point),camera),"Boatman mesh is clickable")
	var cave: Rect2 = terrain.cave_bounds.back()
	check(not terrain.walkable_point(Vector3(cave.get_center().x,0,cave.get_center().y)),"Cave rear wall blocks authoritative walking")
	await stop(host)
	print("BENCH DEPOT RESULT: %s failures" % failures)
	quit(1 if failures else 0)
