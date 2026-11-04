extends Building
class_name BuilderYard
func _ready() -> void:
	preload("res://Scripts/Visuals/modular_village_buildings.gd").workshop(self)
