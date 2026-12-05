extends RefCounted
class_name ContentCardDetails

static func attach_item(body: VBoxContainer, ui: VillageUI, item: ItemData) -> void:
	var note:=ui.label("Stored in %s storage.\n%s\nSell price: $%s each." % [item.storage_category,ui.item_source(item.item_id),item.sell_price],13,ui.INK)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.get_meta("store_details").add_child(note)

static func description(data: BuildingData, catalog: GameCatalog) -> String:
	var ids: Array[String] = []
	var fixed := {"cow_barn":"milk", "goat_barn":"milk", "sheep_barn":"wool", "chicken_coop":"eggs", "turkey_home":"turkey_meat", "tidal_mill":"energy", "drinking_well":"well_water"}
	if fixed.has(data.building_type):
		ids.append(fixed[data.building_type])
	elif data is CropData and data.produced_item != null:
		ids.append(data.produced_item.item_id)
	else:
		for recipe: RecipeData in data.recipes:
			for id: String in recipe.outputs:
				if id not in ids: ids.append(id)
		if ids.is_empty() and not data.recipe_output.is_empty(): ids.append(data.recipe_output)
	var names: Array[String] = []
	for id in ids:
		var item := catalog.item_for(id)
		names.append(item.display_name if item != null else id.replace("_", " ").capitalize())
	return "\n".join(names)

static func attach(body: VBoxContainer, ui: VillageUI, data: BuildingData) -> void:
	var products := description(data, ui.catalog)
	if products.is_empty(): return
	var note:=ui.label(products,13,ui.INK)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.get_meta("store_details").add_child(note)
