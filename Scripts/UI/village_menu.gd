extends RefCounted
class_name VillageMenu

# Focused implementation; the scene node retains the public API and state.
var ctx: VillageUI

func _init(context: VillageUI) -> void:
	ctx = context

func make_sheet() -> void:
	ctx.overlay = ColorRect.new()
	ctx.overlay.color = Color(0.06, 0.14, 0.10, 0.52)
	ctx.overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ctx.root_control.add_child(ctx.overlay)
	ctx.overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			ctx.overlay.hide())
	ctx.sheet = PanelContainer.new()
	ctx.sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	ctx.sheet.add_theme_stylebox_override("panel", ctx.style(ctx.CREAM, 22, Color("ded8c5")))
	ctx.overlay.add_child(ctx.sheet)
	ctx.content = VBoxContainer.new()
	ctx.content.add_theme_constant_override("separation", 14)
	ctx.sheet.add_child(ctx.content)
	var row := HBoxContainer.new()
	ctx.content.add_child(row)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	ctx.sheet_title = ctx.label("Build your village", 28, ctx.GREEN)
	ctx.sheet_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(ctx.sheet_title)
	ctx.sheet_note = ctx.label("Structures & workers · Place, then confirm", 14, ctx.MUTED)
	ctx.sheet_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(ctx.sheet_note)
	row.add_child(ctx.button("Close", func(): ctx.overlay.hide()))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	ctx.content.add_child(tabs)
	for entry: Array in [["Structures & workers", "shop"], ["Produce market", "market"]]:
		var tab := ctx.button(entry[0], ctx.open_menu.bind(entry[1]))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		ctx.tabs_buttons.append(tab)
	ctx.categories = OptionButton.new()
	ctx.categories.custom_minimum_size = Vector2(0, 44)
	ctx.categories.add_theme_font_size_override("font_size", 18)
	for name in ["All", "Workers", "Fields", "Livestock", "Production", "Trees", "Storage", "Landscape", "Decoration", "Tools", "Building styles", "Cow barns", "Flock"]:
		ctx.categories.add_item(name)
	ctx.categories.item_selected.connect(func(index: int): ctx.category = ctx.categories.get_item_text(index); ctx.open_menu("shop"))
	ctx.content.add_child(ctx.categories)
	ctx.market_filters = OptionButton.new()
	ctx.market_filters.custom_minimum_size = Vector2(0, 44)
	ctx.market_filters.add_theme_font_size_override("font_size", 18)
	for name: String in ["All goods", "Imported supplies"]:
		ctx.market_filters.add_item(name)
	ctx.market_filters.item_selected.connect(func(index: int):
		ctx.market_category = ctx.market_filters.get_item_text(index)
		ctx.open_menu("market"))
	ctx.content.add_child(ctx.market_filters)
	ctx.trade_offer_picker = OptionButton.new()
	ctx.trade_offer_picker.custom_minimum_size.y = 40
	ctx.trade_offer_picker.add_item("Village wholesaler · Steady prices")
	ctx.trade_offer_picker.add_item("District buyer · Changing demand")
	ctx.trade_offer_picker.item_selected.connect(func(index: int):
		ctx.trade_offer = "demand" if index == 1 else "wholesale"
		ctx.refresh())
	ctx.content.add_child(ctx.trade_offer_picker)
	ctx.inventory_summary = ctx.label("", 14, ctx.MUTED)
	ctx.inventory_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.content.add_child(ctx.inventory_summary)
	ctx.trip_status = ctx.label("Boat ready at dock", 16, ctx.GREEN)
	ctx.trip_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.content.add_child(ctx.trip_status)
	ctx.dock_link = ctx.button("View river boat", ctx.view_boat)
	ctx.dock_link.tooltip_text = "Boatman · " + BuildingEffects.labor(ctx.get_parent(), "trader")
	ctx.dock_link.text = "Boatman · " + BuildingEffects.labor(ctx.get_parent(), "trader")
	ctx.content.add_child(ctx.dock_link)
	var line := HSeparator.new()
	ctx.content.add_child(line)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ctx.content.add_child(scroll)
	ctx.grid = GridContainer.new()
	ctx.grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctx.grid.add_theme_constant_override("h_separation", 12)
	ctx.grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(ctx.grid)
	ctx.menu_hint = ctx.label("Choose a model, then place on the map. Confirm to build.", 13, ctx.MUTED)
	ctx.menu_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.content.add_child(ctx.menu_hint)
	ctx.overlay.hide()

