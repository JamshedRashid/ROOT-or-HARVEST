extends RefCounted
var network: Node
var accepted := 0
var rejected := 0

func _init(context: Node) -> void: network = context

func toggle(enabled: bool) -> void:
	if not network.server_mode: return
	var sender: int = network.multiplayer.get_remote_sender_id()
	if not network.membership.has(sender): return
	var code: String = network.membership[sender]
	var person: Dictionary = network.rooms[code].players[sender]
	if bool(person.get("voice_active", false)) == enabled: return
	person["voice_active"] = enabled
	network.publish_players(code)

func receive(sequence: int, packet: PackedByteArray) -> void:
	receive_from(network.multiplayer.get_remote_sender_id(), sequence, packet)

func receive_from(sender: int, sequence: int, packet: PackedByteArray) -> void:
	if not network.server_mode: return
	if not network.membership.has(sender): rejected += 1; return
	var code: String = network.membership[sender]
	var room: Dictionary = network.rooms[code]
	var person: Dictionary = room.players[sender]
	if not bool(person.get("voice_active", false)) or packet.is_empty() or packet.size() > 256 or sequence < 0 or sequence < int(person.get("voice_sequence", -1))-64 or person.get("voice_seen", {}).has(sequence):
		rejected += 1; return
	var now := Time.get_ticks_msec()
	var tokens := minf(8.0, float(person.get("voice_tokens", 8.0)) + maxf(0, now - int(person.get("voice_at", now))) * 0.06)
	person["voice_at"] = now
	if tokens < 1.0: person["voice_tokens"] = tokens; rejected += 1; return
	person["voice_tokens"] = tokens - 1.0
	person["voice_sequence"] = maxi(sequence, int(person.get("voice_sequence", -1)))
	if not person.has("voice_seen"): person["voice_seen"] = {}
	person.voice_seen[sequence] = true
	for old: int in person.voice_seen.keys():
		if old < int(person.voice_sequence)-64: person.voice_seen.erase(old)
	accepted += 1
	# The identity and room always come from authenticated server membership.
	for recipient: int in room.players:
		if recipient != sender and network.connected(recipient):
			network.multiplayer.send_bytes(var_to_bytes([code,str(person.identity),sequence,packet]),recipient,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE,2)
