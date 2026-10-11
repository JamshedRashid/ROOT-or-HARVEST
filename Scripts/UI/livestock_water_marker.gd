extends Sprite3D
class_name LivestockWaterMarker

func _ready() -> void:
	texture = preload("res://Assets/Icons/water_drop.svg")
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_size = 0.025
	position.y = 4.2
	no_depth_test = true

func _process(_delta: float) -> void:
	var animal := get_parent() as Building
	visible = LivestockWater.needs_delivery(animal)
