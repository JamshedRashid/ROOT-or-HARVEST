extends Node3D
func _ready() -> void:
 preload("res://Scripts/Buildings/building_style_visual.gd").new().configure(self,"well")
