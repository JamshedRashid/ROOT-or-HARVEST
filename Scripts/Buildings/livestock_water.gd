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
	return is_instance_valid(source) and not source.is_queued_for_deletion() and source.is_operational() and source.building_data != null and source.building_data.drinking_water_source

static func remaining_requirement(animal: Building) -> int:
	if not animal.building_data.needs_drinking_water: return 0
	var profile := animal.building_data.environment_profile
	var required := maxf(1.0,profile.required_water) if profile != null else 1.0
	var placement := animal.get_parent().get_node("BuildingPlacement") as VillagePlacement
	var passive: float = placement.crop_influence.proximity.sample(animal.grid_position,animal).drinking_water
	return maxi(0,ceili(required-passive))

static func supplied(animal: Building) -> bool:
	return animal.drinking_water >= remaining_requirement(animal)

static func needs_delivery(animal: Building) -> bool:
	if not is_instance_valid(animal) or animal.is_queued_for_deletion() or not animal.is_operational() or not animal.road_access_active(): return false
	if not animal.building_data.needs_drinking_water or supplied(animal): return false
	if animal is MilkCow: return not animal.milk_ready
	return animal is ProductionBuilding and animal.enabled

static func consume(animal: Building) -> void:
	if not animal.building_data.needs_drinking_water: return
	animal.drinking_water = maxi(0,animal.drinking_water-remaining_requirement(animal))

static func status(animal: Building) -> String:
	if adjacent_well(animal) != null: return "Drinking water · Adjacent well"
	if animal.drinking_water > 0: return "Drinking water · Delivered bucket"
	return "Needs drinking water · Build a nearby well or send a dairy keeper"
