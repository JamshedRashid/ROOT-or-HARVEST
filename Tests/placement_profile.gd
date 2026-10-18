extends SceneTree
var world: Node3D
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var started := Time.get_ticks_usec()
	world = load("res://Scenes/Game/main.tscn").instantiate()
	world.get_node("SaveManager").authoritative = false
	root.add_child(world)
	await process_frame
	await process_frame
	print("PROFILE world_initialize_ms=", (Time.get_ticks_usec()-started)/1000.0)
	for child: Node in world.get_children(): child.set_process(false)
	var save: Node = world.get_node("SaveManager")
	var catalog: GameCatalog = world.get_node("BuildingPlacement").catalog
	for type: String in ["crop", "clover_field", "meadow", "pumpkin_patch", "banana_tree", "artisan_bakery", "lumber_mill"]:
		var data := catalog.building_for(type)
		if data == null: continue
		for repeat in range(2):
			started = Time.get_ticks_usec()
			var building: Building = save.create_building(data, Vector2i(4, 5), {})
			var creation_ms := (Time.get_ticks_usec()-started)/1000.0
			started = Time.get_ticks_usec()
			if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
			else: await process_frame
			print("PROFILE type=", type, " repeat=", repeat, " create_ms=", creation_ms, " first_frame_ms=", (Time.get_ticks_usec()-started)/1000.0)
			world.get_node("GridManager").remove_building(building.grid_position)
			building.queue_free()
			await process_frame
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
	print("PROFILE settled_empty_world fps=", 120000.0/total, " p50_ms=", samples[60], " p95_ms=", samples[114], " max_ms=", samples[119])
	world.queue_free()
	await process_frame
	quit()
