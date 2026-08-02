extends Resource
class_name BuildingData

enum InfluenceType {
	NONE,
	WATER,
	SHADE
}

@export var display_name: String = "Building"
@export var building_type: String = "building"
@export var build_cost: int = 0
@export var footprint: Vector2i = Vector2i.ONE
@export var building_scene: PackedScene

@export var preview_size: Vector3 = Vector3(3.0, 1.0, 3.0)
@export var preview_color: Color = Color.WHITE

@export var influence_type: InfluenceType = InfluenceType.NONE
@export var influence_multipliers: Array[float] = []
