extends Node3D
## Cosmetic only: independent of production mode and network authority.
@export var blade_speed := 0.65
var blades: Node3D

func _ready() -> void:
	preload("res://Scripts/Buildings/building_style_visual.gd").new().configure(self,"windmill")
	blades = find_child("building_windmill_top_fan_blue",true,false) as Node3D
	assert(blades != null,"KayKit windmill must contain its separate fan mesh")

func _process(delta: float) -> void:
	if is_instance_valid(blades): blades.rotation.z = fposmod(blades.rotation.z + blade_speed * delta,TAU)
