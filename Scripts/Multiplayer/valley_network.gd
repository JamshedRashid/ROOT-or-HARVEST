extends Node
class_name ValleyNetwork
signal voice_received(identity: String, sequence: int, packet: PackedByteArray)
signal voice_reset
signal room_updated
signal connection_status(message: String)
const PORT := 24777
const CONNECT_TIMEOUT_MS := 12000
const WORLD_LOAD_TIMEOUT_MS := 120000
# Bump when wire rules change, independently of save formats.
const PROTOCOL := "friends-valley-2-opus1"
const GAME_VERSION := "2026.11.03.9"
var voice_arrivals := 0
var voice_unmatched := 0
var game_version_tag := GAME_VERSION
var protocol_version := PROTOCOL
var voice_relay: RefCounted = preload("res://Scripts/Multiplayer/valley_voice_relay.gd").new(self)
@export var starting_player_balance := 70000
@export var starting_village_balance := 70000
var server_mode := false
var local_testing := false
var lan_host_mode := false
var rooms: Dictionary = {}
var membership: Dictionary = {}
var joining: Dictionary = {}
var compatible_peers: Dictionary = {}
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
var village_name := ""
var automated_test := false
var connection_address := ""
var connection_port := PORT
var connection_deadline := 0
var preparing_world := false

var valley_room_requests: ValleyRoomRequests = ValleyRoomRequests.new(self)
var valley_job_requests: ValleyJobRequests = ValleyJobRequests.new(self)
var valley_sandbox_requests: ValleySandboxRequests = ValleySandboxRequests.new(self)

func _ready() -> void:
	automated_test = automated_test or preload("res://Scripts/Multiplayer/Client/valley_library.gd").test_context()
	multiplayer.peer_packet.connect(receive_voice_bytes)
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(func(): close(); connection_status.emit("Could not reach the valley server. Please retry Continue Village."))
	multiplayer.server_disconnected.connect(func(): local_room = ""; latest.clear(); close(); connection_status.emit("Server disconnected. Your saved village is unchanged."))
	multiplayer.peer_disconnected.connect(on_disconnected)
	multiplayer.peer_connected.connect(configure_low_latency_peer)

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
	preparing_world = false
	connection_address = address.strip_edges()
	connection_port = port
	connection_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	if identity_token.is_empty():
		var config := ConfigFile.new()
		var identity_error := config.load("user://valley_identity.cfg")
		if identity_error != OK and FileAccess.file_exists("user://valley_identity.cfg"):
			if config.load("user://valley_identity.cfg.bak") != OK: return ERR_FILE_CORRUPT
		identity_token = str(config.get_value("player", "token", ""))
		if identity_token.is_empty():
			if FileAccess.file_exists("user://valley_identity.cfg"): return ERR_FILE_CORRUPT
			identity_token = Crypto.new().generate_random_bytes(32).hex_encode()
			config.set_value("player", "token", identity_token)
			if config.save("user://valley_identity.cfg.tmp") != OK:
				identity_token = ""
				return ERR_CANT_CREATE
			if DirAccess.copy_absolute(ProjectSettings.globalize_path("user://valley_identity.cfg.tmp"), ProjectSettings.globalize_path("user://valley_identity.cfg.bak")) != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path("user://valley_identity.cfg.tmp"), ProjectSettings.globalize_path("user://valley_identity.cfg")) != OK:
				identity_token = ""
				return ERR_CANT_CREATE
		if identity_token.length() != 64: return ERR_FILE_CORRUPT
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), port, 3)
	if error == OK:
		multiplayer.multiplayer_peer = peer
		connection_status.emit("Connecting to the valley server…")
	return error

func configure_low_latency_peer(id: int) -> void:
	if peer == null: return
	# Join-time RTT fluctuations otherwise reduced LAN UDP delivery to zero.
	# Voice has separate application-level rate/size caps and bounded buffers.
	var remote := peer.get_peer(id)
	if remote != null: remote.throttle_configure(1000, 32, 0)

