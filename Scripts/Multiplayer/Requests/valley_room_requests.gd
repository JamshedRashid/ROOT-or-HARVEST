extends RefCounted
class_name ValleyRoomRequests

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyNetwork

func _init(context: ValleyNetwork) -> void:
	ctx = context

func request_room(player_name: String, code: String, create: bool, capacity: int, token: String, version: String = "") -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if sender <= 1 or ctx.membership.has(sender) or ctx.joining.has(sender): return
	if version != ValleyNetwork.PROTOCOL or not ctx.compatible_peers.has(sender):
		ctx.reject(sender, "Game versions differ. Install the same manual ZIP on every device (host version " + ValleyNetwork.GAME_VERSION + "). Your saved progress is unchanged.")
		return
	if token.length() != 64: ctx.reject(sender, "A valid player identity is required."); return
	var identity := token.sha256_text()
	if create and code.is_empty(): code = Crypto.new().generate_random_bytes(8).hex_encode()
	if not ctx.valid_room(code) or player_name.strip_edges().is_empty() or player_name.length() > 24 or capacity < 2 or capacity > 6:
		ctx.reject(sender, "Use a valid room code, a player name, and a capacity from 2 to 6.")
		return
	var library = preload("res://Scripts/Multiplayer/Client/valley_library.gd")
	var persisted: bool = library.exists(code)
	if persisted and library.read_save(library.ROOT + code + ".json", code).is_empty():
		ctx.reject(sender, "Village save and backups could not be read. The files have been kept.")
		return
	if create and (ctx.rooms.has(code) or persisted):
		ctx.reject(sender, "That valley already exists. Join it instead.")
		return
	if not create and not ctx.rooms.has(code) and not persisted:
		ctx.reject(sender, "No valley has that room code.")
		return
	ctx.joining[sender] = true
	if not ctx.rooms.has(code):
		var world: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
		world.name = "World_" + code
		var save: Node = world.get_node("SaveManager")
		if not save.configure_world("friends_valley", code):
			ctx.joining.erase(sender)
			ctx.reject(sender, "The server could not create the room save.")
			world.free()
			return
		if persisted:
			var data: Dictionary = library.read_save(save.save_path, code)
			if data is Dictionary: capacity = clampi(int(data.get("room", {}).get("capacity", 6)), 2, 6)
		save.room_metadata = {"capacity": capacity}
		if not persisted:
			save.room_metadata["automated_test"] = ctx.automated_test
			save.room_metadata["name"] = ctx.village_name if not ctx.village_name.is_empty() else code
			save.room_metadata["created_at"] = Time.get_unix_time_from_system()
			save.room_metadata["starting_balances"] = {"player": maxi(0, ctx.starting_player_balance), "village": maxi(0, ctx.starting_village_balance)}
		if ctx.lan_host_mode and not persisted:
			save.room_metadata["personal_mode"] = true
			save.room_metadata["mission_goals"] = {"farmer": 10, "woodcutter": 10, "dairy": 10, "builder": 1}
		ctx.rooms[code] = {"world": world, "capacity": capacity, "players": {}, "ready": false}
		# Resumed farms may process as soon as SaveManager restores them.
		# Attach their economy context before the world enters the scene tree.
		var economy := ValleyEconomy.new()
		economy.name = "ValleyEconomy"
		world.add_child(economy)
		ctx.add_child(world)
		world.hide()
		world.get_node("CameraPivot/MainCamera").current = false
		world.get_node("CameraPivot").set_process(false)
		world.get_node("CameraPivot").set_process_unhandled_input(false)
		world.get_node("UI").hide()
		world.get_node("TownPlayer").set_process(false)
		world.get_node("BuildingPlacement").set_process(false)
		world.get_node("BuildingPlacement").set_process_unhandled_input(false)
		await ctx.get_tree().process_frame
		await ctx.get_tree().process_frame
		if not persisted:
			world.get_node("Inventory").money = maxi(0, ctx.starting_village_balance)
			save.room_metadata["treasury_initialized"] = true
		else:
			# Legacy balances are saved progress, never reset on migration.
			save.room_metadata["treasury_initialized"] = true
		if not preload("res://Scripts/Multiplayer/valley_starter.gd").ensure(world):
			ctx.rooms.erase(code)
			ctx.joining.erase(sender)
			world.queue_free()
			ctx.reject(sender, "Could not prepare starter facilities. Check free village space and host disk space. Your previous save was kept.")
			return
		ctx.rooms[code].ready = true
	while ctx.rooms.has(code) and not bool(ctx.rooms[code].ready):
		await ctx.get_tree().process_frame
	ctx.joining.erase(sender)
	if not ctx.rooms.has(code):
		ctx.reject(sender, "This village could not be prepared. Try again after the host checks the save.")
		return
	if not ctx.multiplayer.get_peers().has(sender): return
	var room: Dictionary = ctx.rooms[code]
	if room.players.size() >= int(room.capacity):
		ctx.reject(sender, "This valley is full.")
		return
	var world: Node3D = room.world
	var economy: ValleyEconomy = world.get_node("ValleyEconomy")
	if economy.active.has(identity):
		ctx.reject(sender, "This character is already connected to the valley.")
		return
	economy.register(identity, player_name.strip_edges())
	if not world.get_node("SaveManager").room_metadata.has("owner"):
		world.get_node("SaveManager").room_metadata["owner"] = identity
	var work: FarmWork = world.get_node("FarmWork")
	var spawn := work.world(Vector2i(14, 17))
	var saved_position: Variant = economy.data().accounts[identity].get("position", [])
	if saved_position is Array and saved_position.size() == 2:
		var candidate := Vector3(float(saved_position[0]), work.height(), float(saved_position[1]))
		if candidate.is_finite() and preload("res://Scripts/Multiplayer/valley_motion.gd").clear_at(work, candidate): spawn = candidate
	room.players[sender] = {"identity": identity, "root_identity": identity, "nonce": Crypto.new().generate_random_bytes(8).hex_encode(), "name": player_name.strip_edges(), "position": [spawn.x, spawn.z], "direction": [0.0, 0.0], "last_request": -1, "interactions": 0}
	ctx.membership[sender] = code
	if not world.get_node("SaveManager").save_game():
		room.players.erase(sender)
		ctx.membership.erase(sender)
		economy.disconnect_player(identity)
		ctx.reject(sender, "Could not save your character. Check host disk space and try again.")
		return
	ctx.room_reply.rpc_id(sender, true, "Joined Friends’ Valley.", code)
	ctx.publish_world(code)
	ctx.publish_players(code)

