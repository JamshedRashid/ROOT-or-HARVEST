extends RefCounted
class_name ValleyJobRequests

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyNetwork

func _init(context: ValleyNetwork) -> void:
	ctx = context

func request_gather(cell: Vector2i, request_id: int) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	person["swing"] = 0.35
	var world: Node3D = room.world
	var target: Building = world.get_node("GridManager").get_building(cell)
	if target != null and target.get_building_type() == "tidal_mill":
		var message := "Walk closer to the Tidal Mill."
		if ValleyPersonalRules.near(world, person, target.grid_position, target.building_data.footprint):
			message = target.collect(ValleyPersonalRules.account(world, person.identity).inventory)
		ctx.action_reply.rpc_id(sender, message)
		ctx.publish_world(code)
		return
	if ValleyPersonalRules.enabled(world):
		ctx.action_reply.rpc_id(sender, ValleyPersonalRules.gather(world, person, cell))
		ctx.publish_world(code)
		return
	var work: FarmWork = world.get_node("FarmWork")
	var economy: ValleyEconomy = world.get_node("ValleyEconomy")
	var role: String = economy.data().accounts[person.identity].role
	var building := work.grid.get_building(cell) as Building
	var position := Vector3(float(person.position[0]), work.height(), float(person.position[1]))
	if building != null:
		var required := "farmer" if building is Crop else "woodcutter" if building is WoodTree else "dairy" if building is MilkCow else "fisherman" if building is FishingPond else ""
		if economy.holder(required).is_empty(): role = required
	if building == null or not work.ready(building) or position.distance_to(building.global_position) > 7.5:
		ctx.action_reply.rpc_id(sender, "Stand beside a ready crop, tree, livestock pickup or pond.")
		return
	var inventory := world.get_node("Inventory")
	if not inventory.can_store(inventory.harvest_goods(building)):
		ctx.action_reply.rpc_id(sender, "Storage needs space · Sell or process goods before requesting this delivery.")
		return
	for worker: Node in ctx.get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != world or worker.role != role or not work.eligible(worker, building): continue
		if not worker.cargo.is_empty() or worker.state not in ["RESTING", "RETURNING"] or is_instance_valid(worker.preferred_job): continue
		if work.claims.has(building.get_instance_id()) or work.route(worker.global_position, work.access_cells(building)).is_empty(): continue
		var task_id := str(person.identity) + ":" + str(person.nonce) + ":" + str(request_id)
		if not economy.reserve(person.identity, task_id, role, "Gather and deliver " + building.building_data.display_name):
			ctx.action_reply.rpc_id(sender, "The vault cannot reserve the labor fee, or you already have a task.")
			return
		worker.valley_task = task_id
		worker.preferred_job = building
		worker.scan_remaining = 0
		if not world.get_node("SaveManager").save_game():
			worker.valley_task = ""
			worker.preferred_job = null
			economy.cancel(task_id)
			ctx.action_reply.rpc_id(sender, "The job could not be saved. The fee was returned.")
			return
		person.interactions += 1
		ctx.action_reply.rpc_id(sender, "Job accepted · $10 reserved · Labor recipient shown in the vault ledger after home delivery.")
		ctx.publish_world(code)
		return
	ctx.action_reply.rpc_id(sender, "Select the matching profession and wait for its worker to finish the current delivery.")

func commission(project: String, request_id: int) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	if ValleyPersonalRules.enabled(room.world):
		ctx.action_reply.rpc_id(sender, "Use your profession store and personal inventory in this Wi-Fi village.")
		return
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	var role := "trader" if project == "repair" else "builder"
	var services: SoloServices = room.world.get_node("SoloServices")
	if not services.available(project) or project != "dock":
		ctx.action_reply.rpc_id(sender, "This project is unavailable. Build a roadside builder courtyard or finish the current job.")
		return
	var task_id := str(person.identity) + ":" + str(person.nonce) + ":" + str(request_id)
	if not economy.reserve(person.identity, task_id, role, "Complete " + project):
		ctx.action_reply.rpc_id(sender, "Select the matching profession, finish your job, and check the vault's quoted fee.")
		return
	if not services.start_project(project, task_id):
		economy.cancel(task_id)
		ctx.action_reply.rpc_id(sender, "Project declined. The reserved fee was returned.")
		return
	ctx.action_reply.rpc_id(sender, "Project accepted · Labor paid after completion.")
	ctx.publish_world(code)

