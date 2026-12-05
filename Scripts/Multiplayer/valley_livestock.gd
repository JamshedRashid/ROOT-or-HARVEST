extends RefCounted
## Friends' Valley animal cycles. All mutations execute on the host.
const TYPES := ["cow_shed", "goat_shed", "chicken_coop", "sheep_pen", "turkey_ranch", "pigeon_loft", "turkey_home"]

static func animal(building: Building) -> bool:
	return building != null and (building is MilkCow or building.get_building_type() in TYPES)

static func enabled(building: Building) -> bool:
	if not animal(building) or not building.is_inside_tree(): return false
	var save: Node = building.get_parent().get_node("SaveManager")
	return save.world_kind == "friends_valley" and bool(save.room_metadata.get("personal_mode", false))

static func requirement(building: Building) -> int:
	return building.needed() if building is YardCoop else int(building.cow_count > 0) if building is CowBarn else 1

static func fixed_recipe(building: ProductionBuilding) -> Dictionary:
	if not building.building_data.recipes.is_empty():
		var recipe: RecipeData = building.building_data.recipes[0]
		return {"id":recipe.recipe_id,"inputs":{"animal_feed":1,"well_water":1},"outputs":recipe.outputs.duplicate(true),"duration":recipe.duration,"alternatives":{}}
	return {"id":"default","inputs":{"animal_feed":1,"well_water":1},"outputs":{building.building_data.recipe_output:building.building_data.recipe_quantity},"duration":building.building_data.production_seconds,"alternatives":{}}

static func migrate_orders(building: ProductionBuilding) -> bool:
	if building.manual_orders.is_empty(): return true
	var world: Node = building.get_parent()
	var economy := world.get_node_or_null("ValleyEconomy") as ValleyEconomy
	if economy == null or not economy.is_node_ready(): return false
	var accounts: Dictionary = economy.data().accounts
	var before_accounts: Dictionary = accounts.duplicate(true)
	var before_orders: Array = building.manual_orders.duplicate(true)
	var before_batch: Dictionary = building.batch.duplicate(true)
	var bank: Node = world.get_node("Inventory")
	var before_resources: Dictionary = bank.resources.duplicate(true)
	for order: Dictionary in building.manual_orders:
		var identity := str(order.get("identity",""))
		var goods: Dictionary = order.get("supplies",{}).duplicate(true)
		if order.state == "done": goods = order.get("outputs",{}).duplicate(true)
		elif order.state == "cooking" and not building.batch.is_empty():
			goods.clear()
			building.batch["legacy_owner"] = identity
			var inputs: Dictionary = building.batch.get("inputs",{}).duplicate(true)
			for id: String in inputs:
				var keep := mini(1,int(inputs[id])) if id in ["animal_feed","well_water"] else 0
				if int(inputs[id]) > keep: goods[id] = int(inputs[id])-keep
				if keep > 0: inputs[id] = keep
				else: inputs.erase(id)
			building.batch["inputs"] = inputs
		if accounts.has(identity):
			for id: String in goods: accounts[identity].inventory[id] = int(accounts[identity].inventory.get(id,0))+int(goods[id])
		else:
			for id: String in goods: bank.resources[id] = int(bank.resources.get(id,0))+int(goods[id])
	building.manual_orders.clear()
	if not world.get_node("SaveManager").save_game():
		building.manual_orders = before_orders
		building.batch = before_batch
		economy.data().accounts = before_accounts
		bank.resources = before_resources
		return false
	publish_soon(building)
	return true

static func busy(building: Building) -> bool:
	if building is MilkCow: return building.feed_reserved or building.milk_ready
	return not building.batch.is_empty() or not building.pending_outputs.is_empty()

static func missing(building: Building, water: bool) -> int:
	if busy(building): return 0
	return maxi(0, requirement(building) - (building.drinking_water if water else building.feed_stock))

