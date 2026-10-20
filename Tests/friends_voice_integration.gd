extends "res://Tests/friends_save_continue_integration.gd"
var clients: Array = []
var branches: Array[Node] = []
var synthetic: Node

func new_client(name: String, identity: String = "", version: String = ValleyNetwork.PROTOCOL, room: String = "", create: bool = false) -> ValleyNetwork:
	var branch := Node.new()
	branch.name = name
	root.add_child(branch)
	branches.append(branch)
	var api := SceneMultiplayer.new()
	api.root_path = branch.get_path()
	set_multiplayer(api, branch.get_path())
	var client: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate() if name == "VoicePlayer1" else ValleyNetwork.new()
	client.name = "Valley"
	client.identity_token = identity if not identity.is_empty() else Crypto.new().generate_random_bytes(32).hex_encode()
	client.protocol_version = version
	branch.add_child(client)
	client.connect_to_server("127.0.0.1",test_port,name,code if room.is_empty() else room,create,6)
	return client

func send_frames(source: ValleyNetwork, start: int, count: int, skip: int = -1) -> void:
	for sequence in range(start,start+count):
		var frames := PackedVector2Array()
		for index in range(960):
			var sample := sin((index+sequence*960)*TAU*440/48000)*0.06
			frames.append(Vector2(sample,sample))
		synthetic.push_audio(frames)
		var packet: PackedByteArray = synthetic.pop_packet()
		check(not packet.is_empty() and packet.size() < 256, "synthetic 20ms audio is Opus-compressed within packet budget")
		if sequence != skip:
			source.send_voice(sequence,packet)
			source.peer.host.flush()
		await create_timer(0.022).timeout
	await create_timer(0.15).timeout

