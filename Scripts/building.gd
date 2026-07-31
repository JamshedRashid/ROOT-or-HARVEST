extends Node3D
class_name Building

@export var building_data: BuildingData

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
