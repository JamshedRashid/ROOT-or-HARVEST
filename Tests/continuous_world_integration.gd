extends "res://Tests/boat_shop_integration.gd"

func passage_blocks(camera: Camera3D, point: Vector3) -> bool:
	if not camera.is_position_in_frustum(point):
		return true
	var screen := camera.unproject_position(point)
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	for child: Node in boat.river_passage.get_children():
		var mesh := child as MeshInstance3D
		var inverse := mesh.global_transform.affine_inverse()
		var hit: Variant = mesh.get_aabb().intersects_ray(inverse * origin, inverse.basis * direction)
		if hit is Vector3 and origin.distance_to(mesh.global_transform * hit) < origin.distance_to(point) - 0.01:
			return true
	return false

func passage_hides_boat(camera: Camera3D, center: Vector3) -> bool:
	for x in [-2.0, 0.0, 2.0]:
		for y in [-0.1, 3.0, 6.0]:
			for z in [-4.0, 0.0, 4.0]:
				if not passage_blocks(camera, center + Vector3(x, y, z)):
					return false
	return true

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-continuous-world-integration.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	boat = main.get_node("TradeBoat")
	freeze()
	boat.set_process(false)
	var landscape: Node3D = main.get_node("VillageLandscape")
	var pivot: Node3D = main.get_node("CameraPivot")
	var camera: Camera3D = pivot.camera
	check(landscape.find_children("*", "CollisionObject3D", true, false).is_empty() and landscape.find_children("*", "Building", true, false).is_empty(), "landscape is decorative, with no physical/building jobs")
	check(work.grid.grid_dimensions == Vector2i(32, 32) and not work.grid.is_inside_grid(Vector2i(-1, 5)) and not work.grid.is_inside_grid(Vector2i(32, 5)), "scenery never expands placement beyond 32 by 32")
	check(landscape.get_node("Trunks").multimesh.instance_count > 1500 and landscape.get_node("Leaves").multimesh.instance_count == landscape.get_node("Trunks").multimesh.instance_count and landscape.get_child_count() < 220, "distant trees are batched rather than thousands of scene nodes")
	var coverage := true
	var hidden_entries := true
	for resolution in [Vector2i(1280, 800), Vector2i(390, 844), Vector2i(2560, 1080)]:
		root.size = resolution
		pivot._process(0)
		for yaw in range(24):
			pivot.rotation.y = yaw * PI / 12
			pivot.fit_town()
			camera.size = pivot.max_zoom
			for focus in [Vector3(-5000, 0, -5000), Vector3(5000, 0, 5000), work.grid.ground.global_position]:
				pivot.global_position = focus
				pivot.clamp_focus()
				for zoom in [pivot.min_zoom, pivot.max_zoom]:
					camera.size = zoom
					hidden_entries = hidden_entries and passage_hides_boat(camera, boat.destination)
				camera.size = pivot.max_zoom
				for screen in [Vector2(1, 1), Vector2(resolution.x - 1, 1), Vector2(1, resolution.y - 1), Vector2(resolution.x - 1, resolution.y - 1)]:
					var point: Variant = Plane(Vector3.UP, landscape.surface_y).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
					coverage = coverage and point is Vector3
					if point is Vector3:
						coverage = coverage and absf(point.x - work.grid.ground.global_position.x) < landscape.WORLD_SPAN / 2 and absf(point.z - work.grid.ground.global_position.z) < landscape.WORLD_SPAN / 2
	check(coverage, "scenery and continuous river cover every screen corner at supported max zoom, pan bounds and 24 orbit angles")
	check(hidden_entries, "river passage physically hides hull, pole and boatman across desktop, phone and ultrawide views at pan limits, zoom limits and 24 orbit angles")
	root.size = Vector2i(1280, 800)
	pivot._process(0)
	pivot.fit_town()
	inventory.add_resource("wheat", 10)
	var original_money: int = inventory.money
	check(is_equal_approx(boat.TRAVEL_SPEED, 3.75), "original 45-units-in-12-seconds visible speed preserved")
	check(is_equal_approx(boat.LOAD_TIME + 2 * boat.TRAVEL_TIME + boat.MARKET_TIME, 36.0), "full round trip remains 36 seconds, five seconds longer than the earlier cycle")
	for direction in ["OUTBOUND", "RETURNING"]:
		for portion in [0.02, 0.25, 0.5, 0.9]:
			boat.state = direction
			boat.leg_distance = boat.TRAVEL_DISTANCE
			boat.elapsed = boat.duration() * portion
			boat.update_visual(0)
			var before_z: float = boat.vessel.position.z
			boat._process(1.0)
			check(absf(absf(boat.vessel.position.z - before_z) - 3.75) < 0.001, "%s movement stays at original speed at progress %s" % [direction, portion])
			var elapsed_before: float = boat.elapsed
			var position_before: Vector3 = boat.vessel.position
			boat.restore(boat.save_state())
			check(is_equal_approx(boat.elapsed, elapsed_before) and boat.vessel.position.is_equal_approx(position_before), "current short-route reload preserves progress and position")
			for version in [1, 2, 3]:
				var old_leg: float = 125.0 if version == 3 else boat.LEGACY_ROUTE_DISTANCE
				var old_elapsed: float = portion * (12.0 if version == 1 else old_leg / boat.TRAVEL_SPEED)
				var old_distance: float = old_leg * (pow(portion, 3.0) if direction == "OUTBOUND" else pow(1.0 - portion, 3.0)) if version == 1 else old_leg * (portion if direction == "OUTBOUND" else 1.0 - portion)
				boat.restore({"state": direction, "elapsed": old_elapsed, "motion_version": version, "leg_distance": old_leg, "item_id": "wheat", "quantity": 5, "revenue": 50})
				var expected_distance: float = minf(old_distance, boat.leg_distance)
				check(absf(boat.vessel.position.z - boat.route_position(expected_distance).z) < 0.001, "old motion profile preserves short-route progress and caps long travel without changing transactions")
				var migrated_elapsed: float = boat.elapsed
				boat.restore(boat.save_state())
				check(is_equal_approx(boat.elapsed, migrated_elapsed), "short-route migration runs once")
	boat.restore({"state": "IDLE"})
	check(inventory.money == original_money, "movement checks and checkpoint migration never pay or reserve goods")
	check(boat.dispatch(placement.catalog.item_for("wheat"), 5), "trader reserves one shipment")
	next_stage()
	boat._process(boat.duration() - 0.001)
	check(boat.state == "OUTBOUND" and passage_hides_boat(camera, boat.vessel.global_position), "outbound boat is physically covered before disappearing")
	check(not boat.hit_test(camera.unproject_position(boat.vessel.global_position + Vector3.UP * 0.7), camera), "covered boat cannot be selected through the passage roof")
	next_stage()
	check(boat.state == "SELLING" and not boat.vessel.visible and boat.duration() == 5 and inventory.money == original_money, "trader disappears for five seconds without a visible turnaround or immediate payment")
	boat._process(2)
	await boat_reload()
	check(not boat.vessel.visible and boat.state == "SELLING" and is_equal_approx(boat.elapsed, 2) and inventory.get_resource_amount("wheat") == 5, "hidden-away reload preserves elapsed time, cargo and reserved inventory")
	check(not boat.hit_test(camera.unproject_position(boat.destination), camera), "away trader is not pickable")
	pivot.rotation.y += PI / 2
	camera.size = pivot.max_zoom
	next_stage()
	check(boat.state == "RETURNING" and inventory.money == original_money + 50 and not boat.cargo_visual.visible and passage_hides_boat(camera, boat.vessel.global_position), "trader is paid once and starts return under cover in the changed camera view, empty")
	await boat_reload()
	await boat_reload()
	check(inventory.money == original_money + 50, "reloading return repeatedly never duplicates payment")
	boat._process(boat.duration() - 0.1)
	check(absf(boat.vessel.global_position.z - boat.home_position.z) <= boat.TRAVEL_SPEED * 0.1 + 0.001 and boat.vessel.visible, "return boat approaches dock at original speed")
	next_stage()
	check(boat.state == "IDLE" and inventory.get_resource_amount("wheat") == 5 and inventory.money == original_money + 50, "complete hidden journey keeps unsold stock and exactly one sale")
	check(boat.dispatch(placement.catalog.item_for("wheat"), 5), "second shipment can test exact round-trip timing")
	for tick in range(144):
		pivot.rotation.y = tick * PI / 12
		camera.size = pivot.max_zoom if tick % 2 == 0 else pivot.min_zoom
		boat._process(0.25)
		if tick == 65:
			check(boat.state == "SELLING" and not boat.vessel.visible and inventory.money == original_money + 50, "departure finishes at 16.5 seconds regardless of camera changes")
		if tick == 85:
			check(boat.state == "RETURNING" and inventory.money == original_money + 100, "payment occurs once at 21.5 seconds after the five-second hidden phase")
	check(boat.state == "IDLE" and inventory.money == original_money + 100 and inventory.get_resource_amount("wheat") == 0, "second full trip finishes at exactly 36 simulated seconds without excess charges or payments")
	print("CONTINUOUS WORLD RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
