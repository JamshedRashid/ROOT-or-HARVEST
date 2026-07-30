extends Node

var occupied_positions: Dictionary = {}


func is_position_occupied(grid_position: Vector2i) -> bool:
	return occupied_positions.has(grid_position)


func get_building(grid_position: Vector2i) -> Node3D:
	return occupied_positions.get(grid_position)


func add_building(
	grid_position: Vector2i,
	building: Node3D
) -> void:
	occupied_positions[grid_position] = building


func remove_building(grid_position: Vector2i) -> Node3D:
	if not occupied_positions.has(grid_position):
		return null

	var building: Node3D = occupied_positions[grid_position]

	occupied_positions.erase(grid_position)

	return building


func get_all_positions() -> Array:
	return occupied_positions.keys()
