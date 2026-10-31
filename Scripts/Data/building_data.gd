extends Resource
class_name BuildingData

enum InfluenceType {
	NONE,
	WATER,
	SHADE
}

@export var walkable_ground_cover := false
@export var road_required: bool = true
@export var is_road: bool = false
@export var drinking_water_source: bool = false:
	set(value):
		drinking_water_source=value
		emit_changed()
@export var needs_drinking_water: bool = false:
	set(value):
		needs_drinking_water=value
		emit_changed()
@export var recipes: Array[RecipeData] = []
@export var recipe_inputs: Dictionary = {}
@export var recipe_output: String = ""
@export var recipe_quantity: int = 1
@export var production_seconds: float = 20.0

@export var construction_seconds: float = 8.0
@export var resource_costs: Dictionary = {}
@export var worker_role: String = ""

@export var description: String = ""
@export_enum("Workers", "Fields", "Livestock", "Production", "Trees", "Storage", "Landscape", "Decoration") var menu_category := "Landscape"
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

@export var influence_type: InfluenceType = InfluenceType.NONE:
	set(value):
		influence_type=value
		emit_changed()
@export var influence_multipliers: Array[float] = []:
	set(value):
		influence_multipliers=value
		emit_changed()
@export_enum("none", "small", "tall") var shade_size := "none":
	set(value):
		shade_size=value
		emit_changed()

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

@export var proximity_profile: ProximityProfile:
	set(value):
		proximity_profile=value
		emit_changed()
@export var environment_profile: EnvironmentProfile:
	set(value):
		environment_profile=value
		emit_changed()
@export_enum("auto", "very_low", "low", "medium", "tall", "very_tall") var height_class := "auto":
	set(value):
		height_class=value
		emit_changed()
@export var shade_radius := -1:
	set(value):
		shade_radius=value
		emit_changed()
@export var shade_strength := -1.0:
	set(value):
		shade_strength=value
		emit_changed()
@export var wind_blocking_radius := -1:
	set(value):
		wind_blocking_radius=value
		emit_changed()
@export var wind_blocking_strength := -1.0:
	set(value):
		wind_blocking_strength=value
		emit_changed()

func height_rings() -> int:
	if height_class=="auto": return shade_multipliers().size()
	return {"very_low":0,"low":1,"medium":2,"tall":3,"very_tall":4}.get(height_class,0)

func environmental_rings() -> Dictionary:
	var effects: Dictionary = proximity_profile.effect_rings.duplicate(true) if proximity_profile != null else {}
	var old := shade_multipliers()
	var radius := height_rings() if shade_radius<0 else clampi(shade_radius,0,32)
	if radius==0 and shade_radius>=0: effects.erase("shade")
	if (not effects.has("shade") or shade_radius>=0 or shade_strength>=0) and radius>0:
		var rings: Array[float] = []
		for i in range(radius):
			var strength: float = 1.0-old[i] if height_class=="auto" and shade_strength<0 and i<old.size() else ({"very_low":0.0,"low":0.1,"medium":0.25,"tall":0.5,"very_tall":0.5}.get(height_class,0.5) if shade_strength<0 else clampf(shade_strength,0,1))*float(radius-i)/radius
			rings.append(strength)
		effects["shade"]=rings
	var wind_radius := height_rings() if wind_blocking_radius<0 else clampi(wind_blocking_radius,0,32)
	if wind_radius==0 and wind_blocking_radius>=0: effects.erase("wind")
	if (not effects.has("wind") or wind_blocking_radius>=0 or wind_blocking_strength>=0) and wind_radius>0:
		var rings: Array[float] = []
		for i in range(wind_radius): rings.append((0.5 if wind_blocking_strength<0 else clampf(wind_blocking_strength,0,1))*float(wind_radius-i)/wind_radius)
		effects["wind"]=rings
	if drinking_water_source and not effects.has("drinking_water"): effects["drinking_water"]=[1.0]
	return effects

# Optional extensions default to existing behavior.
@export var worker_move_speed := 0.0
@export var worker_action_multiplier := 1.0
@export var worker_vehicle := ""
@export var required_service := ""
@export var required_worker_role := ""
@export var storage_allowed_items := PackedStringArray()

@export var renewable_output := false
## Footprint edge distance: 1 is adjacent, 2 permits a single empty cell.
@export var animal_supply_radius := -1
@export_range(0, 3) var animal_supply_limit := 3

# Optional harvest pickup by an existing home worker (e.g. ranch products).
@export var harvest_worker_role := ""