func trade(item_id: String, amount: int, offer: String, buying: bool, request_id: int) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	if ValleyPersonalRules.enabled(room.world):
		ctx.action_reply.rpc_id(sender, "Use your profession store and personal inventory in this Wi-Fi village.")
		return
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	if offer not in ["wholesale", "demand"]: return
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	var catalog: GameCatalog = room.world.get_node("BuildingPlacement").catalog
	var item := catalog.item_for(item_id)
	var boat: TradeBoat = room.world.get_node("TradeBoat")
	if boat.state != "IDLE": return
	economy.prepare_personal_boat(person.identity)
	if item == null or amount <= 0 or amount > boat.capacity(): return
	var task_id := str(person.identity) + ":" + str(person.nonce) + ":" + str(request_id)
	if not economy.reserve(person.identity, task_id, "trader", ("Import " if buying else "Export ") + str(amount) + " " + item.display_name):
		ctx.action_reply.rpc_id(sender, "Select Boat Trader, finish your trip, and check the $25 service fee.")
		return
	var accepted := boat.order(item, amount, task_id) if buying else boat.dispatch(item, amount, offer, task_id)
	if not accepted:
		economy.cancel(task_id)
		ctx.action_reply.rpc_id(sender, "Trip declined · Service fee returned.")
	else: ctx.action_reply.rpc_id(sender, "Trip booked · Goods and proceeds belong to the vault · $25 pay after return.")
	ctx.publish_world(code)

func build(type: String, cell: Vector2i, request_id: int, turn: int = 0) -> void:
	if not ctx.server_mode or turn < 0 or turn > 3: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var world: Node3D = room.world
	if ValleyPersonalRules.enabled(world):
		ctx.action_reply.rpc_id(sender, ValleyPersonalRules.build(world, person, type, cell, turn))
		ctx.publish_world(code)
		return
	var economy: ValleyEconomy = world.get_node("ValleyEconomy")
	var save: Node = world.get_node("SaveManager")
	var grid: GridManager = world.get_node("GridManager")
	var work: FarmWork = world.get_node("FarmWork")
	var inventory: Node = world.get_node("Inventory")
	var data: BuildingData = world.get_node("BuildingPlacement").catalog.building_for(type)
	var footprint := Vector2i.ZERO if data == null else (Vector2i(data.footprint.y, data.footprint.x) if turn % 2 else data.footprint)
	if data == null or not grid.can_place_footprint(cell, footprint) or not work.placement_accessible(cell, footprint, type):
		ctx.action_reply.rpc_id(sender, "Choose clear land and keep entrances and workers safe.")
		return
	if data.road_required and not grid.has_adjacent_road(cell, footprint):
		ctx.action_reply.rpc_id(sender, "Build an adjacent road first.")
		return
	for other: Dictionary in room.players.values():
		if grid.get_footprint_cells(cell, footprint).has(grid.world_to_grid(Vector3(other.position[0], 0, other.position[1]))):
			ctx.action_reply.rpc_id(sender, "A villager is standing on that land.")
			return
	var services: SoloServices = world.get_node("SoloServices")
	var candidate := data.building_scene.instantiate() as Building
	candidate.building_data = data
	var requires_builder: bool = services.construction.needs_builder(candidate)
	candidate.free()
	var builder_access := services.yard() != null
	if not builder_access and data.is_road:
		# A new lane can bootstrap access beside an existing open hut.
		for item: Node in world.get_children():
			if not item is BuilderYard or not item.is_operational(): continue
			for occupied: Vector2i in grid.get_footprint_cells(item.grid_position, item.building_data.footprint):
				if (occupied - cell).length_squared() == 1: builder_access = true
	if requires_builder and not builder_access:
		ctx.action_reply.rpc_id(sender, "Build the first Builder Hut beside a road before requesting this construction.")
		return
	if not inventory.has_enough_money(data.build_cost + 60) or not inventory.has_resources(data.resource_costs):
		ctx.action_reply.rpc_id(sender, "The vault needs the displayed building materials, price and $60 labor.")
		return
	var task_id := str(person.identity) + ":" + str(person.nonce) + ":" + str(request_id)
	var before: Dictionary = economy.data().duplicate(true)
	if not economy.reserve(person.identity, task_id, "builder", "Build " + data.display_name):
		ctx.action_reply.rpc_id(sender, "Select Builder and finish your current job.")
		return
	inventory.spend_money(data.build_cost)
	inventory.spend_resources(data.resource_costs)
	var building: Building = save.create_building(data, cell, {"orientation": turn})
	if building == null:
		inventory.add_money(data.build_cost)
		inventory.refund_resources(data.resource_costs)
		economy.cancel(task_id)
		return
	if not save.room_metadata.has("owners"): save.room_metadata["owners"] = {}
	save.room_metadata.owners["%s,%s" % [cell.x, cell.y]] = person.identity
	var construction: BuildingConstruction = world.get_node("SoloServices").construction
	construction.enqueue(building, task_id)
	if building.construction.is_empty(): economy.complete(task_id)
	if not save.save_game():
		for occupied: Vector2i in grid.get_footprint_cells(cell, footprint): grid.occupied_positions.erase(occupied)
		building.queue_free()
		inventory.add_money(data.build_cost + 60)
		inventory.refund_resources(data.resource_costs)
		save.room_metadata.economy = before
		save.room_metadata.owners.erase("%s,%s" % [cell.x, cell.y])
		ctx.action_reply.rpc_id(sender, "Construction could not be saved · All costs returned.")
	else: ctx.action_reply.rpc_id(sender, "Construction queued · Materials reserved · $60 labor paid after completion." if not building.construction.is_empty() else "Building ready · $60 labor paid to your account.")
	ctx.publish_world(code)

