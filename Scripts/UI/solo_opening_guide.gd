extends PanelContainer

# Saved introduction for new solo towns. Gameplay stays available throughout.
var ui: VillageUI
var heading: Label
var portrait: TextureRect
var detail: Label
var scroll: ScrollContainer
var introduced := false
var action: Button
var world_hand: Sprite3D
var button_hand: TextureRect
var pulse := 0.0
const DIALOGUE: TutorialDialogueData = preload("res://Content/Guides/solo_opening_dialogue.tres")

func _ready() -> void:
	add_theme_stylebox_override("panel", ui.style(Color(0.97, 0.95, 0.88, 0.94), 18, Color("a6bda7")))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	add_child(body)
	var speaker := HBoxContainer.new()
	speaker.add_theme_constant_override("separation", 12)
	body.add_child(speaker)
	portrait = TextureRect.new()
	portrait.texture = DIALOGUE.portrait
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(84, 96)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker.add_child(portrait)
	heading = ui.label(DIALOGUE.speaker_name, 20, ui.GREEN)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speaker.add_child(heading)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	detail = ui.label("", 17)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(detail)
	action = ui.button("", begin)
	body.add_child(action)
	var texture := preload("res://Assets/Icons/tutorial_hand.svg")
	world_hand = Sprite3D.new()
	world_hand.texture = texture
	world_hand.pixel_size = 0.03
	world_hand.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world_hand.no_depth_test = true
	world_hand.flip_v = true
	attach_world_hand.call_deferred()
	button_hand = TextureRect.new()
	button_hand.texture = texture
	button_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	button_hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button_hand.size = Vector2(64, 64)
	button_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button_hand.z_index = 20
	ui.root_control.add_child(button_hand)
	gui_input.connect(on_message_input)
	scroll.gui_input.connect(on_message_input)
	refresh()

func _exit_tree() -> void:
	if is_instance_valid(world_hand): world_hand.queue_free()
	if is_instance_valid(button_hand): button_hand.queue_free()

func _process(delta: float) -> void:
	update_hand()
	pulse += delta
	if pulse < 0.25: return
	pulse = 0.0
	refresh()

func guide_step() -> int:
	var guide: Dictionary = ui.save_manager.opening_guide
	if int(guide.get("version", 1)) < 2:
		# Preserve progress from the former two-hut introduction.
		return [3, 4, 7][clampi(int(guide.get("step", 0)), 0, 2)]
	return clampi(int(guide.get("step", 0)), 0, 7)

func building(type: String) -> Building:
	for item: Node in ui.get_parent().get_children():
		if item is Building and item.is_operational() and item.get_building_type() == type: return item
	return null

func target(step: int) -> Building:
	return building("farmer_home" if step == 0 else "crop" if step == 1 else "large_building" if step == 2 else "builder_yard" if step == 3 else "woodcutter_home" if step == 4 else "")

func completed(step: int) -> bool:
	var selected: Building = ui.placement.inspected_building
	match step:
		0:
			return (is_instance_valid(selected) and selected is FarmerHome and selected.building_data.worker_role == "farmer") or (is_instance_valid(ui.placement.inspected_worker) and ui.placement.inspected_worker.role == "farmer")
		1: return bool(ui.save_manager.opening_guide.get("wheat_delivered", false))
		2: return is_instance_valid(selected) and selected.get_building_type() == "large_building" and selected.is_operational()
		3: return building("builder_yard") != null
		4: return building("woodcutter_home") != null
		5:
			var boat: TradeBoat = ui.get_parent().get_node("TradeBoat")
			return int(boat.exports.get("wheat", 0)) > 0 and boat.state == "IDLE"
	return false

func dialogue_page() -> int:
	return clampi(int(ui.save_manager.opening_guide.get("dialogue_page", 0)), 0, DIALOGUE.messages[mini(guide_step(), 6)].size() - 1)

func save_dialogue(page: int, acknowledged: bool) -> bool:
	var save: Node = ui.save_manager
	var previous: Dictionary = save.opening_guide.duplicate(true)
	save.opening_guide["dialogue_page"] = page
	save.opening_guide["dialogue_ack"] = acknowledged
	if save.save_game(): return true
	save.opening_guide = previous
	ui.notify("Conversation could not be saved · Kept for retry")
	return false

func set_step(next: int) -> bool:
	var save: Node = ui.save_manager
	var previous: Dictionary = save.opening_guide.duplicate(true)
	save.opening_guide["version"] = 2
	save.opening_guide["step"] = next
	save.opening_guide["dialogue_page"] = 0
	save.opening_guide["dialogue_ack"] = false
	if save.save_game(): return true
	save.opening_guide = previous
	ui.notify("Guide progress could not be saved · Kept for retry")
	return false