func run() -> void:
	check(bool(ProjectSettings.get_setting("audio/driver/enable_input.macos", false)), "Mac input unit is enabled before CoreAudio driver startup")
	var exports := ConfigFile.new()
	check(exports.load("res://export_presets.cfg") == OK and not str(exports.get_value("preset.2.options", "privacy/microphone_usage_description", "")).is_empty() and bool(exports.get_value("preset.2.options", "codesign/entitlements/audio_input", false)), "Mac exported app declares microphone purpose and audio-input entitlement")
	test_port = 24867
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	check(not code.is_empty(), "voice host joins existing saved-world architecture")
	if code.is_empty(): quit(1); return
	clients.append(host)
	host.select_profession.rpc_id(1,"farmer")
	for index in range(5):
		var peer := new_client("VoicePlayer"+str(index))
		await wait_join(peer)
		clients.append(peer)
		peer.select_profession.rpc_id(1,["woodcutter","builder","dairy","farmer","woodcutter"][index])
	await create_timer(0.2).timeout
	for attempt in range(300):
		await create_timer(0.02).timeout
		var ready := true
		for peer: ValleyNetwork in clients:
			if peer.has_node("ClientUI") and not peer.get_node("ClientUI").session_active(): ready = false
		if ready: break
	var host_ui: ValleyClientUI = host.get_node("ClientUI")
	for peer: ValleyNetwork in clients:
		if not peer.has_node("ClientUI"): continue
		var ui: ValleyClientUI = peer.get_node("ClientUI")
		ui.game_interface.close_menu()
		check(not ui.voice.microphone and not ui.voice.mic_wanted, "microphone defaults OFF on an independent client")
		check(ui.voice.available(), "pinned native Opus encoder and decoder are present")
		if peer != host: ui.root_control.hide()
	var server: ValleyNetwork = host_ui.local_server
	check(server.rooms[code].players.size() == 6, "six independent ENet peers share a village")
	await create_timer(1.0).timeout
	var bank: int = server.rooms[code].world.get_node("Inventory").money
	var before: Dictionary = server.rooms[code].world.get_node("ValleyEconomy").data().duplicate(true)
	var source: ValleyNetwork = clients[1]
	var source_id := source.identity_token.sha256_text()
	var listener: Node = clients[2].get_node("ClientUI").voice
	var local: Node = host_ui.voice
	synthetic = ClassDB.instantiate("OpusEncoderNode")
	synthetic.set("sample_rate",48000)
	synthetic.set("channels",1)
	synthetic.set("bit_rate",16000)
	source.voice_toggle.rpc_id(1,true)
	await create_timer(0.1).timeout
	await send_frames(source,1,10,4)
	check(local.received_packets > 0 and listener.received_packets > 0, "team voice reaches multiple listeners through the host relay")
	check(listener.decoded_frames > 0 and local.decoded_frames > 0, "received Opus audio reaches both listener playback buffers")
	check("Played" in listener.diagnostic_text(), "voice panel exposes live capture, receive and playback diagnostics")
	check(local.concealed_packets > 0, "missing voice packets invoke Opus packet-loss concealment")
	for peer: ValleyNetwork in clients:
		if peer != source: check(peer.voice_arrivals > 0, "voice reaches each of the five other network peers")
	var heard: int = local.received_packets
	var other_heard: int = listener.received_packets
	local.set_player_muted(source_id,true)
	await send_frames(source,11,5)
	check(local.received_packets == heard and listener.received_packets > other_heard, "individual mute affects only one listener")
	listener.set_all_muted(true)
	other_heard = listener.received_packets
	await send_frames(source,16,5)
	check(listener.received_packets == other_heard and not listener.microphone, "mute everyone blocks incoming audio without enabling a microphone")
	listener.set_all_muted(false)
	listener.set_player_volume(source_id,25)
	listener.set_master_volume(50)
	await send_frames(source,21,6)
	check(listener.received_packets > other_heard and listener.player_volume(source_id) == 25 and listener.master_volume == 50, "unmute everyone and independent volume controls work")
	check(local.player_muted(source_id) and local.master_volume == 100, "other listener's preferences remain unchanged")
	if not listener.speakers.has(source_id): listener.make_speaker(source_id,27)
	check(absf(float(listener.speakers[source_id].player.volume_db)-linear_to_db(0.125)) < 0.1, "master and per-player gain apply to actual playback")
	var prefs := ConfigFile.new()
	check(prefs.load(listener.config_path) == OK and prefs.get_value(source_id,"volume") == 25.0 and prefs.get_value("voice","volume") == 50.0, "local voice preferences persist without audio recording")
	var encoders: Array[Node] = []
	var previous_arrivals: Dictionary = {}
	for peer: ValleyNetwork in clients:
		var codec: Node = ClassDB.instantiate("OpusEncoderNode")
		codec.set("sample_rate",48000)
		codec.set("channels",1)
		codec.set("bit_rate",16000)
		encoders.append(codec)
		previous_arrivals[peer.get_instance_id()] = peer.voice_arrivals
		peer.voice_toggle.rpc_id(1,true)
	await create_timer(0.15).timeout
	var samples := PackedVector2Array()
	for index in range(960): samples.append(Vector2.ONE*sin(index*TAU*440/48000)*0.04)
	for frame in range(20):
		for index in range(clients.size()):
			encoders[index].push_audio(samples)
			clients[index].send_voice(100+frame,encoders[index].pop_packet())
		await create_timer(0.022).timeout
	await create_timer(0.15).timeout
	for peer: ValleyNetwork in clients: check(peer.voice_arrivals > int(previous_arrivals[peer.get_instance_id()]), "simultaneous six-player Opus traffic reaches every peer")
	for codec: Node in encoders: codec.free()
	var accepted: int = server.voice_relay.accepted
	var rejected: int = server.voice_relay.rejected
	var oversized := PackedByteArray(); oversized.resize(1024)
	source.voice_packet.rpc_id(1,27,oversized)
	source.voice_packet.rpc_id(1,1,PackedByteArray([1,2,3]))
	await create_timer(0.1).timeout
	check(server.voice_relay.accepted == accepted and server.voice_relay.rejected >= rejected+2, "oversized and replayed voice packets are rejected")
	source.voice_toggle.rpc_id(1,false)
	await create_timer(0.08).timeout
	source.voice_packet.rpc_id(1,28,PackedByteArray([1,2,3]))
	await create_timer(0.08).timeout
	check(server.voice_relay.accepted == accepted, "microphone OFF is enforced by the host relay")
	check(server.rooms[code].world.get_node("Inventory").money == bank and server.rooms[code].world.get_node("ValleyEconomy").data() == before, "voice changes no wallet, inventory, bank or saved economy")
	var isolated_code := "voice-isolated-"+Crypto.new().generate_random_bytes(4).hex_encode()
	var isolated := new_client("OtherVillage","",ValleyNetwork.PROTOCOL,isolated_code,true)
	await wait_join(isolated)
	check(isolated.local_room == isolated_code,"isolation test creates a different village on the same host")
	var isolated_arrivals: int = isolated.voice_arrivals
	source.voice_toggle.rpc_id(1,true)
	await create_timer(0.1).timeout
	await send_frames(source,300,5)
	check(isolated.voice_arrivals == isolated_arrivals,"voice never crosses into another village")
	var before_spoof: int = server.voice_relay.accepted
	source.multiplayer.send_bytes(var_to_bytes([isolated_code,"forged-identity",500,PackedByteArray([1,2,3])]),1,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE,2)
	await create_timer(0.1).timeout
	check(server.voice_relay.accepted == before_spoof,"clients cannot supply a forged relay room or speaker identity")
	isolated.close()
	var incompatible := new_client("OldVersion","","old-protocol")
	await create_timer(0.3).timeout
	check(incompatible.local_room.is_empty() and incompatible.denied.contains("versions differ"), "version mismatch is rejected with manual-ZIP instructions")
	incompatible.close()
	var save: Node = server.rooms[code].world.get_node("SaveManager")
	var account: Dictionary = server.rooms[code].world.get_node("ValleyEconomy").data().accounts[source_id]
	account.inventory["wood"] = 37
	account.money = 61234
	check(save.save_game(), "voice session saves ordinary personal progress")
	var source_token := source.identity_token
	source.close()
	await create_timer(0.1).timeout
	var rejoined := new_client("Reconnected",source_token)
	await wait_join(rejoined)
	account = server.rooms[code].world.get_node("ValleyEconomy").data().accounts[source_id]
	check(not rejoined.local_room.is_empty() and int(account.inventory.get("wood",0)) == 37 and int(account.money) == 61234, "reconnecting a voice player restores their identity and progress once")
	rejoined.close()
	host_ui.game_interface.open_menu("Voice")
	check(host_ui.actions_panel.visible and host_ui.actions_body.get_child_count() > 8, "speaker button's panel includes team and per-player controls")
	host_ui.game_interface.open_menu("Settings")
	check(host_ui.gameplay_settings.voice_section.get_child_count() > 8, "existing Settings contains voice controls beside existing audio settings")
	host_ui.gameplay_settings.close()
	for peer: ValleyNetwork in clients:
		if peer != host: peer.close()
	await stop(host)
	for branch: Node in branches:
		set_multiplayer(null,branch.get_path())
		branch.queue_free()
	synthetic.free()
	await process_frame
	await process_frame
	for saved_code: String in [code,isolated_code]:
		for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+saved_code+".json"+suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history+suffix))
	print("FRIENDS VOICE RESULT: %d failures" % failures)
	quit(1 if failures else 0)
