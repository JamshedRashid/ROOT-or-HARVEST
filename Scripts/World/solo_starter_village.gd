extends RefCounted
class_name SoloStarterVillage
const PLAYTEST_STARTING_COINS := 70000

# Only used when creating a fresh solo save; loading a town never repopulates it.
static func populate(save: Node) -> void:
	save.opening_guide = {"version": 2, "step": 0}
	save.inventory.money = PLAYTEST_STARTING_COINS
	save.inventory.money_changed.emit(save.inventory.money)
	for entry: Array in [["farmer_home", Vector2i(6, 9)], ["large_building", Vector2i(9, 9)], ["woodshed", Vector2i(11, 9)], ["drinking_well", Vector2i(5, 7)], ["crop", Vector2i(6, 7)], ["crop", Vector2i(7, 7)], ["crop", Vector2i(8, 7)]]:
		save.create_building(save.get_building_data(entry[0]), entry[1], {})
	for x: int in range(5, 13):
		save.create_building(save.get_building_data("mud-road"), Vector2i(x, 10), {})
	for cell: Vector2i in [Vector2i(8, 5), Vector2i(19, 8), Vector2i(23, 23)]:
		save.create_building(save.get_building_data("pond"), cell, {})
	var random := RandomNumberGenerator.new()
	random.randomize()
	# One tree per broad patch spreads natural resources without crowding the farm.
	for x: int in range(3, 30, 5):
		for y: int in range(3, 30, 6):
			if x < 14 and y < 14: continue
			var cell := Vector2i(x + random.randi_range(-1, 1), y + random.randi_range(-1, 1))
			if not save.grid_manager.can_place_footprint(cell): continue
			save.create_building(save.get_building_data("rain_tree"), cell, {"visual_size": random.randf_range(0.7, 1.15)})
