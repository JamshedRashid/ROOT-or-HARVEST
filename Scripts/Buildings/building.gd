extends Node3D
class_name Building

@export var building_data: BuildingData

var placement_confirmed: bool = true
var legacy_road_exempt: bool = false
var drinking_water: int = 0

var grid_position: Vector2i = Vector2i.ZERO


func setup(
	new_grid_position: Vector2i,
	new_building_data: BuildingData
) -> void:
	grid_position = new_grid_position
	building_data = new_building_data

	if building_data == null:
		push_warning("No BuildingData assigned to " + name)
		return

	set_meta(
		"building_type",
		building_data.building_type
	)

	set_meta(
		"grid_position",
		grid_position
	)

	print(
		building_data.display_name,
		" setup at ",
		grid_position
	)


func get_building_type() -> String:
	if building_data == null:
		return "unknown"

	return building_data.building_type


func interact() -> void:
	if building_data == null:
		return

	print("Interacted with: ", building_data.display_name)


func remove_from_game() -> void:
	queue_free()

func road_access_active() -> bool:
	if building_data == null or not building_data.road_required or legacy_road_exempt:
		return true
	var grid: GridManager = get_parent().get_node_or_null("GridManager") if is_inside_tree() else null
	return grid != null and grid.has_adjacent_road(grid_position, building_data.footprint, true)

func road_status() -> String:
	if not building_data.road_required:
		return ""
	if legacy_road_exempt:
		return "Existing building: road optional (legacy)"
	return "Road connected" if road_access_active() else "Needs a road beside its footprint"