func on_connected() -> void:
	configure_low_latency_peer(1)
	multiplayer.send_bytes(var_to_bytes({"kind":"hello", "protocol":protocol_version, "version":game_version_tag}),1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,0)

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
func request_room(player_name: String, code: String, create: bool, capacity: int, token: String, version: String = "") -> void:
	valley_room_requests.request_room(player_name, code, create, capacity, token, version)

@rpc("authority", "call_remote", "reliable")
func room_reply(ok: bool, message: String, code: String) -> void:
	connection_deadline = 0
	preparing_world = false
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
	compatible_peers.erase(id)
	joining.erase(id)
	if not server_mode or not membership.has(id): return
	var code: String = membership[id]
	membership.erase(id)
	var departing: Dictionary = rooms[code].players[id]
	var identity: String = departing.identity
	var terrain: Node3D = rooms[code].world.get_node("WorldAtmosphere").terrain
	var stick := int(departing.get("held_stick", -1))
	if terrain.loose_sticks.has(stick):
		var feet := Vector3(departing.position[0], departing.get("y", 0.0), departing.position[1])
		preload("res://Scripts/World/forest_sticks.gd").land(terrain, terrain.loose_sticks[stick], feet, float(departing.get("yaw", 0.0)), 0.0)
	rooms[code].world.get_node("ValleyEconomy").disconnect_player(identity)
	rooms[code].players.erase(id)
	rooms[code].world.get_node("SaveManager").save_game()
	publish_players(code)

func publish_world(code: String) -> void:
	var room: Dictionary = rooms[code]
	var state: Dictionary = room.world.get_node("SaveManager").capture_state()
	if state.is_empty(): return
	for entry: Dictionary in state.get("buildings", []):
		var item: Building = room.world.get_node("GridManager").get_building(Vector2i(int(entry.grid_x), int(entry.grid_y)))
		if is_instance_valid(item): entry["removal_token"] = str(item.get_instance_id())
	# Host-only account records never belong in a replicated save snapshot.
	state.get("room", {}).erase("economy")
	state["loose_sticks"] = {}
	var terrain: Node3D = room.world.get_node("WorldAtmosphere").terrain
	for stick: int in terrain.loose_sticks:
		var entry: Dictionary = terrain.loose_sticks[stick]
		if not entry.owner.is_empty() or entry.has("flight_from"):
			state.loose_sticks[stick] = {"owner": entry.owner, "point": entry.point, "flight_from": entry.get("flight_from", entry.point)}
	for id: int in room.players:
		if not connected(id): continue
		var packet: Dictionary = state.duplicate(true)
		packet["valley"] = room.world.get_node("ValleyEconomy").public_state(local_testing, str(room.players[id].identity))
		packet.valley["owner"] = room.world.get_node("SaveManager").room_metadata.get("owner", "")
		packet.valley["local_testing"] = local_testing
		packet.valley["session_nonce"] = str(room.players[id].nonce)
		world_snapshot.rpc_id(id, packet)

