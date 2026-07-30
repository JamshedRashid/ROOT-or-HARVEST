extends Building
class_name Crop


@onready var crop_mesh: MeshInstance3D = $Mesh

var crop_data: CropData

var growth_progress: float = 0.0
var growth_speed: float = 1.0
var is_finished: bool = false

var crop_material: StandardMaterial3D


func _ready() -> void:
	add_to_group("crops")

	if building_data is CropData:
		crop_data = building_data as CropData
	else:
		push_error("Crop needs a CropData resource.")
		return

	crop_material = StandardMaterial3D.new()
	crop_material.albedo_color = Color(0.2, 0.8, 0.2)

	crop_mesh.material_override = crop_material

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

	crop_material.albedo_color = Color(
		0.8,
		0.9,
		0.1
	)

	update_visual()

	print("Crop is fully grown!")


func try_harvest() -> bool:
	if not is_finished:
		print("Crop is not ready yet.")
		return false

	growth_progress = 0.0
	is_finished = false

	crop_material.albedo_color = Color(
		0.2,
		0.8,
		0.2
	)

	update_visual()

	print("Crop harvested!")

	return true

func get_crop_data() -> CropData:
	return crop_data
	
func update_visual() -> void:
	if crop_mesh == null:
		return

	var height_scale: float = lerpf(
		0.2,
		1.0,
		growth_progress
	)

	crop_mesh.scale = Vector3(
		1.0,
		height_scale,
		1.0
	)

	crop_mesh.position.y = 0.3 * height_scale
