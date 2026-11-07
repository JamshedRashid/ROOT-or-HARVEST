extends PanelContainer

var ui: Node
var title: Label
var status: Label
var environment_label: Label
var detail: Label
var progress: ProgressBar
var picture: TextureRect
var pulse := 0.0
var production_button: Button
var energy_button: Button
var road_label: Label
var recipe_picker: OptionButton
var sell_button: Button
var timer_label: Label
var water_value: Label
var shade_value: Label
var shade_bar: ProgressBar
var cast_label: Label
var labor_label: Label
var glass: ColorRect
var barn_management: VBoxContainer
var managed_barn: CowBarn

func effect_row(body: Control, icon_path: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load(icon_path)
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var text: Label = ui.label("", 14)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return text

func _ready() -> void:
	add_theme_stylebox_override("panel", ui.style(Color(0, 0, 0, 0), 24, Color(0, 0, 0, 0)))
	glass = ColorRect.new()
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.z_index = -1
	var material := ShaderMaterial.new()
	material.shader = preload("res://Assets/Shaders/selection_glass.gdshader")
	glass.material = material
	get_parent().add_child.call_deferred(glass)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	add_child(body)
	var row := HBoxContainer.new()
	body.add_child(row)
	picture = TextureRect.new()
	picture.custom_minimum_size = Vector2(60, 48)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	title = ui.label("Space", 18, ui.GREEN)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var close: Button = ui.button("×", func(): ui.placement.clear_selection(); refresh())
	close.custom_minimum_size = Vector2(42, 42)
	close.clip_text = false
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box: StyleBox = close.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 8
		box.content_margin_right = 8
		close.add_theme_stylebox_override(state, box)
	row.add_child(close)
	status = ui.label("", 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	progress = ProgressBar.new()
	progress.custom_minimum_size.y = 22
	progress.add_theme_stylebox_override("fill", ui.style(ui.GREEN, 5))
	progress.add_theme_stylebox_override("background", ui.style(Color("dfe3d3"), 5))
	body.add_child(progress)
	progress.show_percentage = false
	timer_label = ui.label("", 17, ui.GREEN)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress.add_child(timer_label)
	timer_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	water_value = effect_row(body, "res://Assets/Icons/water_drop.svg")
	shade_value = effect_row(body, "res://Assets/Icons/banyan_shade.svg")
	shade_bar = ProgressBar.new()
	shade_bar.custom_minimum_size.y = 10
	shade_bar.show_percentage = false
	body.add_child(shade_bar)
	cast_label = ui.label("", 13, ui.MUTED)
	cast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(cast_label)
	labor_label = effect_row(body, "res://Assets/Icons/coin.svg")
	environment_label = ui.label("", 14, ui.GREEN)
	environment_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(environment_label)
	detail = ui.label("", 13, ui.MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(detail)
	road_label = ui.label("", 13, ui.MUTED)
	road_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(road_label)
	production_button = ui.button("Pause production", func():
		var item: Building = ui.placement.inspected_building
		if is_instance_valid(item) and item is ProductionBuilding:
			item.set_enabled(not item.enabled)
			refresh())
	body.add_child(production_button)
	energy_button = ui.button("Collect Energy", func():
		var mill: Building = ui.placement.inspected_building
		if is_instance_valid(mill) and mill.get_building_type() == "tidal_mill":
			ui.notify(mill.collect(ui.inventory.resources)))
	body.add_child(energy_button)
	energy_button.hide()
	var torch_button: Button = ui.button("Pick up torch", func():
		var player: TownPlayer = ui.placement.get_parent().get_node("TownPlayer")
		player.pickup_torch(ui.placement.inspected_building)
		refresh())
	torch_button.name = "PickupTorch"
	body.add_child(torch_button)
	torch_button.hide()
	recipe_picker = OptionButton.new()
	recipe_picker.custom_minimum_size.y = 36
	recipe_picker.tooltip_text = "Applies to the next batch; current ingredients and progress are kept."
	recipe_picker.item_selected.connect(func(index: int):
		var item: Building = ui.placement.inspected_building
		if item is ProductionBuilding:
			item.choose_recipe(item.building_data.recipes[index].recipe_id)
			refresh())
	body.add_child(recipe_picker)
	sell_button = ui.button("Sell building", ui.sell_selected_building)
	sell_button.icon = load("res://Assets/Icons/coin.svg")
	body.add_child(sell_button)
	refresh()

func readings() -> Dictionary:
	var placement: Node = ui.placement
	if not placement.has_inspection: return {}
	var cell: Vector2i = placement.inspected_cell
	var water: float = placement.get_nearest_influence_multiplier(cell, BuildingData.InfluenceType.WATER)
	var shade: float = placement.get_nearest_influence_multiplier(cell, BuildingData.InfluenceType.SHADE)
	var data := {"title": "Empty space", "cell": cell, "water": water, "shade": shade, "speed": water * shade, "progress": -1.0, "status": "Available for building", "detail": "Pond and shade effects apply to crops."}
	var item: Building = placement.inspected_building
	if not is_instance_valid(item) or item.is_queued_for_deletion():
		return {}
	data["title"] = item.building_data.display_name
	data["type"] = item.get_building_type()
	if not item.placement_confirmed:
		data["status"] = "Pending placement"
		data["detail"] = "Confirm to activate; cancel refunds both costs."
	elif not item.construction.is_empty():
		data["status"] = "Under construction"
		data["detail"] = item.construction_status()
		var needed := 0.0
		var delivered := 0.0
		for id: String in item.construction.get("costs", item.building_data.resource_costs):
			needed += float(item.construction.get("costs", item.building_data.resource_costs)[id])
			delivered += float(item.construction.delivered.get(id, 0))
		data["progress"] = (75.0 * delivered / needed if needed > 0 else 75.0) + 25.0 * float(item.construction.elapsed) / float(item.construction.duration)
	elif item is ProductionBuilding:
		data["progress"] = float(item.batch.elapsed) / float(item.batch.duration) * 100 if not item.batch.is_empty() else 0.0
		data["status"] = item.production_status()
		data["detail"] = item.recipe_text() + "\nRemove cancels the current batch and returns its ingredients."
	elif item is Crop:
		data["progress"] = item.growth_progress * 100
		data["speed"] = item.growth_speed
		data["status"] = "Ready for farmer" if item.is_finished else "Growing"
		data["detail"] = "Harvest is delivered to matching storage before inventory credit." if item.is_finished else "%.2f× growth · %ss remaining" % [item.growth_speed, ceili((1 - item.growth_progress) * item.crop_data.growth_time / maxf(0.001,item.growth_speed))]
	elif item is MilkCow:
		data["progress"] = 100.0 if item.milk_ready else item.milk_progress / item.milk_interval * 100
		data["status"] = "Milk ready for dairy keeper" if item.milk_ready else "Waiting for animal feed" if not item.feed_exempt and not item.feed_reserved and item.feed_stock == 0 else "Producing milk"
		data["detail"] = "One batch waiting at pickup" if item.milk_ready else "%ss until milk · %s" % [ceili(item.milk_interval - item.milk_progress), "Traditional grazing" if item.feed_exempt else "1 animal feed per batch; dairy keeper delivers"]
		if not item.milk_ready and not LivestockWater.supplied(item): data["status"] = "Needs drinking water"
		data["detail"] += "\nFeed at shed: %s · Milk delivered to Storehouse" % item.feed_stock
		data["detail"] += "\n" + LivestockWater.status(item)
	elif item is WoodTree:
		data["progress"] = item.growth_progress * 100
		data["status"] = "Ready for woodcutter" if item.ready_for_wood() else "Regrowing"
		data["detail"] = "%s wood per harvest · %ss remaining" % [item.wood_yield, ceili((1 - item.growth_progress) * item.regrowth_time)]
	elif item is FishingPond:
		data["progress"] = item.fish_progress / FishingPond.FISH_INTERVAL * 100
		data["status"] = "Fish ready for fisherman" if item.fish_ready() else "Pond fish replenishing"
		data["detail"] = "2 fish per catch · Delivered to a Storehouse. Also waters nearby crops."
	elif item is BuilderYard:
		data["status"] = ui.get_parent().get_node("SoloServices").construction.message
		data["detail"] = "Builder carries up to 3 materials per trip, then builds the site. Village projects use the same builder."
	elif item is StorageBuilding:
		var inventory: Node = ui.inventory
		var kind: String = item.building_data.storage_category
		data["status"] = "Storage connected" if item.road_access_active() else "Storage needs road"
		data["detail"] = item.building_data.description + "\n%s slots in this store · Village %s: %s/%s · %s slots reserved for deliveries" % [item.building_data.storage_slots, inventory.storage_name(kind), inventory.storage_used(kind), inventory.storage_capacity(kind), inventory.storage_reserved(kind)]
		if item.get_building_type() == "large_building": data["detail"] += " · Nearby shade slows crops"
	elif item is FarmerHome:
		data["status"] = item.worker.state.capitalize() if is_instance_valid(item.worker) else "Preparing worker"
		data["detail"] = "One %s assigned" % ("dairy keeper" if item.building_data.worker_role == "dairy" else item.building_data.worker_role)
		if is_instance_valid(item.worker) and not item.worker.cargo.is_empty():
			data["detail"] += " · Carrying " + str(item.worker.cargo)
	else:
		data["status"] = "Active"
		data["detail"] = "Water: 2× at 1 step, 1.5× at 2" if item.get_building_type() == "pond" else "Shade: 0.5× at 1 step, 0.75× at 2" if item.get_building_type() == "large_building" else item.building_data.description if not item.building_data.description.is_empty() else "Walkable road · Same current worker speed"
	data["road"] = item.road_status()
	return data

func refresh() -> void:
	if ui.selection_actions != null: ui.selection_actions.refresh()
	if is_instance_valid(ui.placement.inspected_worker) and not ui.placement.inspected_worker.is_queued_for_deletion():
		refresh_worker()
		return
	var data := readings()
	visible = not data.is_empty() and not ui.overlay.visible and not ui.placement.placement_mode_active and not ui.placement.removal_mode
	if not visible: return
	status.show()
	water_value.get_parent().show()
	shade_value.get_parent().show()
	shade_bar.show()
	detail.show()
	title.text = data["title"]
	picture.texture = ui.building_previews.get(data.get("type", ""))
	picture.visible = picture.texture != null
	status.text = data["status"]
	progress.visible = float(data["progress"]) >= 0
	progress.value = maxf(0, float(data["progress"]))
	var shade: float = data.shade
	var color := BuildingEffects.shade_color(shade)
	progress.add_theme_stylebox_override("fill", ui.style(color, 8))
	timer_label.text = "Ready!" if progress.value >= 100 else "%s%%" % roundi(progress.value)
	var inspected: Building = ui.placement.inspected_building
	if managed_barn != inspected or (inspected is CowBarn and not is_instance_valid(barn_management)):
		if is_instance_valid(barn_management):
			get_child(0).remove_child(barn_management)
			barn_management.queue_free()
		managed_barn = inspected as CowBarn
		if managed_barn != null:
			var controls := preload("res://Scripts/UI/cow_barn_shop.gd").new()
			get_child(0).add_child(controls)
			controls.setup(ui, null, "", managed_barn)
			barn_management = controls
	if inspected is Crop and not inspected.is_finished:
		timer_label.text = BuildingEffects.timer((1 - inspected.growth_progress) * inspected.crop_data.growth_time / maxf(0.001,inspected.growth_speed))
	water_value.text = "Water level · %.2f× growth" % float(data.water)
	if is_instance_valid(inspected) and inspected.building_data.needs_drinking_water:
		water_value.text = "Drinking water · " + ("Adjacent well" if LivestockWater.adjacent_well(inspected) != null else "Bucket delivered" if inspected.drinking_water > 0 else "Needs delivery")
	elif is_instance_valid(inspected) and inspected.building_data.drinking_water_source:
		water_value.text = "Fresh drinking water · Ready"
	var clock := ui.get_parent().get_node("DayNightCycle") as DayNightCycle
	var shade_note := "Night" if clock.enabled and clock.sunlight() <= 0.04 else "Clear sunlight" if shade >= 1 else "Moderate" if shade > 0.5 else "Heavy"
	shade_value.text = "Shade · %s%% · %s" % [roundi((1 - shade) * 100), shade_note]
	shade_bar.value = (1 - shade) * 100
	shade_bar.add_theme_stylebox_override("fill", ui.style(color, 5))
	shade_bar.add_theme_stylebox_override("background", ui.style(Color("d7dbc2"), 5))
	cast_label.text = BuildingEffects.casts(inspected.building_data) if is_instance_valid(inspected) else ""
	cast_label.visible = not cast_label.text.is_empty() and cast_label.text != "No area effects"
	labor_label.get_parent().visible = inspected is FarmerHome or inspected is BuilderYard
	if labor_label.get_parent().visible:
		var role: String = inspected.building_data.worker_role if inspected is FarmerHome else "builder"
		labor_label.text = BuildingEffects.labor(ui.get_parent(), role)
	if inspected is StorageBuilding and inspected.construction.is_empty():
		var kind: String = inspected.building_data.storage_category
		var used: int = ui.inventory.storage_used(kind)
		var capacity: int = ui.inventory.storage_capacity(kind)
		progress.show()
		progress.value = minf(100, 100.0 * used / maxi(1, capacity))
		timer_label.text = "%s / %s · %s" % [used, capacity, "Full!" if used >= capacity else "Stored"]
		progress.add_theme_stylebox_override("fill", ui.style(BuildingEffects.RED if used >= capacity else BuildingEffects.GREEN, 8))
	var base: float = inspected.crop_data.growth_time if inspected is Crop else float(inspected.active_recipe().duration) if inspected is ProductionBuilding else inspected.regrowth_time if inspected is WoodTree else inspected.milk_interval if inspected is MilkCow else 1.0
	var info_data: BuildingData = inspected.building_data if is_instance_valid(inspected) else BuildingData.new()
	var reading: Dictionary = ui.placement.crop_influence.proximity.evaluate(ui.placement.inspected_cell,info_data,base,inspected,inspected.drinking_water if is_instance_valid(inspected) else 0)
	environment_label.text = "Passive water %s · Shade %s%% · Wind blocking %s%% · Pollution %s" % [reading.water,roundi(reading.shade*100),roundi(reading.wind*100),reading.pollution]
	if inspected is Crop or inspected is ProductionBuilding or inspected is WoodTree or inspected is MilkCow:
		environment_label.text += "\nEfficiency %s%% · %s · Water needed %s" % [roundi(reading.efficiency*100),"Waiting for water" if reading.paused else "Final time "+BuildingEffects.timer(reading.final_time),reading.remaining_water]
	if reading.legacy: environment_label.text += "\nExisting crop balance · Water %.2f× · Sun shade penalty %s%%" % [reading.water_rate,roundi(reading.shade_penalty*100)]
	water_value.text = "Passive water · %s" % reading.water if not info_data.needs_drinking_water else water_value.text
	detail.text = data["detail"]
	road_label.text = data.get("road", "")
	road_label.visible = not road_label.text.is_empty()
	var selected: Building = ui.placement.inspected_building
	if selected.building_data.is_road:
		water_value.get_parent().hide()
		shade_value.get_parent().hide()
		shade_bar.hide()
	sell_button.visible = is_instance_valid(selected) and selected.placement_confirmed
	if sell_button.visible:
		sell_button.text = "Cancel construction · +$%s" % selected.building_data.build_cost if not selected.construction.is_empty() else "Sell building · +$%s" % int(selected.building_data.build_cost / 2)
		var refund: Array[String] = []
		for id: String in selected.building_data.resource_costs:
			var amount := int(int(selected.building_data.resource_costs[id]) * 0.5)
			if amount > 0: refund.append("%s %s" % [amount, id.replace("_", " ")])
		sell_button.tooltip_text = "Returns every reserved, carried and delivered material, plus the construction price. Confirmation required." if not selected.construction.is_empty() else "Returns half the construction price" + (" and " + ", ".join(refund) if not refund.is_empty() else "") + ". Confirm or cancel before selling."
	environment_label.show()
	var player: TownPlayer = ui.placement.get_parent().get_node("TownPlayer")
	find_child("PickupTorch", true, false).visible = selected.get_building_type() == "fire_torch" and player.walk_mode and not player.has_torch
	energy_button.visible = selected.get_building_type() == "tidal_mill"
	if energy_button.visible:
		energy_button.text = "Collect %s Energy" % selected.stored_energy
		energy_button.disabled = not selected.is_operational() or selected.stored_energy <= 0
	production_button.visible = selected is ProductionBuilding and not selected is YardCoop and selected.is_operational()
	recipe_picker.visible = selected is ProductionBuilding and selected.is_operational() and selected.building_data.recipes.size() > 1
	if recipe_picker.visible:
		recipe_picker.clear()
		for recipe: RecipeData in selected.building_data.recipes:
			recipe_picker.add_item(recipe.display_name)
			if recipe.recipe_id == selected.active_recipe().id:
				recipe_picker.select(recipe_picker.item_count - 1)
	if selected is ProductionBuilding:
		production_button.text = "Pause production" if selected.enabled else "Resume production"
	if ui.selection_actions != null:
		sell_button.hide()
		production_button.hide()
		recipe_picker.hide()
	var viewport_size := get_viewport().get_visible_rect().size
	custom_minimum_size = Vector2(minf(380, viewport_size.x - 32), 0)
	size = Vector2(custom_minimum_size.x, 0)
	reset_size()
	update_anchor()

func refresh_worker() -> void:
	var worker: Node3D = ui.placement.inspected_worker
	visible = not ui.overlay.visible and not ui.placement.placement_mode_active and not ui.placement.removal_mode
	if not visible: return
	title.text = "Dairy keeper" if worker.role == "dairy" else str(worker.role).capitalize()
	picture.texture = load("res://Assets/Portraits/" + str(worker.role) + ".svg") if ResourceLoader.exists("res://Assets/Portraits/" + str(worker.role) + ".svg") else null
	picture.visible = picture.texture != null
	status.text = worker.status.text if not worker.status.text.is_empty() else str(worker.state).capitalize()
	status.visible = bool(GameSettings.read("display", "worker_labels", true))
	detail.text = "Assigned to " + worker.home.building_data.display_name
	if worker.feed_delivery.carried > 0: detail.text += "\nCarrying 1 animal feed"
	if not worker.cargo.is_empty():
		var goods: Array[String] = []
		for id: String in worker.cargo: goods.append("%s %s" % [worker.cargo[id], id.replace("_", " ")])
		detail.text += "\nCarrying " + ", ".join(goods)
	for control: Control in [progress, water_value.get_parent(), shade_value.get_parent(), shade_bar, cast_label, environment_label, road_label, production_button, energy_button, recipe_picker, sell_button]: control.hide()
	labor_label.get_parent().show()
	labor_label.text = BuildingEffects.labor(ui.get_parent(), worker.role)
	custom_minimum_size = Vector2(minf(340, get_viewport().get_visible_rect().size.x - 32), 0)
	size = Vector2(custom_minimum_size.x, 0)
	reset_size()
	update_anchor()

func update_anchor() -> void:
	if not visible: return
	var target: Node3D = ui.placement.inspected_worker if is_instance_valid(ui.placement.inspected_worker) else ui.placement.inspected_building
	if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.is_inside_tree():
		hide()
		glass.hide()
		return
	var camera: Camera3D = ui.placement.camera
	var world_point := target.global_position + Vector3(0, 3.2 if not target is Building else maxf(1.5, target.building_data.preview_size.y), 0)
	if camera.is_position_behind(world_point):
		hide()
		glass.hide()
		return
	var point := camera.unproject_position(world_point)
	# Keep the card attached to the world object, including near screen edges.
	position = point - Vector2(size.x / 2, size.y + 18)
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 600:
		position.x = clampf(position.x, 16, maxf(16, viewport_size.x-size.x-16))
		position.y = clampf(position.y, 96, maxf(96, viewport_size.y-size.y-110))
	if not get_viewport().get_visible_rect().has_point(point):
		hide()
		glass.hide()
		return
	glass.show()
	glass.size = size
	glass.position = position
	glass.material.set_shader_parameter("panel_size", size)

func _process(delta: float) -> void:
	glass.visible = visible
	update_anchor()
	pulse += delta
	if pulse >= 0.2:
		pulse = 0
		refresh()