func publish_players(code: String) -> void:
	var room: Dictionary = rooms[code]
	var players: Dictionary = {}
	for id: int in room.players:
		var source: Dictionary = room.players[id]
		players[str(id)] = {"identity": source.identity, "name": source.name, "position": source.position.duplicate(), "watering_variant": int(room.world.get_node("ValleyEconomy").data().accounts[source.identity].get("upgrades",{}).get("watering_variant",0)), "axe_variant": int(room.world.get_node("ValleyEconomy").data().accounts[source.identity].get("upgrades",{}).get("axe_variant",0)), "interactions": source.interactions, "role": room.world.get_node("ValleyEconomy").data().accounts[source.identity].role, "equipped": room.world.get_node("ValleyEconomy").data().accounts[source.identity].get("equipped", ""), "offhand": room.world.get_node("ValleyEconomy").data().accounts[source.identity].get("offhand", false), "microphone": bool(source.get("voice_active", false)), "motion": preload("res://Scripts/Multiplayer/valley_motion.gd").snapshot(source), "held_stick": int(source.get("held_stick", -1))}
	for id: int in room.players:
		if connected(id): packed_players_snapshot.rpc_id(id, code, int(room.capacity), var_to_bytes(players).compress(FileAccess.COMPRESSION_GZIP))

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
	if not server_mode:
		if connection_deadline > 0 and Time.get_ticks_msec() > connection_deadline and local_room.is_empty():
			var message := "The host is taking too long to prepare this village. Your saved village is unchanged; check the host and retry." if preparing_world else "Host unavailable. Keep the host game open on the same Wi-Fi, check the address, then try again."
			close()
			connection_status.emit(message)
		return
	tick += delta
	snapshot_tick += delta
	for code: String in rooms:
		var room: Dictionary = rooms[code]
		if not bool(room.ready): continue
		if tick >= 0.05: publish_players(code)
		if snapshot_tick >= 2.0: publish_world(code)
	if tick >= 0.05: tick = 0
	if snapshot_tick >= 2.0: snapshot_tick = 0

func close() -> void:
	connection_deadline = 0
	preparing_world = false
	voice_reset.emit()
	if server_mode:
		for code: String in rooms:
			var world: Node = rooms[code].world
			if is_instance_valid(world) and world.is_inside_tree() and bool(rooms[code].ready): world.get_node("SaveManager").save_game()
	if peer != null: peer.close()
	peer = null
	if is_inside_tree() and multiplayer != null: multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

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
func build(type: String, cell: Vector2i, request_id: int, turn: int = 0) -> void:
	valley_job_requests.build(type, cell, request_id, turn)

@rpc("any_peer", "call_remote", "reliable")
func investigate(role: String) -> void:
	valley_job_requests.investigate(role)

@rpc("any_peer", "call_remote", "reliable")
func recipe(cell: Vector2i, id: String, request_id: int) -> void:
	valley_job_requests.recipe(cell, id, request_id)

@rpc("any_peer", "call_remote", "reliable")
func demolish(cell: Vector2i, request_id: int, expected_token: String = "") -> void:
	valley_job_requests.demolish(cell, request_id, expected_token)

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

@rpc("any_peer", "call_remote", "reliable")
func arrange_inventory(layout: Array) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var room: Dictionary = rooms[membership[sender]]
	var account: Dictionary = room.world.get_node("ValleyEconomy").data().accounts[room.players[sender].identity]
	var before := account.duplicate(true)
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").arrange(account, layout): return
	if not room.world.get_node("SaveManager").save_game():
		room.world.get_node("ValleyEconomy").data().accounts[room.players[sender].identity] = before
	publish_world(str(membership[sender]))

