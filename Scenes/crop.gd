extends Building
class_name Crop


@onready var stage_1: Node3D = $Stage1
@onready var stage_2: Node3D = $Stage2
@onready var stage_3: Node3D = $Stage3
@onready var stage_4: Node3D = $Stage4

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



	update_visual()

	print(
		"Crop created. Growth time: ",
		crop_data.growth_time,
		" seconds. Growth speed: ",
		growth_speed
	)


func _process(delta: float) -> void:
	if is_finished:
		return

	if crop_data == null:
		return

	if crop_data.growth_time <= 0.0:
		push_error("Crop growth time must be greater than 0.")
		return

	growth_progress += (
		delta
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
	if not is_finished:
		print("Crop is not ready yet.")
		return false

	growth_progress = 0.0
	is_finished = false



	update_visual()

	print("Crop harvested!")

	return true

func get_crop_data() -> CropData:
	return crop_data
	
func update_visual() -> void:
	stage_1.visible = growth_progress < 0.33

	stage_2.visible = (
		growth_progress >= 0.33
		and growth_progress < 0.66
	)

	stage_3.visible = (
		growth_progress >= 0.66
		and growth_progress < 1.0
	)

	stage_4.visible = growth_progress >= 1.0
