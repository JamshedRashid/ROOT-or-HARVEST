extends Node
class_name ValleyNetwork
signal room_updated
signal connection_status(message: String)
const PORT := 24777
var server_mode := false
var local_testing := false
var lan_host_mode := false
var rooms: Dictionary = {}
var membership: Dictionary = {}
var joining: Dictionary = {}
var peer: ENetMultiplayerPeer
var local_room := ""
var local_name := ""
var requested_room := ""
var requested_capacity := 6
var creating := false
var latest: Dictionary = {}
var received_snapshots := 0
var denied := ""
var tick := 0.0
var snapshot_tick := 0.0
var identity_token := ""

var valley_room_requests: ValleyRoomRequests = ValleyRoomRequests.new(self)
var valley_job_requests: ValleyJobRequests = ValleyJobRequests.new(self)
var valley_sandbox_requests: ValleySandboxRequests = ValleySandboxRequests.new(self)

func _ready() -> void:
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(func(): connection_status.emit("Could not reach the valley server."))
	multiplayer.server_disconnected.connect(func(): local_room = ""; latest.clear(); connection_status.emit("Server disconnected. Your Town is unaffected."))
	multiplayer.peer_disconnected.connect(on_disconnected)

func listen(port: int = PORT) -> Error:
	server_mode = true
	multiplayer.server_relay = false
	peer = ENetMultiplayerPeer.new()
	if local_testing: peer.set_bind_ip("127.0.0.1")
	var error := peer.create_server(port, 128, 3)
	if error == OK:
		multiplayer.multiplayer_peer = peer
		connection_status.emit("Dedicated valley server is running.")
	return error

func connect_to_server(address: String, port: int, player_name: String, room_code: String, create: bool, capacity: int = 6) -> Error:
	local_name = player_name.strip_edges().left(24)
	requested_room = room_code.strip_edges().to_lower()
	requested_capacity = capacity
	creating = create
	denied = ""
	if identity_token.is_empty():
		var config := ConfigFile.new()
		config.load("user://valley_identity.cfg")
		identity_token = str(config.get_value("player", "token", ""))
		if identity_token.is_empty():
			identity_token = Crypto.new().generate_random_bytes(32).hex_encode()
			config.set_value("player", "token", identity_token)
			config.save("user://valley_identity.cfg")
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), port, 3)
	if error == OK:
		multiplayer.multiplayer_peer = peer
		connection_status.emit("Connecting to the valley server…")
	return error

func on_connected() -> void:
	request_room.rpc_id(1, local_name, requested_room, creating, requested_capacity, identity_token)

func valid_room(code: String) -> bool:
	if code.length() < 3 or code.length() > 40: return false
	for character: String in code:
		if not "abcdefghijklmnopqrstuvwxyz0123456789_-".contains(character): return false
	return true

func connected(id: int) -> bool:
	if peer == null or not multiplayer.get_peers().has(id): return false
	var remote := peer.get_peer(id)
	return remote != null and remote.get_state() == ENetPacketPeer.STATE_CONNECTED

func reject(id: int, message: String) -> void:
	if connected(id): room_reply.rpc_id(id, false, message, "")

@rpc("any_peer", "call_remote", "reliable")
func request_room(player_name: String, code: String, create: bool, capacity: int, token: String) -> void:
	valley_room_requests.request_room(player_name, code, create, capacity, token)

@rpc("authority", "call_remote", "reliable")
func room_reply(ok: bool, message: String, code: String) -> void:
	if server_mode: return
	denied = "" if ok else message
	if ok: local_room = code
	connection_status.emit(message)
	room_updated.emit()

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func movement(direction: Vector2) -> void:
	valley_room_requests.movement(direction)

@rpc("any_peer", "call_remote", "reliable")
func interact_crop(cell: Vector2i, request_id: int) -> void:
	request_gather(cell, request_id)

@rpc("any_peer", "call_remote", "reliable")
func request_gather(cell: Vector2i, request_id: int) -> void:
	valley_job_requests.request_gather(cell, request_id)

func on_disconnected(id: int) -> void:
	joining.erase(id)
	if not server_mode or not membership.has(id): return
	var code: String = membership[id]
	membership.erase(id)
	var identity: String = rooms[code].players[id].identity
	rooms[code].world.get_node("ValleyEconomy").disconnect_player(identity)
	rooms[code].players.erase(id)
	rooms[code].world.get_node("SaveManager").save_game()
	publish_players(code)

func publish_world(code: String) -> void:
	var room: Dictionary = rooms[code]
	var state: Dictionary = room.world.get_node("SaveManager").capture_state()
	state["valley"] = room.world.get_node("ValleyEconomy").public_state(local_testing)
	state["valley"]["owner"] = room.world.get_node("SaveManager").room_metadata.get("owner", "")
	state["valley"]["local_testing"] = local_testing
	if state.is_empty(): return
	for id: int in room.players:
		if connected(id): world_snapshot.rpc_id(id, state)