func card(title: String, detail: String, icon_texture: Texture2D, _large_preview: bool = false) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",ctx.style(Color("fffdf5"),10,Color("e0ddce")))
	ctx.grid.add_child(panel)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",6)
	panel.add_child(body)
	var heading:=HBoxContainer.new()
	body.add_child(heading)
	var label:=ctx.label(title,14,ctx.GREEN)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(label)
	var details:=VBoxContainer.new()
	details.name="ContentInformation"
	details.hide()
	var info:=ctx.button("i",func():details.visible=not details.visible)
	info.name="InformationButton"
	info.tooltip_text="Item description"
	info.custom_minimum_size=Vector2(44,44) if MobileRuntime.enabled() else Vector2(28,28)
	for state: String in ["normal","hover","pressed","disabled","focus"]:
		var box: StyleBox=info.get_theme_stylebox(state).duplicate()
		box.content_margin_left=6;box.content_margin_right=6
		box.content_margin_top=4;box.content_margin_bottom=4
		info.add_theme_stylebox_override(state,box)
	heading.add_child(info)
	var icon:=TextureRect.new()
	icon.texture=icon_texture
	if icon_texture is AtlasTexture:icon.texture_filter=Control.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size=Vector2(0,88)
	icon.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.tooltip_text="Click i for item details"
	body.add_child(icon)
	body.add_child(details)
	body.set_meta("store_details",details)
	var description:=ctx.label(detail,13,ctx.MUTED)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	details.add_child(description)
	compact_card.call_deferred(body,heading,icon,details,title)
	return body

func compact_card(body: VBoxContainer, heading: Control, icon: Control, details: VBoxContainer, title: String) -> void:
	if not is_instance_valid(body):return
	for child: Node in body.get_children():
		if child in [heading,icon,details]:continue
		if child is Label and child.text==title:child.queue_free();continue
		if child is Label:child.reparent(details,false)
	for child: Node in body.find_children("*","Control",true,false):
		if child is Label:child.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if child is Button and child.name!="InformationButton":
			child.clip_text=child is OptionButton
			if not child is OptionButton:child.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			child.add_theme_font_size_override("font_size",14)
			child.custom_minimum_size.x=0
		if child is OptionButton:child.fit_to_longest_item=false

