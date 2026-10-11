extends RefCounted
class_name LivestockWater

static func adjacent_well(animal: Building) -> Building:
	if not animal.is_inside_tree(): return null
	var grid := animal.get_parent().get_node_or_null("GridManager") as GridManager
	if grid == null: return null
	for cell in grid.get_footprint_cells(animal.grid_position, animal.building_data.footprint):
		for step in FarmWork.STEPS:
			var source := grid.get_building(cell + step) as Building
			if valid_well(source): return source
	return null

static func valid_well(source: Building) -> bool:
	return is_instance_valid(source) and not source.is_queued_for_deletion() and source.placement_confirmed and source.building_data != null and source.building_data.drinking_water_source

static func supplied(animal: Building) -> bool:
	return not animal.building_data.needs_drinking_water or animal.drinking_water > 0 or adjacent_well(animal) != null

static func needs_delivery(animal: Building) -> bool:
	if not is_instance_valid(animal) or animal.is_queued_for_deletion() or not animal.placement_confirmed or not animal.road_access_active(): return false
	if not animal.building_data.needs_drinking_water or supplied(animal): return false
	if animal is MilkCow: return not animal.milk_ready
	return animal is ProductionBuilding and animal.enabled

static func consume(animal: Building) -> void:
	if not animal.building_data.needs_drinking_water: return
	if adjacent_well(animal) == null: animal.drinking_water = maxi(0, animal.drinking_water - 1)

static func status(animal: Building) -> String:
	if adjacent_well(animal) != null: return "Drinking water · Adjacent well"
	if animal.drinking_water > 0: return "Drinking water · Delivered bucket"
	return "Needs drinking water · Build a nearby well or send a dairy keeper"
