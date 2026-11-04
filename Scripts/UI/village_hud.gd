extends RefCounted
class_name VillageHud

# Focused implementation; the scene node retains the public API and state.
var ctx: VillageUI

func _init(context: VillageUI) -> void:
	ctx = context

func make_hud() -> void:
	ctx.top = PanelContainer.new()
	ctx.top.add_theme_stylebox_override("panel", ctx.style(ctx.CREAM, 18, Color("ded8c5")))
	ctx.root_control.add_child(ctx.top)
	var row := HBoxContainer.new()
	ctx.hud_row = row
	row.add_theme_constant_override("separation", 18)
	ctx.top.add_child(row)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(brand)
	ctx.brand_title = ctx.label("HARVEST", 25, ctx.GREEN)
	brand.add_child(ctx.brand_title)
	ctx.brand_note = ctx.label("BENGAL  /  A village in the making", 12, ctx.MUTED)
	brand.add_child(ctx.brand_note)
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stats)
	var resources := HFlowContainer.new()
	ctx.map_inventory = resources
	resources.add_theme_constant_override("separation", 14)
	stats.add_child(resources)
	resources.hide()
	ctx.money = ctx.label("$0", 21, ctx.EARTH)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 8)
	var coin := TextureRect.new()
	coin.texture = load("res://Assets/Icons/coin.svg")
	coin.custom_minimum_size = Vector2(32, 32)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	purse.add_child(coin)
	purse.add_child(ctx.money)
	stats.add_child(purse)
	for item: ItemData in ctx.catalog.produce:
		var pill := HBoxContainer.new()
		pill.add_theme_constant_override("separation", 6)
		resources.add_child(pill)
		var icon := TextureRect.new()
		icon.texture = item.icon
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pill.add_child(icon)
		var amount := ctx.label("0", 20)
		amount.tooltip_text = item.display_name
		pill.add_child(amount)
		ctx.resource_labels[item.item_id] = amount
	ctx.workers = ctx.label("Homes 0  ·  Farmers working 0", 12, ctx.MUTED)
	ctx.workers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(ctx.workers)
	ctx.footer = PanelContainer.new()
	ctx.footer.add_theme_stylebox_override("panel", ctx.style(ctx.CREAM, 18, Color("ded8c5")))
	ctx.root_control.add_child(ctx.footer)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	ctx.footer.add_child(stack)
	ctx.normal_actions = HBoxContainer.new()
	ctx.normal_actions.add_theme_constant_override("separation", 8)
	stack.add_child(ctx.normal_actions)
	ctx.shop_button = ctx.button("Build farm", func(): ctx.open_menu("shop"), true)
	ctx.market_button = ctx.button("Sell produce", func(): ctx.open_menu("market"))
	ctx.remove_button = ctx.button("Remove", ctx.toggle_removal)
	ctx.shop_button.icon = load("res://Assets/Icons/build.svg")
	ctx.market_button.icon = load("res://Assets/Icons/market.svg")
	ctx.remove_button.hide()
	ctx.remove_button.icon = load("res://Assets/Icons/remove.svg")
	for node: Button in [ctx.shop_button, ctx.market_button, ctx.remove_button]:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ctx.normal_actions.add_child(node)
	ctx.placement_actions = HBoxContainer.new()
	ctx.placement_actions.add_theme_constant_override("separation", 8)
	stack.add_child(ctx.placement_actions)
	var confirm := ctx.button("Confirm", ctx.confirm_placement, true)
	var cancel := ctx.button("Cancel", ctx.cancel_placement)
	confirm.tooltip_text = "Enter: confirm and save placed buildings"
	cancel.tooltip_text = "Escape: cancel placement and refund money and wood"
	var more := ctx.button("Add more", func(): ctx.open_menu("shop"))
	ctx.confirm_action = confirm
	ctx.cancel_action = cancel
	ctx.more_action = more
	for node: Button in [confirm, cancel, more]:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ctx.placement_actions.add_child(node)
	if MobileRuntime.enabled():
		var rotate := ctx.button("Rotate", ctx.placement.rotate_preview)
		rotate.custom_minimum_size.y = 48
		ctx.placement_actions.add_child(rotate)
		for button: Button in [confirm, cancel, more]:
			button.custom_minimum_size.y = 48
	ctx.hint = ctx.label("Q / E rotate  ·  + / − zoom  ·  Drag to pan", 13, ctx.MUTED)
	ctx.hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ctx.hint.add_theme_color_override("font_color", ctx.CREAM)
	ctx.hint.add_theme_color_override("font_shadow_color", Color("243c32"))
	ctx.hint.add_theme_constant_override("shadow_offset_x", 1)
	ctx.hint.add_theme_constant_override("shadow_offset_y", 1)
	stack.add_child(ctx.hint)

func sync_placement() -> void:
	if not is_instance_valid(ctx.placement_actions):
		return
	ctx.placement_actions.visible = ctx.placement.placement_mode_active or ctx.placement.removal_mode
	ctx.normal_actions.visible = not ctx.placement_actions.visible
	ctx.confirm_action.text = "Confirm removal" if ctx.placement.removal_mode else "Confirm"
	ctx.confirm_action.disabled = ctx.placement.removal_mode and ctx.placement.pending_removals.is_empty()
	ctx.confirm_action.tooltip_text = "Enter: remove only selected buildings" if ctx.placement.removal_mode else "Enter: confirm and save placed buildings"
	ctx.cancel_action.tooltip_text = "Escape: leave everything unchanged" if ctx.placement.removal_mode else "Escape: cancel placement and refund money and wood"
	ctx.more_action.visible = not ctx.placement.removal_mode and not is_instance_valid(ctx.placement.transform_actions.relocating)
	ctx.remove_button.text = "Done removing" if ctx.placement.removal_mode else "Remove"
	if is_instance_valid(ctx.placement.transform_actions.relocating):
		ctx.confirm_action.text = "Confirm move"
		ctx.confirm_action.disabled = not ctx.placement.transform_actions.staged and not MobileRuntime.enabled()
		ctx.hint.text = "Relocate · $%s · Choose destination, Confirm or Cancel" % ctx.placement.transform_actions.fee(ctx.placement.transform_actions.relocating)
	elif ctx.placement.placement_mode_active:
		var name_text: String = ctx.placement.selected_building_data.display_name
		ctx.hint.text = "%s · %s placed · %s" % [name_text, ctx.placement.session_buildings.size(), ctx.placement.placement_reason if not ctx.placement.placement_reason.is_empty() else "Road beside footprint required" if ctx.placement.selected_building_data.road_required else "No road needed"]
		if ctx.notification_remaining > 0: ctx.hint.text = ctx.notification_text
	elif ctx.placement.removal_mode:
		var names: Array[String] = []
		for building: Building in ctx.placement.pending_removals:
			if is_instance_valid(building): names.append(building.building_data.display_name)
		ctx.hint.text = "Select buildings · Confirm removes them · Cancel keeps everything" if names.is_empty() else "Selected: " + ", ".join(names) + " · 50% refund · Tap again to deselect"
		if ctx.notification_remaining > 0: ctx.hint.text = ctx.notification_text
	elif ctx.notification_remaining > 0:
		ctx.hint.text = ctx.notification_text
	elif not ctx.save_manager.unplaced_entries.is_empty():
		ctx.hint.text = "Farm is full: clear space, then press F10 to restore %s saved structures." % ctx.save_manager.unplaced_entries.size()
	else:
		ctx.hint.text = ""
	ctx.hint.visible = not ctx.hint.text.is_empty()

