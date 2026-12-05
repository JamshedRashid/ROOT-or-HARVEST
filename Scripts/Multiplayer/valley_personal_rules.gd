extends RefCounted
class_name ValleyPersonalRules

const ROLES := ["farmer", "woodcutter", "builder", "dairy"]

static func enabled(world: Node) -> bool:
	return bool(world.get_node("SaveManager").room_metadata.get("personal_mode", false))

static func store_role(data: BuildingData) -> String:
	if data.building_type=="drinking_well":return "builder"
	if data.building_type in ["garden_beehive","farm_scarecrow"]:return "farmer"
	if data.building_type=="farm_stool":return "dairy"
	if data.menu_category == "Trees" or data.storage_category == "wood": return "woodcutter"
	if data.worker_role in ["farmer", "woodcutter", "dairy"]: return data.worker_role
	if data.building_type == "silo": return "farmer"
	if data.building_type == "dairy_workshop": return "dairy"
	if data is CropData: return "farmer"
	if data.menu_category == "Livestock": return "dairy"
	return "builder"

static func allowed(data: BuildingData, role: String) -> bool:
	return data != null and role in ROLES and store_role(data) == role

static func purchase_problem(data: BuildingData, wallet: Dictionary) -> String:
	if data == null: return "Select an item first."
	if preload("res://Scripts/Persistence/livestock_barn_migration.gd").TYPES.has(data.building_type):return "Choose an empty animal barn or Turkey Home, then buy animals separately."
	if not allowed(data, str(wallet.get("role", ""))): return "Your profession cannot buy this item."
	if int(wallet.get("money", 0)) < data.build_cost: return "Your wallet needs $%s more." % (data.build_cost - int(wallet.get("money", 0)))
	var missing: Array[String] = []
	for id: String in data.resource_costs:
		var held: int = wallet.get("inventory", {}).get(id, 0)
		var needed := int(data.resource_costs[id]) - held
		if needed > 0: missing.append("%s %s (have %s)" % [needed, id.replace("_", " "), held])
	return "Backpack needs " + ", ".join(missing) + ". Get supplies from a colleague or the village bank." if not missing.is_empty() else ""

static func placement_problem(world: Node, person: Dictionary, data: BuildingData, cell: Vector2i, wallet: Dictionary, players: Array = [], turn: int = 0) -> String:
	var purchase_error := purchase_problem(data, wallet)
	if not purchase_error.is_empty(): return purchase_error
	var footprint := Vector2i(data.footprint.y, data.footprint.x) if turn % 2 else data.footprint
	if person.get("position", []).size() != 2: return "Waiting for your player position"
	if not near(world, person, cell, footprint): return "Walk closer to the placement location."
	var grid: GridManager = world.get_node("GridManager")
	if not grid.is_inside_grid(cell): return "Choose land inside the village boundary."
	if not grid.can_place_footprint(cell, footprint): return "This space is blocked or outside the village. Choose clear land."
	var work: FarmWork = world.get_node("FarmWork")
	var access: String = work.placement_problem(cell, footprint, data.building_type)
	if not access.is_empty(): return access
	if data.road_required and not grid.has_adjacent_road(cell, footprint): return "Build an adjacent road first."
	if not data.is_road and not data.walkable_ground_cover:
		for other: Dictionary in players:
			var position: Array = other.get("position", [])
			if position.size() == 2 and preload("res://Scripts/Multiplayer/valley_motion.gd").overlaps_placement(grid,cell,footprint,Vector3(position[0],0,position[1])): return "Too close to a villager · Move away before placing."

	return ""

static func account(world: Node, identity: String) -> Dictionary:
	var person: Dictionary = world.get_node("ValleyEconomy").data().accounts[identity]
	if not person.has("inventory"): person["inventory"] = {}
	return person

static func removal_profession_problem(data: BuildingData, role: String) -> String:
	if data == null: return "This item is unavailable."
	if allowed(data,role): return ""
	var required := store_role(data)
	return "Removal needs the " + ("Dairy Farmer" if required == "dairy" else required.capitalize()) + " profession."

static func near(world: Node, person: Dictionary, cell: Vector2i, footprint: Vector2i = Vector2i.ONE) -> bool:
	var grid: GridManager = world.get_node("GridManager")
	var position := Vector3(float(person.position[0]), 0, float(person.position[1]))
	for occupied: Vector2i in grid.get_footprint_cells(cell, footprint):
		var target := grid.grid_to_world(occupied)
		target.y = 0
		if target.distance_to(position) <= 10.0: return true
	return false

static func commit(world: Node, previous: Dictionary) -> bool:
	var save: Node = world.get_node("SaveManager")
	if save.save_game(): return true
	save.load_data(previous)
	return false

