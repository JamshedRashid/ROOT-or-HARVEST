extends StorageBuilding
func _ready() -> void:
 if building_data.visual_scene!=null: add_child(building_data.visual_scene.instantiate())
 make_storage_label()
