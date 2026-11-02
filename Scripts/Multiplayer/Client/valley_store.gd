extends RefCounted

# Reuse Solo Village's card renderer and assets without changing its menu state.
static func populate(client: ValleyClientUI, ui: VillageUI, catalog: GameCatalog, role: String) -> void:
	var categories := OptionButton.new()
	categories.custom_minimum_size.y = 44
	categories.add_theme_font_size_override("font_size", 18)
	categories.add_item("All")
	for category: String in ["Workers", "Fields", "Livestock", "Production", "Trees", "Storage", "Landscape", "Decoration"]:
		for data: BuildingData in catalog.buildings:
			if ValleyPersonalRules.allowed(data, role) and ui.category_for(data) == category:
				categories.add_item(category)
				break
	if role in ["builder","dairy"]:categories.add_item("Building styles")
	if role=="dairy":categories.add_item("Cow barns")
	if role in ["woodcutter","farmer"]: categories.add_item("Tools")
	client.actions_body.add_child(categories)
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	client.actions_body.add_child(grid)
	var resize := func(): grid.columns = 1 if client.actions_panel.size.x < 720 or categories.get_item_text(categories.selected) in ["Cow barns","Tools"] or (role=="dairy" and categories.get_item_text(categories.selected)=="Building styles") else 2
	client.actions_panel.resized.connect(resize)
	grid.tree_exiting.connect(func():
		if client.actions_panel.resized.is_connected(resize): client.actions_panel.resized.disconnect(resize))
	resize.call()
	var render := func(_index: int = 0):
		resize.call()
		for child: Node in grid.get_children(): child.free()
		var solo_grid := ui.grid
		ui.grid = grid
		if role=="dairy" and categories.get_item_text(categories.selected)=="Cow barns":
			var body:=ui.card("Manage cow barns","Buy cows, increase capacity and supply your herd",load("res://Assets/Previews/cow_barn_1.png"),true)
			var controls=preload("res://Scripts/UI/cow_barn_shop.gd").new()
			body.add_child(controls)
			controls.setup(ui,client)
		if categories.get_item_text(categories.selected)=="Building styles":
			for kind: String in ["well","windmill","coop"]:
				if role!=preload("res://Scripts/Economy/building_styles.gd").role_for(kind):continue
				var preview: String={"well":"quaternius_well","windmill":"quaternius_windmill","coop":"quaternius_coop"}[kind]
				var body:=ui.card(kind.capitalize()+" styles","Buy once · Switch free",load("res://Assets/Previews/"+preview+".png"),true)
				var choices=preload("res://Scripts/UI/building_style_shop.gd").new()
				body.add_child(choices)
				choices.setup(ui,client,kind)
		if role == "farmer" and categories.get_item_text(categories.selected)=="Tools":
			var body:=ui.card("Farmer watering tools","Farmer only · Buy once, switch free",load("res://Assets/Previews/farm_watering_can.png"),true)
			var choices=preload("res://Scripts/UI/watering_shop_card.gd").new()
			body.add_child(choices)
			choices.setup(ui,client)
		if role == "woodcutter" and categories.get_item_text(categories.selected)=="Tools":
			var body:=ui.card("Woodcutter axes","Keep both · Switch whenever you like",load("res://Assets/Previews/camping_axe.png"),true)
			var choices=preload("res://Scripts/UI/axe_shop_card.gd").new()
			body.add_child(choices)
			choices.setup(ui,client)
		for data: BuildingData in catalog.buildings:
			if not ValleyPersonalRules.allowed(data, role): continue
			if categories.selected > 0 and ui.category_for(data) != categories.get_item_text(categories.selected): continue
			var detail := "\n%s×%s footprint · Road beside it required" % [data.footprint.x, data.footprint.y] if data.road_required else "\nNo adjacent road required"
			var body := ui.card(data.display_name, detail, ui.building_previews.get(data.building_type, data.icon), true)
			ContentCardDetails.attach(body, ui, data)
			var footer := VBoxContainer.new()
			body.add_child(footer)
			var price := ui.label("$%s" % data.build_cost, 19, ui.EARTH)
			price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			footer.add_child(price)
			var costs := HFlowContainer.new()
			footer.add_child(costs)
			for resource: String in data.resource_costs:
				var line := HBoxContainer.new()
				costs.add_child(line)
				var icon := TextureRect.new()
				var item := catalog.item_for(resource)
				icon.texture = item.icon if item != null else load("res://Assets/Icons/coin.svg")
				icon.custom_minimum_size = Vector2(24, 24)
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				line.add_child(icon)
				var held: int = client.game_interface.own().get("inventory", {}).get(resource, 0) if client.game_interface != null else 0
				line.add_child(ui.label("%s (have %s)" % [data.resource_costs[resource], held], 14, ui.EARTH))
				line.tooltip_text = item.display_name if item != null else resource.replace("_", " ")
			var buy := ui.button("Place · $%s" % data.build_cost, func():
				# Placement keeps the cursor released until the next explicit TAB.
				client.controller.cursor_released = true
				client.camera_drag = false
				client.world.get_node("BuildingPlacement").select_building(data)
				client.game_interface.close_menu() if client.game_interface != null else client.actions_panel.hide()
				client.get_viewport().gui_release_focus(), true)
			buy.icon = load("res://Assets/Icons/coin.svg")
			buy.tooltip_text = "Carry preview · Your wallet and materials are charged when the host accepts placement."
			footer.add_child(buy)
		ui.grid = solo_grid
		if grid.get_child_count() == 0:
			grid.add_child(ui.label("Choose a profession to see your store.", 14))
	categories.item_selected.connect(render)
	render.call()