func movement(direction: Vector2) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender) or not direction.is_finite(): return
	var room: Dictionary = ctx.rooms[ctx.membership[sender]]
	direction = direction.limit_length()
	room.players[sender]["last_movement"] = Time.get_ticks_msec()
	room.players[sender].direction = [direction.x, direction.y]

func select_profession(role: String) -> void:
	if not ctx.server_mode: return
	var sender := ctx.multiplayer.get_remote_sender_id()
	if not ctx.membership.has(sender): return
	var code: String = ctx.membership[sender]
	var room: Dictionary = ctx.rooms[code]
	var first_choice: bool = str(room.world.get_node("ValleyEconomy").data().accounts[room.players[sender].identity].role).is_empty()
	var message: String = room.world.get_node("ValleyEconomy").choose_role(room.players[sender].identity, role)
	if first_choice and message.begins_with("Profession selected") and ValleyPersonalRules.enabled(room.world):
		var person: Dictionary = room.players[sender]
		person.position = room.world.get_node("ValleyEconomy").data().accounts[person.identity].position.duplicate()
		person.direction = [0.0, 0.0]
		person["velocity"] = [0.0, 0.0]
		person.erase("seat")
	if role == "trader" and message.begins_with("Profession selected"): room.world.get_node("ValleyEconomy").prepare_personal_boat(room.players[sender].identity)
	ctx.action_reply.rpc_id(sender, message)
	ctx.publish_world(code)
	ctx.publish_players(code)
