extends RefCounted
class_name ContentCardDetails

static func attach_item(body: VBoxContainer, ui: VillageUI, item: ItemData) -> void:
	var note:=ui.label("Stored in %s storage.\n%s\nSell price: $%s each." % [item.storage_category,ui.item_source(item.item_id),item.sell_price],13,ui.INK)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.get_meta("store_details").add_child(note)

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
	var note:=ui.label(description(data,ui.catalog),13,ui.INK)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.get_meta("store_details").add_child(note)