func open_menu(next_mode: String) -> void:
	var services := ctx.get_parent().get_node_or_null("SoloServices")
	if services != null and is_instance_valid(services.panel): services.panel.hide()
	var player := ctx.get_parent().get_node_or_null("TownPlayer")
	if player != null and is_instance_valid(player.controls): player.controls.hide()
	ctx.placement.cancel_removals()
	ctx.mode = next_mode
	ctx.menu_hint.text = "Choose a model, then place on the map. Confirm to build." if ctx.mode == "shop" else "Orders charge now and arrive at the dock. One trip at a time."
	for child: Node in ctx.grid.get_children():
		ctx.grid.remove_child(child)
		child.queue_free()
	ctx.purchase_buttons.clear()
	ctx.card_panels.clear()
	ctx.produce_cards.clear()
	ctx.sheet_title.text = "Build your village" if ctx.mode == "shop" else "The village market"
	ctx.sheet_note.text = "Buildings need a road beside them · Plants, ponds and roads do not" if ctx.mode == "shop" else "Sell produce or order supplies · Orders arrive when the boat returns"
	for index in range(ctx.categories.item_count):
		if ctx.categories.get_item_text(index) == ctx.category: ctx.categories.select(index)
	ctx.categories.visible = ctx.mode == "shop"
	ctx.market_filters.visible = ctx.mode == "market"
	ctx.trade_offer_picker.visible = ctx.mode == "market" and ctx.market_category != "Imported supplies"
	ctx.market_filters.select(1 if ctx.market_category == "Imported supplies" else 0)
	ctx.trip_status.visible = ctx.mode == "market"
	ctx.dock_link.visible = ctx.mode == "market"
	if ctx.mode == "shop":
		preload("res://Scripts/UI/cow_barn_shop.gd").populate(ctx,null,ctx.category)
		preload("res://Scripts/UI/building_design_card.gd").populate(ctx,null,ctx.category)
		preload("res://Scripts/UI/yard_flock_shop.gd").populate(ctx,null,ctx.category)
		if ctx.category in ["All","Tools"]:
			var watering_body:=ctx.card("Farmer watering tools","For your Farmer workers · Appearance only",load("res://Assets/Previews/farm_watering_can.png"),true)
			var watering_choices=preload("res://Scripts/UI/watering_shop_card.gd").new()
			watering_body.add_child(watering_choices)
			watering_choices.setup(ctx)
			var body:=ctx.card("Woodcutter axes","Keep both · Appearance only",load("res://Assets/Previews/camping_axe.png"),true)
			var choices=preload("res://Scripts/UI/axe_shop_card.gd").new()
			body.add_child(choices)
			choices.setup(ctx)
		for data: BuildingData in ctx.catalog.buildings:
			if data.building_type in ["cow_shed","goat_shed","sheep_pen","turkey_ranch","mill","drinking_well","chicken_coop","wind_pump"]:continue
			if ctx.category != "All" and ctx.category_for(data) != ctx.category:
				continue
			var detail := ""
			detail += "\n%s×%s footprint · Road beside it required" % [data.footprint.x, data.footprint.y] if data.road_required else "\nNo adjacent road required"
			var body := ctx.card(data.display_name, detail, ctx.building_previews.get(data.building_type, data.icon), true)
			ContentCardDetails.attach(body, ctx, data)
			ctx.card_panels[data.building_type] = body.get_parent()
			if data.building_type == ctx.last_selected_id:
				body.get_parent().add_theme_stylebox_override("panel", ctx.style(Color("eef1db"), 14, ctx.EARTH))
			var footer_row := VBoxContainer.new()
			body.add_child(footer_row)
			var price := ctx.label(ctx.cost_text(data), 19, ctx.EARTH)
			price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			footer_row.add_child(price)
			var buy := ctx.button("Place · $%s" % data.build_cost, ctx.buy_building.bind(data), true)
			buy.icon = load("res://Assets/Icons/coin.svg")
			price.show()
			footer_row.add_child(buy)
			ctx.purchase_buttons[data] = buy
	else:
		for item: ItemData in ctx.catalog.produce:
			if ctx.market_category == "Imported supplies" and item.buy_price <= 0: continue
			var body := ctx.card(item.display_name, ("Sell $%s each · %s" if item.buy_price > 0 else "$%s each · %s") % [item.sell_price, ctx.item_source(item.item_id)], item.icon)
			ContentCardDetails.attach_item(body, ctx, item)
			var count := ctx.label("0 available", 20, ctx.EARTH)
			body.add_child(count)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			body.add_child(row)
			var quantity := SpinBox.new()
			quantity.min_value = 1
			quantity.max_value = 999999
			quantity.value = 1
			quantity.custom_minimum_size = Vector2(84, 48)
			quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			quantity.get_line_edit().add_theme_color_override("font_color", ctx.INK)
			quantity.get_line_edit().add_theme_stylebox_override("normal", ctx.style(Color("ececde"), 10))
			row.add_child(quantity)
			var sell := ctx.button("Send", func(): ctx.sell_produce(item, int(quantity.value)), true)
			var all := ctx.button("Load 10", func(): ctx.sell_produce(item, mini(ctx.get_parent().get_node("TradeBoat").capacity(), ctx.inventory.get_resource_amount(item.item_id))))
			for action: Button in [sell, all]:
				action.custom_minimum_size = Vector2(76, 48)
				action.add_theme_font_size_override("font_size", 14)
				for button_state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
					var box: StyleBox = action.get_theme_stylebox(button_state).duplicate()
					box.content_margin_left = 14
					box.content_margin_right = 14
					action.add_theme_stylebox_override(button_state, box)
			row.add_child(sell)
			row.add_child(all)
			all.clip_text = false
			all.custom_minimum_size.x = 84
			all.visible = item.buy_price <= 0
			var order_button: Button
			if item.buy_price > 0:
				order_button = ctx.button("Order supplies", func(): ctx.order_supply(item, int(quantity.value)), true)
				order_button.clip_text = false
				body.add_child(order_button)
			ctx.produce_cards[item.item_id] = {"label": count, "quantity": quantity, "sell": sell, "all": all, "order": order_button, "quote": body.get_child(1)}
			quantity.value_changed.connect(func(_value: float): ctx.refresh())
	ctx.overlay.show()
	ctx.overlay.modulate.a = 0.0
	ctx.create_tween().tween_property(ctx.overlay, "modulate:a", 1.0, 0.16)
	ctx.resize()
	ctx.refresh()
	ctx.sync_placement()