@rpc("any_peer", "call_remote", "reliable")
func equip_item(item_id: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var room: Dictionary = rooms[membership[sender]]
	var account: Dictionary = room.world.get_node("ValleyEconomy").data().accounts[room.players[sender].identity]
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(account, item_id): return
	var previous: String = account.get("equipped", "")
	account["equipped"] = item_id
	if not room.world.get_node("SaveManager").save_game(): account["equipped"] = previous
	publish_players(str(membership[sender]))
	publish_world(str(membership[sender]))

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func player_input(sequence: int, direction: Vector2, yaw: float, sprint: bool, sneak: bool, jump: bool, look_pitch: float = 0.0, look_yaw: float = 0.0, gesture: float = 0.0) -> void:
	if not server_mode or not direction.is_finite() or not is_finite(yaw) or not is_finite(look_pitch) or not is_finite(look_yaw) or not is_finite(gesture): return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var person: Dictionary = rooms[membership[sender]].players[sender]
	if ValleyPersonalRules.enabled(rooms[membership[sender]].world) and str(rooms[membership[sender]].world.get_node("ValleyEconomy").data().accounts[person.identity].role).is_empty(): return
	if sequence <= int(person.get("input_sequence", -1)): return
	person["input_sequence"] = sequence
	if preload("res://Scripts/Multiplayer/valley_motion.gd").work_locked(person):
		person["jump"] = jump
		person["last_movement"] = Time.get_ticks_msec()
		return
	person.direction = [direction.limit_length().x, direction.limit_length().y]
	if int(person.get("seat",-1)) < 0 or direction.length_squared()>0.01 or jump: person["yaw"] = wrapf(yaw, -PI, PI)
	var staying_seated: bool = int(person.get("seat",-1)) >= 0 and direction.length_squared() <= 0.01 and not jump
	var stool_pose: bool=staying_seated and int(person.get("seat",-1))>=1000
	person["look_pitch"]=clampf(look_pitch,-0.22,0.22) if stool_pose else 0.0
	person["look_yaw"]=clampf(look_yaw,-0.65,0.65) if stool_pose else 0.0
	person["seat_gesture"]=clampf(gesture,0.0,0.35) if stool_pose else 0.0
	person["sprint"] = sprint and not staying_seated
	person["sneak"] = sneak and not staying_seated
	person["jump"] = jump
	if direction.length_squared()>0.01 or jump: person.erase("seat")
	person["last_movement"] = Time.get_ticks_msec()

func _physics_process(delta: float) -> void:
	if not server_mode: return
	for code: String in rooms:
		var room: Dictionary = rooms[code]
		if not bool(room.ready): continue
		preload("res://Scripts/Multiplayer/valley_tools.gd").water_tick(room.world, delta)
		for person: Dictionary in room.players.values():
			if Time.get_ticks_msec() - int(person.get("last_movement", Time.get_ticks_msec())) > 300:
				person.direction = [0.0, 0.0]
				person["jump"] = false
				person["sprint"] = false
			var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
			preload("res://Scripts/Multiplayer/valley_motion.gd").step(room.world, person, minf(delta, 0.05), economy.walking_speed(person.identity))
			economy.data().accounts[person.identity]["position"] = person.position.duplicate()

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func packed_players_snapshot(code: String, capacity: int, compressed: PackedByteArray) -> void:
	if server_mode or code != local_room: return
	var bytes := compressed.decompress_dynamic(65536, FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return
	var players: Variant = bytes_to_var(bytes)
	if players is Dictionary: players_snapshot(code, capacity, players)

@rpc("any_peer", "call_remote", "reliable")
func use_tool(cell: Vector2i, request_id: int) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request) or not ValleyPersonalRules.enabled(room.world): return
	person.last_request = request_id
	person["swing"] = 0.35
	action_reply.rpc_id(sender, preload("res://Scripts/Multiplayer/valley_tools.gd").care(room.world, person, cell))
	publish_world(code)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func swing_arm() -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var person: Dictionary = rooms[membership[sender]].players[sender]
	if Time.get_ticks_msec() - int(person.get("last_swing", 0)) < 200: return
	person["last_swing"] = Time.get_ticks_msec()
	person["swing"] = 0.35

@rpc("any_peer", "call_remote", "reliable")
func equip_offhand(use_left: bool) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var room: Dictionary = rooms[membership[sender]]
	var account: Dictionary = room.world.get_node("ValleyEconomy").data().accounts[room.players[sender].identity]
	var previous: bool = account.get("offhand", false)
	account["offhand"] = use_left
	if not room.world.get_node("SaveManager").save_game(): account["offhand"] = previous
	publish_players(str(membership[sender]))

@rpc("any_peer", "call_remote", "reliable")
func request_seat(index: int) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if preload("res://Scripts/Multiplayer/valley_motion.gd").work_locked(person): return
	if int(person.get("seat", -1)) >= 0:
		person.erase("seat")
		publish_players(code)
		return
	var atmosphere: Node3D = room.world.get_node("WorldAtmosphere")
	if not atmosphere.valid_seat(index): return
	var at: Vector3 = atmosphere.seat_position(index)
	if Vector2(person.position[0]-at.x,person.position[1]-at.z).length()>3.0: return
	var occupied := {}
	for other: Dictionary in room.players.values():
		if int(other.get("seat",-1))>=0: occupied[int(other.seat)] = true
	if occupied.has(index):
		if index>=1000:return
		index = index+1 if index%2 == 0 else index-1
		if occupied.has(index): return
		at = atmosphere.seat_position(index)
		if Vector2(person.position[0]-at.x,person.position[1]-at.z).length()>3.0: return
	person["seat"]=index
	person["yaw"]=snappedf(float(person.get("yaw",0.0)),PI/2) if index>=1000 else atmosphere.seat_yaw(index)
	person.position=[at.x,at.z]
	person["y"]=at.y
	person.direction=[0.0,0.0]
	person["velocity"]=[0.0,0.0]
	person["sneak"]=false
	person["sprint"]=false
	person["running"]=false
	person["jump"]=false
	person["jump_held"]=false
	person["grounded"]=true
	person["air"]=0.0
	person["vertical"]=0.0
	publish_players(code)

@rpc("any_peer", "call_remote", "reliable")
func begin_move_building(source: Vector2i,turn: int,token: String,request_id: int,session_nonce: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var room: Dictionary = rooms[str(membership[sender])]
	var person: Dictionary = room.players[sender]
	if session_nonce != str(person.nonce) or request_id <= int(person.last_request): return
	person.last_request = request_id
	var item: Building = room.world.get_node("GridManager").get_building(source)
	var issue := ""
	if item == null or item.grid_position != source or str(item.get_instance_id()) != token or item.orientation != turn: issue = "This building changed. Select it again."
	else:
		issue = ValleyPersonalRules.removal_profession_problem(item.building_data,str(ValleyPersonalRules.account(room.world,str(person.identity)).get("role","")))
		if issue.is_empty() and not ValleyPersonalRules.near(room.world,person,source,item.building_data.footprint): issue = "Walk closer before picking up this building."
		if issue.is_empty(): issue = room.world.get_node("BuildingPlacement").transform_actions.busy_problem(item)
	if issue.is_empty(): person["move_intent"] = {"source":source,"token":token,"turn":turn,"expires":Time.get_ticks_msec()+120000}
	else: person.erase("move_intent")
	begin_move_result.rpc_id(sender,request_id,issue.is_empty(),issue)

@rpc("authority", "call_remote", "reliable")
func begin_move_result(request_id: int,accepted: bool,message: String) -> void:
	var ui := get_node_or_null("ClientUI")
	if ui != null and ui.building_actions != null: ui.building_actions.receive_begin(request_id,accepted,message)

@rpc("authority", "call_remote", "reliable")
func move_building_result(request_id: int,accepted: bool,message: String) -> void:
	var ui := get_node_or_null("ClientUI")
	if ui != null and ui.building_actions != null: ui.building_actions.receive_move(request_id,accepted,message)
	connection_status.emit(message)

@rpc("any_peer", "call_remote", "reliable")
func move_building(source: Vector2i,destination: Vector2i,turn: int,token: String,request_id: int,session_nonce: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if session_nonce != str(person.nonce) or request_id <= int(person.last_request): return
	person.last_request = request_id
	var intent: Dictionary = person.get("move_intent",{})
	var origin_authorized: bool = intent.get("source",Vector2i(-1,-1)) == source and str(intent.get("token","")) == token and int(intent.get("turn",-1)) == turn and int(intent.get("expires",0)) >= Time.get_ticks_msec()
	var message: String = preload("res://Scripts/Multiplayer/valley_relocation.gd").move(room.world,person,source,destination,turn,token,room.players.values(),origin_authorized)
	var accepted: bool = message.begins_with("Building moved")
	if accepted: person.erase("move_intent")
	move_building_result.rpc_id(sender,request_id,accepted,message)
	publish_world(code)

@rpc("any_peer", "call_remote", "reliable")
func rotate_building(cell: Vector2i,expected_turn: int,expected_token: String,request_id: int,session_nonce: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if session_nonce != str(person.nonce) or request_id <= int(person.last_request): return
	person.last_request = request_id
	action_reply.rpc_id(sender,preload("res://Scripts/Multiplayer/valley_rotation.gd").rotate(room.world,person,cell,expected_turn,expected_token,room.players.values()))
	publish_world(code)

@rpc("any_peer", "call_remote", "reliable")
func help_construction(cell: Vector2i,request_id: int,session_nonce: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if session_nonce != str(person.nonce) or request_id <= int(person.last_request): return
	person.last_request = request_id
	action_reply.rpc_id(sender,preload("res://Scripts/Multiplayer/valley_road_construction.gd").deliver(room.world,person,cell))
	publish_world(code)

@rpc("any_peer", "call_remote", "reliable")
func forest_stick(action: String, yaw: float = 0.0) -> void:
	if not server_mode or not is_finite(yaw): return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if int(person.get("seat", -1)) >= 0: return
	var terrain: Node3D = room.world.get_node("WorldAtmosphere").terrain
	var sticks = preload("res://Scripts/World/forest_sticks.gd")
	var feet := Vector3(person.position[0], person.get("y", 0.0), person.position[1])
	var id := int(person.get("held_stick", -1))
	if action == "pick" and id < 0:
		id = sticks.nearest(terrain, feet)
		if id < 0: return
		person["held_stick"] = id
		terrain.loose_sticks[id]["owner"] = str(person.identity)
	elif action == "charge" and terrain.loose_sticks.has(id):
		if not person.has("stick_charge"): person["stick_charge"] = Time.get_ticks_msec()
		return
	elif action == "cancel":
		person.erase("stick_charge")
		return
	elif action == "throw" and terrain.loose_sticks.has(id) and person.has("stick_charge"):
		sticks.land(terrain, terrain.loose_sticks[id], feet, yaw, (Time.get_ticks_msec() - int(person.stick_charge)) / 1000.0)
		person.erase("held_stick")
		person.erase("stick_charge")
		preload("res://Scripts/Multiplayer/valley_motion.gd").start_action(person, "OverhandThrow")
	else:
		return
	publish_world(code)
	publish_players(code)

@rpc("any_peer", "call_remote", "reliable")
func pickup_torch(cell: Vector2i, token: String, request_id: int) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	var world: Node3D = room.world
	var grid: GridManager = world.get_node("GridManager")
	var item: Building = grid.get_building(cell)
	if item == null or item.get_building_type() != "fire_torch" or token != str(item.get_instance_id()) or not item.is_operational():
		action_reply.rpc_id(sender, "This torch is no longer available.")
		return
	if not ValleyPersonalRules.near(world, person, cell, item.building_data.footprint):
		action_reply.rpc_id(sender, "Walk closer to pick up the torch.")
		return
	var save: Node = world.get_node("SaveManager")
	var previous: Dictionary = save.capture_state()
	if previous.is_empty(): return
	var account := ValleyPersonalRules.account(world, person.identity)
	if int(account.inventory.get("tool:torch", 0)) > 0:
		action_reply.rpc_id(sender, "You already have a torch.")
		return
	grid.remove_building(cell)
	item.queue_free()
	save.room_metadata.get("owners", {}).erase("%s,%s" % [cell.x, cell.y])
	account.inventory["tool:torch"] = 1
	account["equipped"] = "tool:torch"
	if not ValleyPersonalRules.commit(world, previous):
		action_reply.rpc_id(sender, "Could not save the torch pickup. Try again.")
		publish_world(code)
		return
	action_reply.rpc_id(sender, "Torch picked up.")
	publish_world(code)
	publish_players(code)

@rpc("any_peer", "call_remote", "reliable")
func place_held_torch(request_id: int) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if request_id <= int(person.last_request): return
	person.last_request = request_id
	if int(person.get("seat", -1)) >= 0 or int(person.get("held_stick", -1)) >= 0 or preload("res://Scripts/Multiplayer/valley_motion.gd").work_locked(person): return
	var world: Node3D = room.world
	var account := ValleyPersonalRules.account(world, person.identity)
	if account.get("equipped", "") != "tool:torch" or int(account.inventory.get("tool:torch", 0)) != 1: return
	var grid: GridManager = world.get_node("GridManager")
	var cell := grid.world_to_grid(Vector3(person.position[0], 0.0, person.position[1]))
	if not grid.can_place_footprint(cell, Vector2i.ONE):
		action_reply.rpc_id(sender, "Stand on an empty village tile to place the torch.")
		return
	var work: FarmWork = world.get_node("FarmWork")
	var problem := work.placement_problem(cell, Vector2i.ONE, "fire_torch")
	if not problem.is_empty():
		action_reply.rpc_id(sender, problem)
		return
	for id: int in room.players:
		if id == sender: continue
		var other: Dictionary = room.players[id]
		if grid.world_to_grid(Vector3(other.position[0], 0.0, other.position[1])) == cell:
			action_reply.rpc_id(sender, "Another villager is standing on this tile.")
			return
	var save: Node = world.get_node("SaveManager")
	var previous: Dictionary = save.capture_state()
	if previous.is_empty(): return
	if save.create_building(save.get_building_data("fire_torch"), cell, {}) == null: return
	save.room_metadata.get_or_add("owners", {})["%s,%s" % [cell.x, cell.y]] = person.identity
	account.inventory.erase("tool:torch")
	account["equipped"] = ""
	if not ValleyPersonalRules.commit(world, previous):
		action_reply.rpc_id(sender, "Could not save the torch placement.")
	else:
		action_reply.rpc_id(sender, "Torch placed.")
	publish_world(code)
	publish_players(code)

@rpc("any_peer", "call_remote", "reliable")
func workshop_transfer(cell: Vector2i, operation: String, item: String, amount: int, request_id: int, session_nonce: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if session_nonce != str(person.nonce) or request_id <= int(person.last_request): return
	person.last_request = request_id
	action_reply.rpc_id(sender,preload("res://Scripts/Multiplayer/valley_manual_production.gd").transfer(room.world,person,cell,operation,item,amount))
	publish_world(code)
	publish_players(code)

@rpc("any_peer", "call_remote", "reliable")
func storage_transfer(cell: Vector2i, storage_type: String, operation: String, item_id: String, amount: int, request_id: int, session_nonce: String) -> void:
	if not server_mode: return
	var sender := multiplayer.get_remote_sender_id()
	if not membership.has(sender): return
	var code: String = membership[sender]
	var room: Dictionary = rooms[code]
	var person: Dictionary = room.players[sender]
	if session_nonce != str(person.nonce) or request_id <= int(person.last_request):
		action_reply.rpc_id(sender, "Storage: This request is stale or already handled. Refresh the menu.")
		return
	person.last_request = request_id
	var message: String = preload("res://Scripts/Multiplayer/valley_storage.gd").transfer(room.world, person, cell, storage_type, operation, item_id, amount)
	action_reply.rpc_id(sender, "Storage: " + message)
	publish_world(code)
	publish_players(code)

# Voice is isolated from reliable transactions and movement on ENet channel 2.
@rpc("any_peer", "call_remote", "reliable")
func voice_toggle(enabled: bool) -> void:
	voice_relay.toggle(enabled)

@rpc("any_peer", "call_remote", "unreliable", 2)
func voice_packet(sequence: int, packet: PackedByteArray) -> void:
	voice_relay.receive(sequence, packet)

@rpc("authority", "call_remote", "unreliable", 2)
func voice_delivery(code: String, identity: String, sequence: int, packet: PackedByteArray) -> void:
	voice_arrivals += 1
	if server_mode or code != local_room or packet.is_empty() or packet.size() > 256 or sequence < 0: return
	var known := false
	for person: Dictionary in latest.get("players", {}).values():
		if str(person.get("identity", "")) == identity: known = true; break
	if known: voice_received.emit(identity, sequence, packet)
	else: voice_unmatched += 1

func send_voice(sequence: int, packet: PackedByteArray) -> void:
	if server_mode or local_room.is_empty() or packet.is_empty() or packet.size() > 256: return
	multiplayer.send_bytes(var_to_bytes([sequence,packet]),1,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE,2)

func receive_voice_bytes(sender: int, bytes: PackedByteArray) -> void:
	if bytes.size() > 512 or bytes.is_empty(): return
	var data: Variant = bytes_to_var(bytes)
	if data is Dictionary:
		receive_protocol_message(sender,data)
		return
	if not data is Array: return
	if server_mode:
		if data.size() != 2 or not data[0] is int or not data[1] is PackedByteArray: return
		voice_relay.receive_from(sender,data[0],data[1])
	elif sender == 1:
		if data.size() != 4 or not data[0] is String or not data[1] is String or not data[2] is int or not data[3] is PackedByteArray: return
		voice_delivery(data[0],data[1],data[2],data[3])

# Raw reliable negotiation precedes RPCs, so incompatible RPC tables never load a world.
func receive_protocol_message(sender: int, data: Dictionary) -> void:
	if server_mode:
		if sender <= 1 or membership.has(sender) or data.get("kind") != "hello": return
		var compatible: bool = data.get("protocol", "") == PROTOCOL and data.get("version", "") == GAME_VERSION
		if compatible: compatible_peers[sender] = true
		else: compatible_peers.erase(sender)
		var message := "" if compatible else "Game versions differ. Install the same manual ZIP on every device (host version " + GAME_VERSION + "). Your saved progress is unchanged."
		multiplayer.send_bytes(var_to_bytes({"kind":"hello_reply","ok":compatible,"message":message}),sender,MultiplayerPeer.TRANSFER_MODE_RELIABLE,0)
	elif sender == 1 and data.get("kind") == "hello_reply" and local_room.is_empty():
		if data.get("ok", false) == true:
			begin_world_load()
			request_room.rpc_id(1, local_name, requested_room, creating, requested_capacity, identity_token, protocol_version)
		else:
			connection_deadline = 0
			denied = str(data.get("message", "Game version mismatch. Install the same manual ZIP."))
			connection_status.emit(denied)

func begin_world_load() -> void:
	# A reachable host can spend several frames restoring/importing a large save.
	# Give this phase its own budget instead of expiring the connection timer.
	preparing_world = true
	connection_deadline = Time.get_ticks_msec() + WORLD_LOAD_TIMEOUT_MS
	connection_status.emit("Host connected. Preparing your village; please wait…")

func publish_vfx(world: Node3D, at: Vector3, kind: String) -> void:
	if not server_mode: return
	for code: String in rooms:
		if rooms[code].world != world: continue
		for id: int in rooms[code].players:
			if connected(id): cosmetic_burst.rpc_id(id,code,at,kind)

@rpc("authority", "call_remote", "unreliable")
func cosmetic_burst(code: String, at: Vector3, kind: String) -> void:
	if server_mode or code != local_room or not at.is_finite() or kind not in ["dust","wood"]: return
	var ui := get_node_or_null("ClientUI")
	if ui != null and is_instance_valid(ui.world): preload("res://Scripts/VFX/village_vfx.gd").burst(ui.world,at,kind)
