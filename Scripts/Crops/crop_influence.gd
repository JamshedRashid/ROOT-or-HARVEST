extends RefCounted
class_name CropInfluence

# Focused implementation; the scene node retains the public API and state.
var ctx: VillagePlacement

func _init(context: VillagePlacement) -> void:
	ctx = context

func update_all_crop_speeds() -> void:
	for crop_position: Vector2i in ctx.crops.keys():
		var crop: Crop = ctx.crops[crop_position] as Crop

		if crop == null:
			continue

		var new_speed: float = (
			ctx.calculate_crop_growth_speed(
				crop_position
			)
		)

		if not is_equal_approx(crop.growth_speed, new_speed): crop.set_growth_speed(new_speed)

func calculate_crop_growth_speed(
	crop_position: Vector2i
) -> float:
	var growth_speed: float = 1.0

	var water_multiplier: float = (
		ctx.get_nearest_influence_multiplier(
			crop_position,
			BuildingData.InfluenceType.WATER
		)
	)

	var shade_multiplier: float = (
		ctx.get_nearest_influence_multiplier(
			crop_position,
			BuildingData.InfluenceType.SHADE
		)
	)

	growth_speed *= water_multiplier
	growth_speed *= shade_multiplier

	return growth_speed

func get_distance_to_building(
	start_position: Vector2i,
	wanted_building: Node3D
) -> int:
	var nearest_distance: int = 999

	for occupied_position: Vector2i in (
		ctx.grid_manager.get_all_positions()
	):
		var building: Node3D = ctx.grid_manager.get_building(
			occupied_position
		)

		if building != wanted_building:
			continue

		var distance: int = (
			abs(start_position.x - occupied_position.x)
			+ abs(start_position.y - occupied_position.y)
		)

		if distance < nearest_distance:
			nearest_distance = distance

	return nearest_distance

func get_nearest_influence_multiplier(
	crop_position: Vector2i,
	wanted_influence: BuildingData.InfluenceType
) -> float:
	var nearest_distance: int = 999
	var nearest_multiplier: float = 1.0
	var checked_buildings: Dictionary = {}

	for occupied_position: Vector2i in (
		ctx.grid_manager.get_all_positions()
	):
		var building: Node3D = ctx.grid_manager.get_building(
			occupied_position
		)

		if building == null:
			continue

		var building_id: int = building.get_instance_id()

		if checked_buildings.has(building_id):
			continue

		checked_buildings[building_id] = true

		var building_data: BuildingData = building.get_meta(
			"building_data",
			null
		) as BuildingData

		if building_data == null or not building.is_operational():
			continue

		var multipliers: Array[float] = building_data.shade_multipliers() if wanted_influence == BuildingData.InfluenceType.SHADE else building_data.influence_multipliers
		if wanted_influence != BuildingData.InfluenceType.SHADE and building_data.influence_type != wanted_influence:
			continue

		var clock := ctx.get_parent().get_node_or_null("DayNightCycle") as DayNightCycle
		if wanted_influence == BuildingData.InfluenceType.SHADE and clock != null and clock.enabled:
			nearest_multiplier = minf(nearest_multiplier, clock.shade_multiplier(crop_position, building, multipliers))
			continue

		var distance: int = ctx.get_distance_to_building(
			crop_position,
			building
		)

		# Array element 0 represents distance 1.
		var multiplier_index: int = distance - 1

		if multiplier_index < 0:
			continue

		if multiplier_index >= multipliers.size():
			continue

		if (wanted_influence == BuildingData.InfluenceType.SHADE and multipliers[multiplier_index] < nearest_multiplier) or (wanted_influence != BuildingData.InfluenceType.SHADE and distance < nearest_distance):
			nearest_distance = distance
			nearest_multiplier = (
				multipliers[
					multiplier_index
				]
			)

	return nearest_multiplier
	
# --------------------------------------------------
# MOUSE RAY
# --------------------------------------------------

