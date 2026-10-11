extends Resource
class_name BuildingData

enum InfluenceType {
	NONE,
	WATER,
	SHADE
}

@export var road_required: bool = true
@export var is_road: bool = false
@export var drinking_water_source: bool = false
@export var needs_drinking_water: bool = false
@export var recipes: Array[RecipeData] = []
@export var recipe_inputs: Dictionary = {}
@export var recipe_output: String = ""
@export var recipe_quantity: int = 1
@export var production_seconds: float = 20.0

@export var construction_seconds: float = 8.0
@export var resource_costs: Dictionary = {}
@export var worker_role: String = ""

@export var description: String = ""
@export_enum("Workers", "Fields", "Livestock", "Production", "Trees", "Storage", "Landscape") var menu_category := "Landscape"
@export_enum("none", "crops", "dairy", "wood") var storage_category := "none"
@export var storage_slots := 0
@export var visual_scene: PackedScene
@export var icon: Texture2D

@export var display_name: String = "Building"
@export var building_type: String = "building"
@export var build_cost: int = 0
@export var footprint: Vector2i = Vector2i.ONE
@export var building_scene: PackedScene

@export var preview_size: Vector3 = Vector3(3.0, 1.0, 3.0)
@export var preview_color: Color = Color.WHITE

@export var influence_type: InfluenceType = InfluenceType.NONE
@export var influence_multipliers: Array[float] = []
@export_enum("none", "small", "tall") var shade_size := "none"

func shade_multipliers() -> Array[float]:
	if shade_size == "small":
		var small: Array[float] = [0.75, 0.9]
		return small
	if shade_size == "tall":
		var tall: Array[float] = [0.5, 0.75, 0.9]
		return tall
	if influence_type == InfluenceType.SHADE: return influence_multipliers
	var empty: Array[float] = []
	return empty
