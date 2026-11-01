extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-day-night-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	var clock: DayNightCycle = main.get_node("DayNightCycle")
	clock.enabled = true
	var tall := add("large_building", Vector2i(16, 16))
	tall.building_data = tall.building_data.duplicate()
	tall.building_data.shade_size = "tall"
	var west := add("crop", Vector2i(15, 16)) as Crop
	var east := add("crop", Vector2i(17, 16)) as Crop
	clock.day_fraction = 0.08
	clock.apply_lighting()
	placement.update_all_crop_speeds()
	check(west.growth_speed < east.growth_speed and clock.sun.shadow_enabled, "morning sun shades west side, leaving east side sunny")
	var morning_basis: Basis = clock.sun.basis
	west.growth_progress = 0.3
	clock.day_fraction = 0.42
	clock.apply_lighting()
	placement.update_all_crop_speeds()
	check(east.growth_speed < west.growth_speed and not clock.sun.basis.is_equal_approx(morning_basis), "evening sun reverses visible shadow direction and crop shade")
	check(west.growth_progress == 0.3, "moving shade changes speed without resetting growth")
	check(clock.sun.light_color.r > clock.sun.light_color.b, "evening sun is warm orange")
	clock.day_fraction = 0.75
	clock.apply_lighting()
	placement.update_all_crop_speeds()
	check(not clock.sun.shadow_enabled and clock.environment.ambient_light_energy >= 0.1 and clock.environment.ambient_light_energy < 0.2, "night removes sunlight shadows with darker readable ambient lighting")
	check(west.growth_speed > 0 and east.growth_speed > 0, "crops keep growing at night")
	placement.inspected_building = west
	placement.inspected_cell = west.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	check(ui.inspector.shade_value.text.contains("Night"), "night crop card describes night rather than clear sunlight")
	west._process(1)
	check(west.growth_progress > 0.3, "night crop production actually advances")
	clock.day_fraction = 0.08
	clock.apply_lighting()
	var small := add("dairy_store", Vector2i(22, 16))
	small.building_data = small.building_data.duplicate()
	small.building_data.shade_size = "small"
	var far_west := Vector2i(19, 16)
	check(clock.shade_multiplier(far_west, small, small.building_data.shade_multipliers()) == 1 and clock.shade_multiplier(Vector2i(13, 16), tall, tall.building_data.shade_multipliers()) < 1, "tall buildings cast longer shadows than small buildings")
	clock.day_fraction = 0.99
	clock.day = 3
	clock._process(72)
	check(clock.day == 4 and is_equal_approx(clock.day_fraction, 0.01), "one-hour cycle wraps smoothly into next day")
	clock.day_fraction = 0.42
	check(save.save_game(), "time of day saves")
	await reload()
	clock.enabled = true
	check(is_equal_approx(clock.day_fraction, 0.42) and clock.day == 4, "save and reload preserve cycle phase and day")
	clock.day_fraction = 0.15
	var before := clock.day_fraction
	paused = true
	await process_frame
	await process_frame
	check(clock.day_fraction == before, "solo pause stops day/night progression")
	paused = false
	clock.restore({"fraction": 0.42, "day": 9, "seconds": 600})
	check(clock.cycle_seconds == 3600 and clock.day_fraction == 0.42 and clock.day == 9, "existing short cycles become slower without resetting time or day")
	clock.restore({})
	check(clock.day_fraction == 0.25 and clock.day == 1, "old saves begin at daylight without altering buildings or resources")
	print("DAY NIGHT RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