func publish_players(code: String) -> void:
	var room: Dictionary = rooms[code]
	var players: Dictionary = {}
	for id: int in room.players:
		var source: Dictionary = room.players[id]
		players[str(id)] = {"identity": source.identity, "name": source.name, "position": source.position.duplicate(), "interactions": source.interactions, "role": room.world.get_node("ValleyEconomy").data().accounts[source.identity].role}
	for id: int in room.players:
		if connected(id): players_snapshot.rpc_id(id, code, int(room.capacity), players)

@rpc("authority", "call_remote", "reliable")
func world_snapshot(data: Dictionary) -> void:
	if server_mode or str(data.get("world_kind", "")) != "friends_valley" or str(data.get("room_id", "")) != local_room: return
	latest["world"] = data
	received_snapshots += 1
	room_updated.emit()

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func players_snapshot(code: String, capacity: int, players: Dictionary) -> void:
	if server_mode or code != local_room: return
	latest["players"] = players
	latest["capacity"] = capacity
	room_updated.emit()

func _process(delta: float) -> void:
	if not server_mode: return
	tick += delta
	snapshot_tick += delta
	for code: String in rooms:
		var room: Dictionary = rooms[code]
		if not bool(room.ready): continue
		var work: FarmWork = room.world.get_node("FarmWork")
		for id: int in room.players:
			var person: Dictionary = room.players[id]
			var position := Vector3(float(person.position[0]), work.height(), float(person.position[1]))
			if Time.get_ticks_msec() - int(person.get("last_movement", Time.get_ticks_msec())) > 2000: person.direction = [0.0, 0.0]
			var direction := Vector3(float(person.direction[0]), 0, float(person.direction[1])).limit_length()
			var speed: float = room.world.get_node("ValleyEconomy").walking_speed(person.identity)
			var next := position + direction * speed * minf(delta, 0.1)
			if work.walkable(work.grid.world_to_grid(next)):
				person.position = [next.x, next.z]
				room.world.get_node("ValleyEconomy").data().accounts[person.identity]["position"] = person.position.duplicate()
		if tick >= 0.05: publish_players(code)
		if snapshot_tick >= 2.0: publish_world(code)
	if tick >= 0.05: tick = 0
	if snapshot_tick >= 2.0: snapshot_tick = 0

func close() -> void:
	if server_mode:
		for code: String in rooms:
			rooms[code].world.get_node("SaveManager").save_game()
	if peer != null: peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

@rpc("any_peer", "call_remote", "reliable")
func select_profession(role: String) -> void:
	valley_room_requests.select_profession(role)

@rpc("authority", "call_remote", "reliable")
func action_reply(message: String) -> void:
	if not server_mode: connection_status.emit(message)

@rpc("any_peer", "call_remote", "reliable")
func commission(project: String, request_id: int) -> void:
	valley_job_requests.commission(project, request_id)

@rpc("any_peer", "call_remote", "reliable")
func trade(item_id: String, amount: int, offer: String, buying: bool, request_id: int) -> void:
	valley_job_requests.trade(item_id, amount, offer, buying, request_id)

@rpc("any_peer", "call_remote", "reliable")
func build(type: String, cell: Vector2i, request_id: int) -> void:
	valley_job_requests.build(type, cell, request_id)

@rpc("any_peer", "call_remote", "reliable")
func investigate(role: String) -> void:
	valley_job_requests.investigate(role)

@rpc("any_peer", "call_remote", "reliable")
func recipe(cell: Vector2i, id: String, request_id: int) -> void:
	valley_job_requests.recipe(cell, id, request_id)

@rpc("any_peer", "call_remote", "reliable")
func demolish(cell: Vector2i, request_id: int) -> void:
	valley_job_requests.demolish(cell, request_id)

@rpc("any_peer", "call_remote", "reliable")
func test_character(role: String) -> void:
	valley_sandbox_requests.test_character(role)

@rpc("any_peer", "call_remote", "reliable")
func personal_payment(recipient: String, amount: int, request_id: int) -> void:
	valley_job_requests.personal_payment(recipient, amount, request_id)

@rpc("any_peer", "call_remote", "reliable")
func personal_upgrade(option: String, request_id: int) -> void:
	valley_job_requests.personal_upgrade(option, request_id)

@rpc("any_peer", "call_remote", "reliable")
func test_supplies() -> void:
	valley_sandbox_requests.test_supplies()


@rpc("any_peer", "call_remote", "reliable")
func personal_transaction(action: String, item_id: String, amount: int, request_id: int, recipient: String = "") -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request) or not ValleyPersonalRules.enabled(room.world): return
	person.last_request = request_id
	action_reply.rpc_id(sender, ValleyPersonalRules.transact(room.world, person, action, item_id, amount, recipient))
	publish_world(code)
