extends "res://Tests/solo_mobile_placement_integration.gd"

func run() -> void:
	var world: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
	var save: Node = world.get_node("SaveManager")
	save.save_path = "user://tidal-mill-test.json"
	root.add_child(world)
	await process_frame
	await process_frame
	var grid: GridManager = world.get_node("GridManager")
	var work: FarmWork = world.get_node("FarmWork")
	var shore := Vector2i(grid.grid_dimensions.x - 1, 3)
	check(not work.placement_problem(shore - Vector2i(1, 0), Vector2i.ONE, "tidal_mill").is_empty(), "Inland placement rejected")
	check(work.placement_problem(shore, Vector2i.ONE, "tidal_mill").is_empty(), "Shore placement accepted")
	var mill: Building = save.create_building(save.get_building_data("tidal_mill"), shore, {})
	var backpack := {}
	mill._process(9.5)
	check(mill.stored_energy == 0, "No Energy before ten seconds")
	mill._process(0.5)
	check(mill.stored_energy == 1, "One Energy generated in ten seconds")
	mill.stored_energy = 999
	mill._process(20.0)
	check(mill.stored_energy == 1000, "Production stops at 1,000")
	var state: Dictionary = save.capture_state()
	check(state.buildings.any(func(entry: Dictionary): return entry.get("stored_energy", 0) == 1000), "Mill stock saved")
	mill.collect(backpack)
	mill.collect(backpack)
	check(backpack.get("energy", 0) == 1000 and mill.stored_energy == 0, "Collect once into backpack")
	mill._process(10.0)
	check(mill.stored_energy == 1, "Production resumes")
	mill.replica = true
	mill._process(10.0)
	check(mill.stored_energy == 1, "Replica never generates Energy")
	quit(failures)