func investigate(role: String) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	if ValleyPersonalRules.enabled(room.world):
		ctx.action_reply.rpc_id(sender, "Use your profession store and personal inventory in this Wi-Fi village.")
		return
	var accepted: bool = room.world.get_node("ValleyEconomy").investigate(room.players[sender].identity, role)
	ctx.action_reply.rpc_id(sender, "Village expert is investigating · Check shared notes in 15 seconds." if accepted else "This clue is already known, being investigated, or belongs to a connected profession.")
	ctx.publish_world(code)

func recipe(cell: Vector2i, id: String, request_id: int) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var building: Building = room.world.get_node("GridManager").get_building(cell)
	if building is ProductionBuilding and building.manual_mode():
		ctx.action_reply.rpc_id(sender, preload("res://Scripts/Multiplayer/valley_manual_production.gd").select(room.world,person,cell,id))
		ctx.publish_world(code)
		return
	if ValleyPersonalRules.enabled(room.world):
		var wallet := ValleyPersonalRules.account(room.world, person.identity)
		var owner: String = room.world.get_node("SaveManager").room_metadata.get("owners", {}).get("%s,%s" % [building.grid_position.x, building.grid_position.y], "") if building != null else ""
		if (not owner.is_empty() and owner != str(person.identity)) or building == null or not ValleyPersonalRules.allowed(building.building_data, str(wallet.role)) or not ValleyPersonalRules.near(room.world, person, building.grid_position, building.building_data.footprint):
			ctx.action_reply.rpc_id(sender, "Approach a workshop belonging to your profession.")
			return
	if building is ProductionBuilding:
		ctx.action_reply.rpc_id(sender, "Production recipe selected." if building.start_recipe(id) else "Recipe unavailable or could not be saved.")
		ctx.publish_world(code)

func demolish(cell: Vector2i, request_id: int, expected_token: String = "") -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var save: Node = room.world.get_node("SaveManager")
	var building: Building = room.world.get_node("GridManager").get_building(cell)
	if building == null: ctx.action_reply.rpc_id(sender, "This item has already been removed."); return
	var ownership_error := ValleyPersonalRules.removal_profession_problem(building.building_data, str(ValleyPersonalRules.account(room.world,str(person.identity)).get("role","")))
	if not ownership_error.is_empty():
		ctx.action_reply.rpc_id(sender, ownership_error)
		return
	if not expected_token.is_empty() and expected_token != str(building.get_instance_id()):
		ctx.action_reply.rpc_id(sender, "This item changed since you selected it. Review the new item before removing.")
		return
	if not ValleyPersonalRules.near(room.world, person, building.grid_position, building.building_data.footprint):
		ctx.action_reply.rpc_id(sender, "Walk closer before removing this item.")
		return
	var problem: String = room.world.get_node("BuildingPlacement").removal_problem(building)
	if not problem.is_empty(): ctx.action_reply.rpc_id(sender, problem); return
	for task_id: String in room.world.get_node("ValleyEconomy").data().tasks:
		var task: Dictionary = room.world.get_node("ValleyEconomy").data().tasks[task_id]
		if task.status == "working" and task_id != str(building.construction.get("task", "")):
			ctx.action_reply.rpc_id(sender, "Finish all reserved jobs before removing shared buildings.")
			return
	if building is FarmerHome and is_instance_valid(building.worker) and (not building.worker.cargo.is_empty() or building.worker.state != "RESTING"):
		ctx.action_reply.rpc_id(sender, "Wait for this worker to return home before removal.")
		return
	var previous: Dictionary = save.capture_state()
	var placement: Node = room.world.get_node("BuildingPlacement")
	placement.current_grid_position = cell
	placement.mouse_is_on_ground = true
	if previous.is_empty(): ctx.action_reply.rpc_id(sender, "Finish the current transaction before removing."); return
	placement.remove_building(false)
	if room.world.get_node("GridManager").get_building(cell) == building:
		ctx.action_reply.rpc_id(sender, "This item cannot be removed yet. Finish its current work first.")
		return
	save.room_metadata.get("owners", {}).erase("%s,%s" % [building.grid_position.x, building.grid_position.y])
	if not save.save_game():
		save.load_data(previous)
		ctx.action_reply.rpc_id(sender, "Removal could not be saved · The village was restored.")
	else: ctx.action_reply.rpc_id(sender, "Profession checked · Item removed. Refunds return to the shared vault.")
	ctx.publish_world(code)

