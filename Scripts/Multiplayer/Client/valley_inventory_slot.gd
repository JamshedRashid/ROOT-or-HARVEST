extends Button
var interface: Node
var slot_index := 0

func _get_drag_data(_at: Vector2) -> Variant:
	var preview := Label.new()
	preview.text = tooltip_text
	preview.add_theme_font_override("font", preload("res://Assets/Fonts/FriendsValley/PressStart2P-Regular.ttf"))
	set_drag_preview(preview)
	return {"source": interface.get_instance_id(), "slot": slot_index}

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("source", 0) == interface.get_instance_id() and data.has("slot")

func _drop_data(_at: Vector2, data: Variant) -> void:
	interface.swap_slots.call_deferred(int(data.slot), slot_index)