static func distance(a: Building, b: Building) -> int:
	var af := a.building_data.footprint
	var bf := b.building_data.footprint
	var dx := maxi(0, maxi(a.grid_position.x-b.grid_position.x-bf.x+1, b.grid_position.x-a.grid_position.x-af.x+1))
	var dz := maxi(0, maxi(a.grid_position.y-b.grid_position.y-bf.y+1, b.grid_position.y-a.grid_position.y-af.y+1))
	return maxi(dx, dz)

static func assigned(source: Building, recipient: Building) -> bool:
	return allocations(source.get_parent(),source.building_data,source.grid_position).has(recipient)

static func allocations(world: Node, data: BuildingData, cell: Vector2i) -> Array[Building]:
	var candidates: Array[Building] = []
	if not data.drinking_water_source: return candidates
	var radius: int = data.animal_supply_radius
	if radius < 0: radius = 3 if data.drinking_water_source else 2
	var distances := {}
	for node: Node in world.get_children():
		if not node is Building or not enabled(node) or not node.is_operational() or not node.road_access_active(): continue
		var bf: Vector2i = node.building_data.footprint
		var dx := maxi(0,maxi(cell.x-node.grid_position.x-bf.x+1,node.grid_position.x-cell.x-data.footprint.x+1))
		var dz := maxi(0,maxi(cell.y-node.grid_position.y-bf.y+1,node.grid_position.y-cell.y-data.footprint.y+1))
		var gap := maxi(dx,dz)
		if gap <= radius:
			candidates.append(node)
			distances[node] = gap
	candidates.sort_custom(func(a: Building, b: Building) -> bool:
		var da: int = distances[a]
		var db: int = distances[b]
		if da != db: return da < db
		if a.grid_position.x != b.grid_position.x: return a.grid_position.x < b.grid_position.x
		return a.grid_position.y < b.grid_position.y)
	candidates.resize(mini(clampi(data.animal_supply_limit,0,3),candidates.size()))
	return candidates

static func take_feed(mill: ProductionBuilding) -> bool:
	if int(mill.pending_outputs.get("animal_feed",0)) > 0:
		mill.pending_outputs.animal_feed = int(mill.pending_outputs.animal_feed)-1
		if mill.pending_outputs.animal_feed == 0: mill.pending_outputs.erase("animal_feed")
		return true
	for index in range(mill.manual_orders.size()):
		var order: Dictionary = mill.manual_orders[index]
		if order.state != "done" or int(order.outputs.get("animal_feed",0)) <= 0: continue
		order.outputs.animal_feed = int(order.outputs.animal_feed)-1
		if order.outputs.animal_feed == 0: order.outputs.erase("animal_feed")
		if order.outputs.is_empty(): mill.manual_orders.remove_at(index)
		return true
	return false

static func publish_soon(building: Building) -> void:
	var server := building.get_parent().get_parent() as ValleyNetwork
	if server != null and server.server_mode: server.snapshot_tick = 2.0

## Called only inside the existing confirmed, saved removal transaction.
static func settle_legacy_orders(building: ProductionBuilding) -> void:
	if not enabled(building) or not building.get_parent().get_node("SaveManager").authoritative: return
	for order: Dictionary in building.manual_orders:
		var account := ValleyPersonalRules.account(building.get_parent(),str(order.identity))
		var goods: Dictionary = order.get("supplies",{}).duplicate(true)
		if order.state == "done": goods = order.get("outputs",{}).duplicate(true)
		elif order.state == "cooking":
			goods = building.batch.get("inputs",{}).duplicate(true)
			building.batch.clear()
		for id: String in goods: account.inventory[id] = int(account.inventory.get(id,0))+int(goods[id])
	building.manual_orders.clear()