func personal_payment(recipient: String, amount: int, request_id: int) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	if ValleyPersonalRules.enabled(room.world):
		ctx.action_reply.rpc_id(sender, "Use your profession store and personal inventory in this Wi-Fi village.")
		return
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var accepted: bool = room.world.get_node("ValleyEconomy").pay(person.identity, recipient, amount, str(person.nonce) + ":" + str(request_id))
	ctx.action_reply.rpc_id(sender, "Personal payment complete · Shared vault unchanged." if accepted else "Payment declined · Check recipient, balance and amount.")
	ctx.publish_world(code)

func personal_upgrade(option: String, request_id: int) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	if option.begins_with("flock:"):
		var parts:=option.split(":")
		if parts.size()!=5 or not parts[1].is_valid_int() or not parts[2].is_valid_int():return
		var target: Building=room.world.get_node("GridManager").get_building(Vector2i(int(parts[1]),int(parts[2])))
		if not target is YardCoop or parts[3]!=str(target.get_instance_id()):
			ctx.action_reply.rpc_id(sender,"Coop changed; reopen Store.")
			return
		ctx.action_reply.rpc_id(sender,preload("res://Scripts/Economy/yard_flock_rules.gd").action(room.world,target,parts[4],person))
		ctx.publish_world(code)
		return
	if option.begins_with("barn:"):
		var parts:=option.split(":")
		if parts.size()!=5 or not parts[1].is_valid_int() or not parts[2].is_valid_int():return
		var cell:=Vector2i(int(parts[1]),int(parts[2]))
		var barn: Building=room.world.get_node("GridManager").get_building(cell)
		if not barn is CowBarn or parts[3]!=str(barn.get_instance_id()):
			ctx.action_reply.rpc_id(sender,"Barn changed; reopen Store.")
			return
		ctx.action_reply.rpc_id(sender,preload("res://Scripts/Economy/cow_barn_rules.gd").action(room.world,barn,parts[4],person))
		ctx.publish_world(code)
		return
	if option.begins_with("style:"):
		var parts:=option.split(":")
		if parts.size()!=3 or parts[2] not in ["0","1","2","3"]:return
		ctx.action_reply.rpc_id(sender,preload("res://Scripts/Economy/building_styles.gd").purchase(room.world,parts[1],int(parts[2]),person))
		ctx.publish_world(code)
		return
	if option in ["watering:0","watering:1"]:
		ctx.action_reply.rpc_id(sender,preload("res://Scripts/Economy/watering_cosmetics.gd").purchase(room.world,int(option.right(1)),person))
		ctx.publish_world(code)
		ctx.publish_players(code)
		return
	if option in ["axe:0","axe:1"]:
		ctx.action_reply.rpc_id(sender,preload("res://Scripts/Economy/axe_cosmetics.gd").purchase(room.world,int(option.right(1)),person))
		ctx.publish_world(code)
		ctx.publish_players(code)
		return
	if option == "dock":
		ctx.action_reply.rpc_id(sender,preload("res://Scripts/Economy/boat_upgrade.gd").purchase(room.world,person))
		ctx.publish_world(code)
		return
	var bought := economy.purchase_upgrade(person.identity, option)
	if bought: economy.prepare_personal_boat(person.identity)
	ctx.action_reply.rpc_id(sender, "Personal upgrade bought from your earnings · Village bank pays no equipment cost." if bought else "Check your personal earnings, upgrade limits and finish your current job.")
	ctx.publish_world(code)