static func build(world: Node, person: Dictionary, type: String, cell: Vector2i, turn: int = 0) -> String:
	var save: Node = world.get_node("SaveManager")
	var data: BuildingData = save.get_building_data(type)
	var wallet := account(world, person.identity)
	var placement_error := placement_problem(world, person, data, cell, wallet, world.get_parent().rooms[save.room_id].players.values(), turn)
	if not placement_error.is_empty(): return placement_error
	var candidate := data.building_scene.instantiate() as Building
	candidate.building_data = data
	var services: SoloServices = world.get_node("SoloServices")
	var needs_builder := services.construction.needs_builder(candidate)
	candidate.free()
	if needs_builder and services.yard() == null: return "Build a roadside Builder Hut first."
	var previous: Dictionary = save.capture_state()
	wallet.money = int(wallet.money) - data.build_cost
	for id: String in data.resource_costs: wallet.inventory[id] = int(wallet.inventory.get(id, 0)) - int(data.resource_costs[id])
	var building: Building = save.create_building(data, cell, {"orientation": turn})
	if building == null:
		save.load_data(previous)
		return "Placement failed; your wallet and materials were restored."
	if not save.room_metadata.has("owners"): save.room_metadata["owners"] = {}
	save.room_metadata.owners["%s,%s" % [cell.x, cell.y]] = person.identity
	services.construction.enqueue(building, "")
	wallet.missions["placed:" + str(wallet.role)] = int(wallet.missions.get("placed:" + str(wallet.role), 0)) + 1
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(wallet, str(wallet.get("equipped", ""))): wallet["equipped"] = ""
	if not commit(world, previous): return "Could not save placement; all costs were restored."
	preload("res://Scripts/VFX/village_vfx.gd").burst(world,world.get_node("FarmWork").world(cell),"dust")
	if building is Crop and not building is WoodTree:
		var motion = preload("res://Scripts/Multiplayer/valley_motion.gd")
		motion.start_work(person, "Farm_PlantSeed", building.global_position, motion.PLANT_SECONDS)
	return "Placed " + data.display_name + " using your personal wallet and materials."

static func shared_harvest(building: Building) -> bool:
	return building is Crop or building is WoodTree

static func gather(world: Node, person: Dictionary, cell: Vector2i) -> String:
	var grid: GridManager = world.get_node("GridManager")
	var building: Building = grid.get_building(cell)
	var wallet := account(world, person.identity)
	var work: FarmWork = world.get_node("FarmWork")
	if building == null or not work.ready(building) or not near(world, person, building.grid_position, building.building_data.footprint): return "Approach a ready crop, tree, animal or workshop."
	if building is ProductionBuilding and building.manual_mode():
		return preload("res://Scripts/Multiplayer/valley_manual_production.gd").transfer(world,person,cell,"collect","",0)
	var required := store_role(building.building_data)
	if str(wallet.role) != required: return "Your profession cannot collect this product."
	var save: Node = world.get_node("SaveManager")
	var owner: String = save.room_metadata.get("owners", {}).get("%s,%s" % [building.grid_position.x, building.grid_position.y], "")
	if not shared_harvest(building) and not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building) and not owner.is_empty() and owner != str(person.identity): return "This production belongs to another player."
	if work.claims.has(building.get_instance_id()): return "This resource is already reserved."
	var goods: Dictionary = building.pending_outputs.duplicate(true) if building is ProductionBuilding else world.get_node("Inventory").harvest_goods(building)
	if goods.is_empty(): return "No products are ready."
	var previous: Dictionary = save.capture_state()
	var collected := false
	if building is Crop: collected = building.try_harvest()
	elif building is WoodTree: collected = building.try_chop() > 0
	elif building is MilkCow: collected = building.try_collect_milk()
	elif building is ProductionBuilding:
		goods = building.collect_worker_output()
		collected = not goods.is_empty()
	if not collected: return "This product has already been collected."
	wallet.missions["collected-role:" + str(wallet.role)] = int(wallet.missions.get("collected-role:" + str(wallet.role), 0)) + int(goods.values().reduce(func(total: int, value: Variant): return total + int(value), 0))
	for id: String in goods:
		wallet.inventory[id] = int(wallet.inventory.get(id, 0)) + int(goods[id])
		wallet.missions["collected:" + id] = int(wallet.missions.get("collected:" + id, 0)) + int(goods[id])
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(wallet, str(wallet.get("equipped", ""))): wallet["equipped"] = ""
	if not commit(world, previous): return "Collection could not be saved; products were restored."
	preload("res://Scripts/VFX/village_vfx.gd").burst(world,work.world(cell),"wood" if building is WoodTree else "dust")
	var motion = preload("res://Scripts/Multiplayer/valley_motion.gd")
	if building is WoodTree and str(wallet.role) == "woodcutter":
		motion.start_action(person, "TreeChopping")
	elif building is Crop or building is MilkCow or preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building):
		motion.start_action(person, "Farm_Harvest")
	var summary: Array[String] = []
	for id: String in goods: summary.append("%s %s" % [goods[id], id.replace("_", " ")])
	return "Collected: " + ", ".join(summary)