static func supply(building: Building) -> void:
	if not enabled(building) or busy(building) or not building.is_operational() or not building.road_access_active(): return
	var save: Node = building.get_parent().get_node("SaveManager")
	if not save.authoritative or save.loading: return
	for node: Node in building.get_parent().get_children():
		if not node is Building or not node.is_operational() or not node.road_access_active(): continue
		var water: bool = node.building_data.drinking_water_source
		if not water: continue # Feed is collected and delivered manually.
		var old_source_key: String = node.livestock_source_key
		var key: String = old_source_key if not old_source_key.is_empty() else "%s:%s,%s" % ["water" if water else "feed",node.grid_position.x,node.grid_position.y]
		if building.livestock_suppliers.has(key) or missing(building,water) == 0 or not assigned(node,building): continue
		var old_orders: Array = []
		var old_outputs: Dictionary = {}
		if not water:
			if not node is ProductionBuilding: continue
			old_orders = node.manual_orders.duplicate(true)
			old_outputs = node.pending_outputs.duplicate(true)
			if not take_feed(node): continue
		node.livestock_source_key = key
		building.livestock_suppliers[key] = true
		if water: building.drinking_water += 1
		else: building.feed_stock += 1
		if not save.save_game():
			node.livestock_source_key = old_source_key
			if not water:
				node.manual_orders = old_orders
				node.pending_outputs = old_outputs
			building.livestock_suppliers.erase(key)
			if water: building.drinking_water -= 1
			else: building.feed_stock -= 1
			return
		publish_soon(building)

static func tick(building: Building, delta: float) -> void:
	var save: Node = building.get_parent().get_node("SaveManager")
	if not save.authoritative or save.loading: return
	var economy := building.get_parent().get_node_or_null("ValleyEconomy") as ValleyEconomy
	if economy == null or not economy.is_node_ready(): return
	if building is ProductionBuilding:
		building.enabled = true
		if not migrate_orders(building): return
	if not building.is_operational() or not building.road_access_active(): return
	if not building.get_parent().get_node("BuildingPlacement").session_buildings.is_empty(): return
	building.livestock_scan_clock -= delta
	if building.livestock_scan_clock <= 0:
		supply(building)
		building.livestock_scan_clock = 0.25
	if not busy(building):
		var count := requirement(building)
		if building.feed_stock < count or building.drinking_water < count: return
		building.feed_stock -= count
		building.drinking_water -= count
		if building is MilkCow: building.feed_reserved = true
		else:
			building.batch = building.active_recipe().duplicate(true)
			building.batch["inputs"] = {"animal_feed": count, "well_water": count}
			building.batch["elapsed"] = 0.0
			building.batch["output"] = str(building.batch.outputs.keys()[0])
			building.batch["quantity"] = int(building.batch.outputs[building.batch.output])
			building.batch["livestock_cycle"] = true
		if not save.save_game():
			building.feed_stock += count
			building.drinking_water += count
			if building is MilkCow: building.feed_reserved = false
			else: building.batch.clear()
		else: publish_soon(building)
		return
	if building is MilkCow:
		if building.milk_ready: return
		building.milk_progress = minf(building.milk_interval,building.milk_progress+delta)
		if building.milk_progress >= building.milk_interval:
			building.milk_ready = true
			if not save.save_game(): building.milk_ready = false
			else: publish_soon(building)
	else:
		if building.batch.is_empty(): return
		building.batch.elapsed = minf(float(building.batch.duration),float(building.batch.elapsed)+delta)
		if float(building.batch.elapsed) < float(building.batch.duration): return
		var previous: Dictionary = building.batch.duplicate(true)
		var owner := str(building.batch.get("legacy_owner",""))
		var accounts: Dictionary = building.get_parent().get_node("ValleyEconomy").data().accounts
		var old_inventory: Dictionary = accounts[owner].inventory.duplicate(true) if accounts.has(owner) else {}
		if not owner.is_empty() and accounts.has(owner):
			for id: String in building.batch.outputs: accounts[owner].inventory[id] = int(accounts[owner].inventory.get(id,0))+int(building.batch.outputs[id])
		else: building.pending_outputs = building.batch.outputs.duplicate(true)
		building.batch.clear()
		if not save.save_game():
			if accounts.has(owner): accounts[owner].inventory = old_inventory
			building.pending_outputs.clear()
			building.batch = previous
		else: publish_soon(building)
