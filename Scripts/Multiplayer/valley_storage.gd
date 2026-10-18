extends RefCounted
## Shared category pools use the existing Inventory and its storage reservations.
static func is_storage(building: Building) -> bool:
	return is_instance_valid(building) and not building.is_queued_for_deletion() and building.building_data != null and building.building_data.storage_slots > 0 and building.building_data.storage_category in ["crops", "wood", "dairy"]

static func accepts(building: Building, item: ItemData) -> bool:
	return is_storage(building) and item != null and item.storage_category == building.building_data.storage_category and (building.building_data.storage_allowed_items.is_empty() or building.building_data.storage_allowed_items.has(item.item_id))

static func deposit_role(item: ItemData, role: String) -> bool:
	return (role == "farmer" if item.storage_category == "crops" else role == "woodcutter" if item.storage_category == "wood" else true)

static func transfer(world: Node, person: Dictionary, cell: Vector2i, expected_type: String, operation: String, item_id: String, amount: int) -> String:
	var save: Node = world.get_node("SaveManager")
	if not save.authoritative or save.world_kind != "friends_valley": return "Storage is managed by the village host."
	if amount < 0: return "Choose a non-negative quantity; selected transfers need at least one item."
	if operation not in ["store_selected", "store_all", "take_selected", "take_all"]: return "Unknown storage action."
	var building: Building = world.get_node("GridManager").get_building(cell)
	if not is_storage(building) or building.get_building_type() != expected_type or not building.is_operational(): return "This storage is unavailable."
	if not ValleyPersonalRules.near(world, person, building.grid_position, building.building_data.footprint): return "Walk closer to the storage building."
	var storing := operation.begins_with("store")
	if storing and not building.road_access_active(): return "Connect this storage to a road before storing goods."
	var account := ValleyPersonalRules.account(world, str(person.identity))
	var bank: Node = world.get_node("Inventory")
	var catalog: GameCatalog = world.get_node("BuildingPlacement").catalog
	var source: Dictionary = account.inventory if storing else bank.resources
	var destination: Dictionary = bank.resources if storing else account.inventory
	var batch: Dictionary = {}
	if operation.ends_with("_selected"):
		var item := catalog.item_for(item_id)
		if not accepts(building, item): return "That item belongs in a different storage category."
		if storing and not deposit_role(item, str(account.role)): return "Only Farmers store crops; only Woodcutters store wood."
		if amount <= 0 or amount > int(source.get(item_id, 0)): return "Choose a positive quantity no larger than the available stock."
		batch[item_id] = amount
	else:
		for id: String in source:
			var item := catalog.item_for(id)
			if accepts(building, item) and int(source[id]) > 0 and (not storing or deposit_role(item, str(account.role))): batch[id] = int(source[id])
		if batch.is_empty(): return "No eligible goods are available for this storage."
	for id: String in batch:
		if int(destination.get(id, 0)) < 0 or int(batch[id]) > 9223372036854775807 - int(destination.get(id, 0)): return "The transfer cannot be represented safely."
	if storing:
		var kind: String = building.building_data.storage_category
		var remaining := maxi(0, int(bank.storage_capacity(kind)) - int(bank.storage_used(kind)) - int(bank.storage_reserved(kind)))
		for value: Variant in batch.values():
			if int(value) > remaining: return "Shared storage is full. Nothing was moved."
			remaining -= int(value)
	if storing and not bank.can_store(batch): return "Shared storage is full. Choose a smaller quantity or build more capacity. Nothing was moved."
	var before_personal: Dictionary = account.inventory.duplicate(true)
	var before_shared: Dictionary = bank.resources.duplicate(true)
	var before_missions: Dictionary = account.missions.duplicate(true)
	var before_equipped: String = account.get("equipped", "")
	for id: String in batch:
		source[id] = int(source[id]) - int(batch[id])
		destination[id] = int(destination.get(id, 0)) + int(batch[id])
		if storing: account.missions["supplied:" + id] = int(account.missions.get("supplied:" + id, 0)) + int(batch[id])
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(account, str(account.get("equipped", ""))): account["equipped"] = ""
	# One durable snapshot contains both sides. No await allows interleaved withdrawals.
	if not save.save_game():
		account.inventory = before_personal
		bank.resources = before_shared
		account["equipped"] = before_equipped
		account.missions = before_missions
		return "Could not save the transfer. Nothing was moved; try again."
	for id: String in batch: bank.resource_changed.emit(id, int(bank.resources.get(id, 0)))
	var summary: Array[String] = []
	for id: String in batch: summary.append("%s %s" % [batch[id], catalog.item_for(id).display_name])
	return ("Stored" if storing else "Taken") + " · " + ", ".join(summary) + ". Transfer saved."
