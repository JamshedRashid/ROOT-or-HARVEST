extends Node
class_name DayNightCycle

const DEFAULT_CYCLE_SECONDS := 3600.0
const TIMING_VERSION := 2
@export var cycle_seconds: float = DEFAULT_CYCLE_SECONDS
@export var enabled: bool = true
var day_fraction: float = 0.25
var day: int = 1
var shadows_allowed: bool = true
var refresh_remaining := 0.0
var sun: DirectionalLight3D
var environment: Environment

func _ready() -> void:
	sun = get_parent().get_node("SunLight")
	var holder: WorldEnvironment = get_parent().get_node("VillageLight")
	# Each solo town/server room owns its lighting resource.
	holder.environment = holder.environment.duplicate(true)
	environment = holder.environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_sky_contribution = 0.0
	sun.directional_shadow_max_distance = 180.0
	sun.directional_shadow_blend_splits = true
	apply_lighting()

func sun_direction() -> Vector3:
	var angle := day_fraction * TAU
	return Vector3(cos(angle), sin(angle), sin(angle) * 0.25).normalized()

func sunlight() -> float:
	return maxf(0, sin(day_fraction * TAU))

func apply_lighting() -> void:
	if sun == null or environment == null: return
	var brightness := smoothstep(0.0, 0.3, sunlight())
	var noon := smoothstep(0.1, 0.8, sunlight())
	var warm := Color("ffad65").lerp(Color("fff6dd"), noon)
	var direction := sun_direction()
	var above := direction if direction.y > 0.01 else Vector3(-direction.x, maxf(0.3, -direction.y), -direction.z).normalized()
	sun.look_at_from_position(above * 100, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("95b5df").lerp(warm, brightness)
	sun.light_energy = lerpf(0.035, 1.0, brightness)
	sun.shadow_enabled = sunlight() > 0.04 and shadows_allowed
	environment.ambient_light_color = Color("899bb8").lerp(Color("dfaa7c").lerp(Color("c7d6ba"), noon), brightness)
	environment.ambient_light_energy = lerpf(0.11, 0.65, brightness)
	environment.background_color = Color("263c61").lerp(Color("d5a078").lerp(Color("c7d6ba"), noon), brightness)

func _process(delta: float) -> void:
	if not enabled: return
	var save: Node = get_parent().get_node("SaveManager")
	if save.loading: return
	var elapsed := day_fraction + delta / maxf(30.0, cycle_seconds)
	day += int(floor(elapsed))
	day_fraction = fposmod(elapsed, 1.0)
	apply_lighting()
	refresh_remaining -= delta
	if refresh_remaining <= 0:
		refresh_remaining = 0.5
		get_parent().get_node("BuildingPlacement").crop_influence.refresh_sun()

func shade_multiplier(cell: Vector2i, building: Building, profile: Array[float]) -> float:
	if profile.is_empty() or sunlight() <= 0.04: return 1.0
	var direction := sun_direction()
	var horizontal := Vector2(-direction.x, -direction.z)
	var height := 1.5 if building.building_data.shade_size == "tall" else 0.75
	var reach := clampf(height * horizontal.length() / maxf(0.08, direction.y), 0.3, profile.size() * 2.0)
	if horizontal.length_squared() < 0.001: return 1.0
	horizontal = horizontal.normalized()
	var result := 1.0
	var grid: GridManager = get_parent().get_node("GridManager")
	for occupied: Vector2i in grid.get_footprint_cells(building.grid_position, building.building_data.footprint):
		var offset := Vector2(cell - occupied)
		var along := offset.dot(horizontal)
		var across := absf(offset.cross(horizontal))
		if along <= 0 or along > reach + 0.45 or across > 0.65: continue
		var index := clampi(int(floor(along * profile.size() / maxf(1.0, reach))) - 1, 0, profile.size() - 1)
		result = minf(result, profile[index])
	return result

func save_state() -> Dictionary:
	return {"fraction": day_fraction, "day": day, "seconds": cycle_seconds, "timing_version": TIMING_VERSION}

func restore(data: Dictionary) -> void:
	var fraction := float(data.get("fraction", 0.25))
	day_fraction = fposmod(fraction, 1.0) if is_finite(fraction) else 0.25
	day = maxi(1, int(data.get("day", 1)))
	cycle_seconds = clampf(float(data.get("seconds", DEFAULT_CYCLE_SECONDS)), 30, 7200) if int(data.get("timing_version", 1)) >= TIMING_VERSION else DEFAULT_CYCLE_SECONDS
	apply_lighting()
