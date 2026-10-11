extends PanelContainer
class_name CropPlacementEffects

var ui: VillageUI
var title: Label
var water: Label
var shade: Label
var time: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", ui.style(Color("e4e6c9"), 16, ui.GREEN))
	var body := VBoxContainer.new()
	body.add_child(ui.label("", 12))
	add_child(body)
	title = ui.label("Placement effects", 16, ui.GREEN)
	body.add_child(title)
	water = icon_row(body, "res://Assets/Icons/water_drop.svg")
	shade = icon_row(body, "res://Assets/Icons/banyan_shade.svg")
	time = ui.label("", 13, ui.INK)
	body.add_child(time)
	for child: Node in find_children("*", "Control", true, false): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func icon_row(body: Control, path: String) -> Label:
	var row := HBoxContainer.new()
	body.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load(path)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var text := ui.label("", 14)
	row.add_child(text)
	return text

func _process(_delta: float) -> void:
	var placement: VillagePlacement = ui.placement
	visible = placement.placement_mode_active and placement.selected_building_data is CropData and placement.mouse_is_on_ground and not ui.overlay.visible and not placement.removal_mode
	if not visible: return
	var cell := placement.current_grid_position
	var water_level: float = placement.get_nearest_influence_multiplier(cell, BuildingData.InfluenceType.WATER)
	var shade_level: float = placement.get_nearest_influence_multiplier(cell, BuildingData.InfluenceType.SHADE)
	var crop: CropData = placement.selected_building_data
	title.text = crop.display_name + " · $%s" % crop.build_cost
	water.text = "Water · %.2f×" % water_level
	shade.text = "Shade · %s%%" % roundi((1 - shade_level) * 100)
	shade.add_theme_color_override("font_color", BuildingEffects.shade_color(shade_level))
	time.text = "Growth · " + BuildingEffects.timer(crop.growth_time / (water_level * shade_level))
	var viewport_size := get_viewport().get_visible_rect().size
	var camera: Camera3D = ui.get_parent().get_node("CameraPivot/MainCamera")
	var point := camera.unproject_position(placement.current_world_position)
	reset_size()
	position = Vector2(clampf(point.x + 20, 16, viewport_size.x - size.x - 16), clampf(point.y - size.y - 20, 90, ui.footer.position.y - size.y - 12))