static func transact(world: Node, person: Dictionary, action: String, item_id: String, amount: int, recipient: String = "") -> String:
	if amount <= 0 or amount > 100000: return "Enter a positive amount up to 100000."
	var save: Node = world.get_node("SaveManager")
	var wallet := account(world, person.identity)
	var bank: Node = world.get_node("Inventory")
	var catalog: GameCatalog = world.get_node("BuildingPlacement").catalog
	var item: ItemData = catalog.item_for(item_id)
	var previous: Dictionary = save.capture_state()
	match action:
		"deposit":
			if int(wallet.money) < amount: return "Your wallet does not have enough money."
			wallet.money = int(wallet.money) - amount
			bank.add_money(amount)
			wallet.missions["deposited"] = int(wallet.missions.get("deposited", 0)) + amount
		"withdraw":
			if str(person.identity) != str(save.room_metadata.get("owner", "")): return "Only the village creator may withdraw bank funds."
			if not bank.has_enough_money(amount): return "The village bank does not have enough money."
			bank.spend_money(amount)
			wallet.money = int(wallet.money) + amount
		"allocate_money", "allocate_goods":
			if str(person.identity) != str(save.room_metadata.get("owner", "")): return "Only the village creator may allocate shared supplies."
			var accounts: Dictionary = world.get_node("ValleyEconomy").data().accounts
			if not accounts.has(recipient) or recipient.begins_with("npc:"): return "Choose a player account."
			var target := account(world, recipient)
			if action == "allocate_money":
				if not bank.has_enough_money(amount): return "The village bank does not have enough money."
				bank.spend_money(amount)
				target.money = int(target.money) + amount
			else:
				if item == null or bank.get_resource_amount(item_id) < amount: return "The village does not have enough of that supply."
				bank.remove_resource(item_id, amount)
				target.inventory[item_id] = int(target.inventory.get(item_id, 0)) + amount
		"sell", "supply":
			if item == null or int(wallet.inventory.get(item_id, 0)) < amount: return "Your inventory does not have those goods."
			if action == "sell":
				if not item_allowed(catalog, str(wallet.role), item_id): return "Your profession cannot sell these goods."
				if item.sell_price <= 0: return "This product cannot be sold."
				var boat: TradeBoat = world.get_node("TradeBoat")
				if boat.state != "IDLE": return "Boatman is away. Wait until the shared boat returns."
				if amount > boat.capacity(): return "One boat trip carries up to %s goods." % boat.capacity()
				boat.personal_owner = str(person.identity)
				boat.personal_role = str(wallet.role)
				boat.trade_mode = "sell"
				boat.purchase_cost = 0
				boat.personal_cargo_limit = 0
				boat.valley_task = ""
				boat.item_id = item_id
				boat.quantity = amount
				boat.revenue = item.sell_price * amount
				boat.state = "LOADING"
				boat.elapsed = 0
			else:
				if not preload("res://Scripts/Multiplayer/valley_storage.gd").deposit_role(item, str(wallet.role)): return "Only Farmers store crops; only Woodcutters store wood."
				if not bank.can_store({item_id: amount}): return "Village storage is full."
				bank.add_resource(item_id, amount)
				wallet.missions["supplied:" + item_id] = int(wallet.missions.get("supplied:" + item_id, 0)) + amount
			wallet.inventory[item_id] = int(wallet.inventory[item_id]) - amount
		_:
			return "Unknown inventory or banking action."
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(wallet, str(wallet.get("equipped", ""))): wallet["equipped"] = ""
	if not commit(world, previous): return "Could not save transaction; balances and goods were restored."
	if action == "sell":
		var boat: TradeBoat = world.get_node("TradeBoat")
		boat.changed.emit()
		boat.update_visual(0)
		return "Boatman is loading your goods. Proceeds go to your wallet when the sale finishes."
	return "Transaction saved."

static func item_allowed(catalog: GameCatalog, role: String, id: String) -> bool:
	for data: BuildingData in catalog.buildings:
		if not allowed(data, role): continue
		if data is CropData and data.produced_item != null and data.produced_item.item_id == id: return true
		if role == "woodcutter" and id == "wood": return true
		if role == "dairy" and id in ["milk", "eggs", "goat_milk", "wool"]: return true
		for recipe: RecipeData in data.recipes:
			if recipe.outputs.has(id): return true
	return false
