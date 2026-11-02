extends Node3D
func _ready() -> void:
 var original=preload("res://Scripts/Buildings/village_expansion_visual.gd").new()
 original.kind="wind_pump"
 original.name="Model"
 add_child(original)
 preload("res://Scripts/Buildings/building_style_visual.gd").new().configure(self,"pump")
