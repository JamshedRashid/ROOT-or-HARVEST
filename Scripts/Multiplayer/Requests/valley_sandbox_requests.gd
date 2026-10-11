extends RefCounted
class_name ValleySandboxRequests

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyNetwork

func _init(context: ValleyNetwork) -> void:
	ctx = context

func test_character(role: String) -> void:
	if not ctx.server_mode or not ctx.local_testing or role not in ValleyEconomy.ROLES: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var person: Dictionary = room.players[sender]
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	if economy.busy(person.identity):
		ctx.action_reply.rpc_id(sender, "Finish this test character's current task before switching.")
		return
	var identity := str(person.root_identity) + ":test:" + role
	economy.disconnect_player(person.identity)
	economy.register(identity, "Test " + role.capitalize())
	person.identity = identity
	person.name = "Test " + role.capitalize()
	var message := economy.choose_role(identity, role)
	if role == "trader" and message.begins_with("Profession selected"): economy.prepare_personal_boat(identity)
	ctx.action_reply.rpc_id(sender, message + " · Separate test earnings account.")
	ctx.publish_world(code)
	ctx.publish_players(code)

func test_supplies() -> void:
	if not ctx.server_mode or not ctx.local_testing: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var save: Node = room.world.get_node("SaveManager")
	var previous: Dictionary = save.capture_state()
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	var inventory: Node = room.world.get_node("Inventory")
	var identity: String = room.players[sender].identity
	economy.data().accounts[identity].money = int(economy.data().accounts[identity].money) + 1000
	inventory.add_money(5000)
	var catalog: GameCatalog = room.world.get_node("BuildingPlacement").catalog
	for item: ItemData in catalog.produce:
		for unit: int in range(25):
			if inventory.can_store({item.item_id: 1}): inventory.add_resource(item.item_id, 1)
	if not save.save_game():
		save.load_data(previous)
		ctx.action_reply.rpc_id(sender, "Test supplies could not be saved · Changes restored.")
	else: ctx.action_reply.rpc_id(sender, "Sandbox supplies added · $1000 personal, $5000 village · Goods added only where storage has room.")
	ctx.publish_world(code)