func refresh() -> void:
	var save: Node = ui.save_manager
	if not ui.get_parent().is_inside_tree() or ui.get_parent().is_queued_for_deletion() or not world_hand.is_inside_tree() or save.loading or save.world_kind != "your_town" or save.opening_guide.is_empty():
		hide()
		world_hand.hide()
		button_hand.hide()
		return
	var step := guide_step()
	if step < 6 and bool(save.opening_guide.get("dialogue_ack", false)) and ui.placement.session_buildings.is_empty() and completed(step):
		if set_step(step + 1):
			step += 1
	visible = step < 7 and not ui.placement.placement_mode_active and ui.placement.session_buildings.is_empty() and not ui.overlay.visible and not ui.inspector.visible and not (is_instance_valid(ui.gameplay_settings) and ui.gameplay_settings.shade.visible) and not ui.get_parent().get_node("SoloServices").panel.visible
	var item := target(step)
	world_hand.visible = step < 3 and is_instance_valid(item) and not ui.overlay.visible and not ui.placement.placement_mode_active
	if world_hand.visible: world_hand.global_position = item.global_position + Vector3(0, 6.0 + sin(Time.get_ticks_msec() / 250.0) * 0.3, 0)
	if step >= 7: return
	heading.text = DIALOGUE.speaker_name
	detail.text = DIALOGUE.messages[step][dialogue_page()]
	if step == 1 and bool(save.opening_guide.get("dialogue_ack", false)):
		var crop := item as Crop
		if crop != null and not crop.is_finished: detail.text += "\nNext harvest in about %s seconds." % ceili((1.0 - crop.growth_progress) * crop.crop_data.growth_time / maxf(0.01, crop.growth_speed))
	if step == 4 and item == null and bool(save.opening_guide.get("dialogue_ack", false)):
		for site: Building in ui.get_parent().get_node("SoloServices").construction.sites():
			if site.get_building_type() == "woodcutter_home": detail.text += "\nUnder construction · " + site.construction_status()
	action.text = "Continue" if dialogue_page() < DIALOGUE.messages[step].size() - 1 else DIALOGUE.action_for_step(step)
	var viewport_size := get_viewport().get_visible_rect().size
	var width := minf(560, viewport_size.x - 32)
	scroll.custom_minimum_size.y = minf(maxf(80, detail.get_minimum_size().y), 140 if viewport_size.y >= 650 else 85)
	if not introduced and visible:
		introduced = true
		var first := target(step)
		if first != null:
			var pivot: Node3D = ui.get_parent().get_node("CameraPivot")
			pivot.global_position = Vector3(first.global_position.x, 0, first.global_position.z)
			pivot.camera.size = 40.0
	custom_minimum_size = Vector2(width, 0)
	size = Vector2(width, 0)
	position = Vector2((viewport_size.x - width) / 2.0, maxf(88, viewport_size.y - get_combined_minimum_size().y - 96))

func show_target(item: Building) -> void:
	if item == null:
		ui.notify("That building is missing · Use Build farm to replace it")
		return
	var pivot: Node3D = ui.get_parent().get_node("CameraPivot")
	pivot.global_position = Vector3(item.global_position.x, 0, item.global_position.z)
	pivot.camera.size = 36.0
	ui.placement.inspected_worker = null
	ui.placement.inspected_building = item
	ui.placement.inspected_cell = item.grid_position
	ui.placement.has_inspection = true
	ui.placement.update_selection_outline()
	ui.inspector.refresh()
	if item is Crop and item.is_finished: ui.get_parent().get_node("FarmWork").offer_crop(item)
	refresh()

func begin() -> void:
	var step := guide_step()
	if step >= 7: return
	var page := dialogue_page()
	if page < DIALOGUE.messages[step].size() - 1:
		if save_dialogue(page + 1, false): refresh()
		return
	if not bool(ui.save_manager.opening_guide.get("dialogue_ack", false)) and not save_dialogue(page, true): return
	if completed(step):
		refresh()
		return
	if step < 3:
		show_target(target(step))
	elif step in [3, 4]:
		var type := "builder_yard" if step == 3 else "woodcutter_home"
		for site: Building in ui.get_parent().get_node("SoloServices").construction.sites():
			if site.get_building_type() == type:
				show_target(site)
				return
		var data: BuildingData = ui.catalog.building_for(type)
		if ui.inventory.money < data.build_cost or not ui.inventory.has_resources(data.resource_costs):
			ui.notify("Gather the materials shown in Build farm first.")
			return
		ui.placement.clear_selection()
		ui.get_parent().get_node("CameraPivot").global_position = ui.get_parent().get_node("FarmWork").world(Vector2i(9, 9))
		ui.get_parent().get_node("CameraPivot").camera.size = 44.0
		ui.buy_building(data)
		hide()
	elif step == 5:
		ui.market_category = "All goods"
		ui.open_menu("market")
		hide()
	else: finish()

func finish() -> void:
	# Completion is the only dismissal; no skip control or early finish exists.
	if guide_step() != 6 or dialogue_page() < DIALOGUE.messages[6].size() - 1: return
	if set_step(7):
		hide()
		world_hand.hide()
		button_hand.hide()

func update_hand() -> void:
	if not is_instance_valid(button_hand): return
	var save: Node = ui.save_manager
	var step := guide_step()
	var pointing: Control = action if visible else null
	if not save.opening_guide.is_empty() and step in [3, 4] and not ui.placement.session_buildings.is_empty() and ui.confirm_action.is_visible_in_tree():
		pointing = ui.confirm_action
	button_hand.visible = not save.opening_guide.is_empty() and step < 7 and is_instance_valid(pointing) and pointing.is_visible_in_tree()
	if not button_hand.visible: return
	var bounds := pointing.get_global_rect()
	button_hand.global_position = Vector2(bounds.end.x - 58, bounds.end.y - 24 + sin(Time.get_ticks_msec() / 220.0) * 4)

func on_message_input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and dialogue_page() < DIALOGUE.messages[mini(guide_step(), 6)].size() - 1:
		begin()
		get_viewport().set_input_as_handled()

func attach_world_hand() -> void:
	if not is_instance_valid(world_hand): return
	if not is_inside_tree() or ui.get_parent().is_queued_for_deletion():
		world_hand.queue_free()
		return
	ui.get_parent().add_child(world_hand)
	refresh()
