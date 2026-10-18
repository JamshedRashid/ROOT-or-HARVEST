extends Building
class_name Crop


@onready var stage_1: Node3D = $Stage1
@onready var stage_2: Node3D = $Stage2
@onready var stage_3: Node3D = $Stage3
@onready var stage_4: Node3D = $Stage4

var shown_stage: int = -1
var stage_tween: Tween
var cut_progress: float = 0.0
var crop_data: CropData

var growth_progress: float = 0.0
var growth_speed: float = 1.0
var is_finished: bool = false



func _ready() -> void:
	add_to_group("crops")

	if building_data is CropData:
		crop_data = building_data as CropData
	else:
		push_error("Crop needs a CropData resource.")
		return



	build_voxel_stages()
	update_visual()

	print(
		"Crop created. Growth time: ",
		crop_data.growth_time,
		" seconds. Growth speed: ",
		growth_speed
	)


func _process(delta: float) -> void:
	if not placement_confirmed or is_finished or environment_paused:
		return

	if crop_data == null:
		return

	if crop_data.growth_time <= 0.0:
		push_error("Crop growth time must be greater than 0.")
		return

	var rain_bonus: float = 1.0
	var atmosphere: Node3D = get_parent().get_node_or_null("WorldAtmosphere")
	if atmosphere != null and get_parent().get_node("SaveManager").authoritative: rain_bonus += 0.1 * atmosphere.rain
	growth_progress += (
		delta * rain_bonus
		* growth_speed
		/ crop_data.growth_time
	)

	growth_progress = minf(growth_progress, 1.0)

	update_visual()

	if growth_progress >= 1.0:
		finish_growing()


func set_growth_speed(new_speed: float) -> void:
	if new_speed <= 0.0:
		push_warning("Growth speed must be greater than 0.")
		return

	growth_speed = new_speed

	print(
		"Crop growth speed updated to: ",
		growth_speed
	)


func finish_growing() -> void:
	is_finished = true
	growth_progress = 1.0



	update_visual()

	print("Crop is fully grown!")


func try_harvest() -> bool:
	if not placement_confirmed or not is_finished:
		print("Crop is not ready yet.")
		return false

	growth_progress = 0.0
	is_finished = false



	update_visual()

	print("Crop harvested!")

	return true

func get_crop_data() -> CropData:
	return crop_data
	
func build_voxel_stages() -> void:
	var profile := crop_data.visual_profile if crop_data.visual_profile != null else CropVisualProfile.new()
	CropVisuals.build([stage_1, stage_2, stage_3, stage_4], profile)

func update_visual() -> void:
	var index := 0 if growth_progress < 0.33 else 1 if growth_progress < 0.66 else 2 if growth_progress < 1.0 else 3
	if index == shown_stage: return
	if stage_tween != null and stage_tween.is_valid(): stage_tween.kill()
	var stages: Array[Node3D] = [stage_1, stage_2, stage_3, stage_4]
	for i: int in range(stages.size()):
		stages[i].visible = i == index
	if index != shown_stage:
		shown_stage = index
		stages[index].scale.y = 0.75
		stage_tween = create_tween()
		stage_tween.tween_property(stages[index], "scale:y", 1.0, 0.4).set_trans(Tween.TRANS_SINE)

func show_cut_progress(progress: float) -> void:
	cut_progress = clampf(progress, 0, 1)
	stage_4.scale.y = maxf(0.25, 1.0 - cut_progress * 0.75)

func reset_cut_visual() -> void:
	cut_progress = 0
	stage_4.scale.y = 1.0
