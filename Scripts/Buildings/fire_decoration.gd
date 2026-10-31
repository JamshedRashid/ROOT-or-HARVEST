extends Building
## Purchaseable decorative prop. The shared building systems own placement/saves.
func _ready() -> void:
 if building_data.visual_scene != null: add_child(building_data.visual_scene.instantiate())
