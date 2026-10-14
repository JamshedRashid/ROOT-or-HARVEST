extends Building
class_name FishingPond
var fish_progress: float = 0.0
const FISH_INTERVAL := 45.0
func _ready() -> void:
 call_deferred("align_water")

func align_water() -> void:
 if not is_inside_tree() or is_queued_for_deletion(): return
 var work := get_parent().get_node_or_null("FarmWork") as FarmWork
 var ground: float = work.height() if work != null else 0.0
 # Align only the ground anchor; preserve all artist-authored child transforms.
 $PondVisuals.position.y = ground - global_position.y

func _process(delta: float) -> void:
 if not placement_confirmed or $"../SaveManager".loading or not $"../BuildingPlacement".session_buildings.is_empty(): return
 fish_progress = minf(FISH_INTERVAL, fish_progress + environmental_delta(delta))
func fish_ready() -> bool:
 return fish_progress >= FISH_INTERVAL
func catch_fish() -> int:
 if not fish_ready(): return 0
 fish_progress = 0
 return 2
