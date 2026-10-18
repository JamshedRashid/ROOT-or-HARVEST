extends SceneTree
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1
func run() -> void:
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24855
	ui.village_title.text = "Placement stability fixture"
	ui.start_lan_host()
	for attempt in range(300):
		await create_timer(0.02).timeout
		if ui.world != null and not host.local_room.is_empty(): break
	if ui.world == null: check(false, "host starts"); quit(1); return
	var source: Node3D = ui.local_server.rooms[host.local_room].world
	var save: Node = source.get_node("SaveManager")
	var grid: GridManager = source.get_node("GridManager")
	var catalog: GameCatalog = source.get_node("BuildingPlacement").catalog
	var work: FarmWork = source.get_node("FarmWork")
	var scaled: Building = ui.world.get_node("GridManager").get_building(Vector2i(17, 12))
	var scaled_id := scaled.get_instance_id()
	var wrapper: Node3D = scaled.get_node_or_null("WorldScaleVisual")
	check(wrapper != null and float(scaled.get_meta("visual_height", 0)) >= 5.59, "replica building has its final height immediately")
	var scale_before: Vector3 = wrapper.scale
	for type: String in ["clover_field", "meadow", "lettuce_field", "strawberry_field", "garlic_farm", "clay_field", "pumpkin_patch", "banana_tree"]:
		var item: Building = save.create_building(catalog.building_for(type), Vector2i(5, 5), {})
		check(item != null, "place " + type)
		check(work.walkable(Vector2i(5, 5)) == (type in ["clover_field", "meadow", "lettuce_field", "strawberry_field", "garlic_farm", "clay_field"]), "ground-cover walkability retains solid plants: " + type)
		check(not grid.can_place_footprint(Vector2i(5, 5)), "walking does not release placement occupancy: " + type)
		var before := Time.get_ticks_usec()
		ui.apply_world(save.capture_state())
		print("PROFILE replica_patch_ms=", (Time.get_ticks_usec()-before)/1000.0)
		var same: Building = ui.world.get_node("GridManager").get_building(Vector2i(17, 12))
		check(same.get_instance_id() == scaled_id and same.get_node("WorldScaleVisual").scale == scale_before, "placing " + type + " preserves existing building identity and scale")
		grid.remove_building(item.grid_position)
		item.queue_free()
		ui.apply_world(save.capture_state())
		check(ui.world.get_node("GridManager").get_building(Vector2i(5, 5)) == null, "replica removes only the deleted object")
		await process_frame
	var structure: Building = save.create_building(catalog.building_for("artisan_bakery"), Vector2i(5, 5), {"construction": {"delivered": {}, "duration": 8, "elapsed": 0}})
	check(structure.construction_visual != null and structure.get_node_or_null("WorldScaleVisual") == null, "restored construction shows scaffolding before completion")
	structure.set_construction({})
	check(structure.get_node_or_null("WorldScaleVisual") != null and structure.construction_visual == null, "construction completion applies final proportions synchronously")
	var transform_before: Transform3D = structure.get_node("WorldScaleVisual").transform
	structure.set_construction({})
	check(structure.get_node("WorldScaleVisual").transform == transform_before, "unchanged construction state cannot rebuild or reset visuals")
	check(save.save_game(), "optimized world still saves successfully")
	if DisplayServer.get_name() != "headless":
		var samples: Array[float] = []
		var tick := Time.get_ticks_usec()
		for frame in range(120):
			await process_frame
			var now := Time.get_ticks_usec()
			samples.append((now-tick)/1000.0)
			tick = now
		samples.sort()
		var total := 0.0
		for sample in samples: total += sample
		print("PROFILE live_village fps=", 120000.0/total, " p50_ms=", samples[60], " p95_ms=", samples[114], " max_ms=", samples[119])
	if "--capture-placement" in OS.get_cmdline_user_args():
		var index := 0
		for type: String in ["clover_field", "meadow", "lettuce_field", "strawberry_field"]:
			var plant: Crop = save.create_building(catalog.building_for(type), Vector2i(8+index, 5), {})
			plant.growth_progress = 1.0
			plant.is_finished = true
			plant.update_visual()
			index += 1
		ui.apply_world(save.capture_state())
		ui.set_process(false)
		ui.set_physics_process(false)
		ui.root_control.hide()
		var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
		var focus: Vector3 = work.world(Vector2i(8, 6))
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 55
		camera.global_position = focus + Vector3(15, 16, 21)
		camera.look_at(focus + Vector3.UP)
		if "--no-shadows" in OS.get_cmdline_user_args():
			ui.world.get_node("WorldAtmosphere").quality = 0
			ui.world.get_node("DayNightCycle").shadows_allowed = false
			ui.world.get_node("DayNightCycle").apply_lighting()
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-placement-stability.png")
	var code: String = host.local_room
	host.close(); ui.stop_local_test(); host.queue_free()
	await process_frame
	await process_frame
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://friends_valley/rooms/" + code + ".json" + suffix))
	print("PLACEMENT STABILITY RESULT: %d failures" % failures)
	quit(1 if failures else 0)
