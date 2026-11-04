extends Resource
class_name GameCatalog

@export var buildings: Array[BuildingData] = []
@export var produce: Array[ItemData] = []
var _items_by_id: Dictionary = {}
var _indexed_produce_size := -1

func building_for(type: String) -> BuildingData:
	var normalized := "cow_shed" if type == "cow" else type.replace("_", "-") if type == "mud_road" else type
	for data: BuildingData in buildings:
		if data.building_type == normalized:
			return data
	return null

func item_for(id: String) -> ItemData:
	# Catalog data is shared by many storage checks; rebuild when content is extended.
	if _indexed_produce_size != produce.size():
		_items_by_id.clear()
		for item: ItemData in produce:
			if item != null: _items_by_id[item.item_id] = item
		_indexed_produce_size = produce.size()
	var item: ItemData = _items_by_id.get(id)
	if item != null and item.item_id == id: return item
	return null

func validate() -> Array[String]:
	_indexed_produce_size = -1
	var errors: Array[String] = []
	var item_ids: Dictionary = {}
	var building_ids: Dictionary = {}
	for item: ItemData in produce:
		if item == null:
			errors.append("Catalog contains an empty item")
			continue
		if item.item_id.is_empty() or item_ids.has(item.item_id): errors.append("Missing or duplicate item ID: " + item.item_id)
		item_ids[item.item_id] = true
		if item.sell_price < 0 or item.buy_price < 0: errors.append("Negative item price: " + item.item_id)
		if item.storage_category not in ["crops", "dairy", "wood", "energy"]: errors.append("Unknown storage category: " + item.item_id)
	for building: BuildingData in buildings:
		if building == null:
			errors.append("Catalog contains an empty building")
			continue
		var id := building.building_type
		if id.is_empty() or building_ids.has(id): errors.append("Missing or duplicate building ID: " + id)
		building_ids[id] = true
		if building.building_scene == null: errors.append("Missing building scene: " + id)
		if building.footprint.x < 1 or building.footprint.y < 1: errors.append("Invalid building footprint: " + id)
		if building.build_cost < 0: errors.append("Negative building price: " + id)
		if building.storage_slots < 0 or (building.storage_slots > 0 and building.storage_category not in ["crops", "dairy", "wood", "energy"]): errors.append("Invalid storage definition: " + id)
		if building is CropData:
			if building.growth_time <= 0 or building.harvest_amount < 1: errors.append("Invalid crop growth or yield: " + id)
			if building.produced_item == null or not item_ids.has(building.produced_item.item_id): errors.append("Crop output is absent from item catalog: " + id)
			if building.visual_profile != null and not building.visual_profile.stage_scenes.is_empty():
				if building.visual_profile.stage_scenes.size() != 4 or building.visual_profile.stage_scenes.has(null): errors.append("Crop needs four valid stage scenes: " + id)
		for item_id: String in building.resource_costs:
			if not item_ids.has(item_id) or int(building.resource_costs[item_id]) < 0: errors.append("Invalid building material " + item_id + ": " + id)
		var recipes_seen: Dictionary = {}
		for recipe: RecipeData in building.recipes:
			if recipe == null:
				errors.append("Empty recipe: " + id)
				continue
			if recipe.recipe_id.is_empty() or recipes_seen.has(recipe.recipe_id): errors.append("Missing or duplicate recipe ID: " + id)
			recipes_seen[recipe.recipe_id] = true
			if recipe.duration <= 0 or recipe.outputs.is_empty(): errors.append("Invalid recipe duration or output: " + recipe.recipe_id)
			for goods: Dictionary in [recipe.inputs, recipe.outputs]:
				for item_id: String in goods:
					if not item_ids.has(item_id) or int(goods[item_id]) < 1: errors.append("Invalid recipe item " + item_id + ": " + recipe.recipe_id)
	return errors
