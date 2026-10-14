extends RefCounted
class_name CropInfluence
var ctx: VillagePlacement
var proximity: ProximitySystem
func _init(context: VillagePlacement) -> void:
 ctx=context
 proximity=ProximitySystem.new(context)
func update_all_crop_speeds() -> void: proximity.refresh_all()
func refresh_sun() -> void: proximity.refresh_sun()
func calculate_crop_growth_speed(cell: Vector2i) -> float:
 var target := ctx.grid_manager.get_building(cell) as Building
 var data: BuildingData=target.building_data if target!=null else CropData.new()
 if target==null: data.environment_profile=load("res://Content/Environment/legacy_crop_environment.tres")
 return proximity.evaluate(cell,data,data.growth_time if data is CropData else 1.0,target).efficiency
func get_distance_to_building(cell: Vector2i,building: Node3D) -> int:
 var positions: Array[Vector2i] = [cell]
 return proximity.distance_between(positions,proximity.cells(building))
func get_nearest_influence_multiplier(cell: Vector2i,type: BuildingData.InfluenceType) -> float:
 var target := ctx.grid_manager.get_building(cell) as Building
 var values := proximity.sample(cell,target)
 return values.legacy_water if type==BuildingData.InfluenceType.WATER else values.legacy_shade
