extends RefCounted
class_name ContentCardDetails

static func attach_item(body: VBoxContainer, ui: VillageUI, item: ItemData) -> void:
	var note := ui.label("Stored in %s storage.\n%s\nSell price: $%s each." % [item.storage_category, ui.item_source(item.item_id), item.sell_price], 14, ui.INK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var info := ui.button("i · Goods information", func(): note.visible = not note.visible)
	info.name = "InformationButton"
	body.add_child(info)
	body.add_child(note)
	note.hide()

static func description(data: BuildingData, catalog: GameCatalog) -> String:
	var text := data.description + "\n\n"
	if data.needs_drinking_water:
		text += "Needs fresh drinking water: place a well directly beside the farm, or a dairy keeper must carry a bucket from a distant well. One bucket per batch.\n\n"
	if data is CropData:
		text += "Produces %s %s\nBase growth time: %s\nWater speeds growth; shade slows it." % [data.harvest_amount, data.produced_item.display_name, BuildingEffects.timer(data.growth_time)]
	elif not data.recipes.is_empty():
		for recipe: RecipeData in data.recipes:
			var outputs: Array[String] = []
			for id: String in recipe.outputs:
				var item := catalog.item_for(id)
				outputs.append("%s %s" % [recipe.outputs[id], item.display_name if item != null else id])
			text += "%s: %s · %s\n" % [recipe.display_name, ", ".join(outputs), BuildingEffects.timer(recipe.duration)]
	elif not data.worker_role.is_empty():
		text += "Brings one %s to the village. Task time depends on walking distance and the job. Goods enter storage after delivery." % data.worker_role.replace("dairy", "dairy keeper")
	elif data.storage_slots > 0:
		text += "Adds %s slots to %s storage. Workers wait when their storage is full." % [data.storage_slots, data.storage_category]
	else:
		text += BuildingEffects.casts(data)
	return text + ("\n\nPlace beside a road." if data.road_required else "\n\nNo adjacent road needed.")

static func attach(body: VBoxContainer, ui: VillageUI, data: BuildingData) -> void:
	var original: Array[Control] = []
	for child: Node in body.get_children(): original.append(child)
	var heading := HBoxContainer.new()
	body.add_child(heading)
	body.move_child(heading, 0)
	var title := ui.label(data.display_name, 18, ui.GREEN)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var details := VBoxContainer.new()
	details.name = "ContentInformation"
	details.custom_minimum_size.y = 175
	body.add_child(details)
	var note := ui.label(description(data, ui.catalog), 14, ui.INK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(note)
	details.hide()
	var info := ui.button("i", func():
		details.visible = not details.visible
		for control: Control in original: control.visible = not details.visible)
	info.name = "InformationButton"
	info.tooltip_text = "Production, time and description"
	info.custom_minimum_size = Vector2(36, 36)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box: StyleBox = info.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 7
		box.content_margin_right = 7
		info.add_theme_stylebox_override(state, box)
	heading.add_child(info)
	if not data.worker_role.is_empty() or data.building_type == "builder_yard":
		var role := data.worker_role if not data.worker_role.is_empty() else "builder"
		var portrait := TextureRect.new()
		var portrait_path := "res://Assets/Portraits/%s.svg" % role
		if ResourceLoader.exists(portrait_path): portrait.texture = load(portrait_path)
		portrait.custom_minimum_size = Vector2(64, 64)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		original[0].add_child(portrait)
		var wage := ui.label(BuildingEffects.labor(ui.get_parent(), role), 12, ui.EARTH)
		wage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(wage)
