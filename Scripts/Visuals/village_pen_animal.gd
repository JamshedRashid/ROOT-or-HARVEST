extends "res://Scripts/Buildings/village_expansion_visual.gd"
@export var species := "sheep"
static var animal_meshes: Dictionary = {}
func _ready() -> void:
 set_process(false)
 if animal_meshes.has(species):
  var model := MeshInstance3D.new()
  model.mesh=animal_meshes[species]
  add_child(model)
  return
 animal(Vector3.ZERO,species)
 animal_meshes[species]=merge_static()
