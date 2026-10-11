extends Node
class_name StorageAlerts

var inventory: Node
var markers: Dictionary = {}
var clock := 0.0
var scan := 0.0

func _process(delta: float) -> void:
	clock += delta
	scan -= delta
	if scan <= 0:
		scan = 0.3
		for node: Node in inventory.get_parent().get_children():
			if not node is Building or node.is_queued_for_deletion(): continue
			var data: BuildingData = node.building_data
			if data.storage_slots <= 0: continue
			if not markers.has(node):
				var sign := Label3D.new()
				sign.text = "!"
				sign.font_size = 110
				sign.pixel_size = 0.014
				sign.modulate = Color("f4c84c")
				sign.outline_modulate = Color("694329")
				sign.outline_size = 16
				sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				node.add_child(sign)
				markers[node] = sign
			var full: bool = inventory.storage_used(data.storage_category) + inventory.storage_reserved(data.storage_category) >= inventory.storage_capacity(data.storage_category)
			markers[node].visible = node.placement_confirmed and node.road_access_active() and full
	for node: Variant in markers.keys():
		if not is_instance_valid(node):
			markers.erase(node)
			continue
		var sign: Label3D = markers[node]
		sign.position = Vector3(sin(clock * 3) * 0.16, maxf(4.0, node.building_data.preview_size.y + 1.5) + sin(clock * 4) * 0.2, 0)
