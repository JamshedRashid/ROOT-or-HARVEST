extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-road-connections-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	work = main.get_node("FarmWork")
	freeze()
	var grid := main.get_node("GridManager") as GridManager
	var origin := Vector2i(22, 22)
	var center := add("mud-road", origin) as MudRoad
	for mask in range(16):
		var neighbors: Array[Building] = []
		for index in range(4):
			if mask & (1 << index): neighbors.append(add("mud-road", origin + MudRoad.DIRECTIONS[index]))
		center.refresh_connections()
		check(center.connection_mask == mask, "road adjacency mask %s" % mask)
		check(center.road_visual.get_child_count() == 1, "one seamless road surface %s" % mask)
		for neighbor in neighbors:
			grid.remove_building(neighbor.grid_position)
			neighbor.queue_free()
		await process_frame
	center.refresh_connections()
	check(center.connection_mask == 0, "removal disconnects road arms")
	var isolated := center.road_visual.get_child(0) as MeshInstance3D
	check(isolated.mesh.get_aabb().size.x > isolated.mesh.get_aabb().size.z, "isolated road is elongated rather than circular")
	center.position.y += 0.3
	center.refresh_connections()
	check(is_equal_approx(center.road_visual.global_position.y, work.height()), "old road height offsets cannot break surface alignment")
	check(save.save_game() and save.load_game(), "connected roads save and reload")
	await process_frame
	var restored := grid.get_building(origin) as MudRoad
	restored.refresh_connections()
	check(restored.connection_mask == 0, "reloaded road recomputes connections")
	main.queue_free()
	await process_frame
	print("ROAD CONNECTIONS RESULT: %s failures" % failures)
	quit(1 if failures else 0)
