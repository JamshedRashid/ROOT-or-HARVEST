extends Node
## Team audio only. No audio is written to files; only local preferences persist.
const RATE := 48000
const FRAME := 960
var client: Node
var config := ConfigFile.new()
var config_path := "user://friends_voice.cfg"
var test_owned := false
var mic_wanted := false
var microphone := false
var permission_pending := false
var suspended := false
var master_volume := 100.0
var mute_all := false
var encoder: Node
var sequence := 0
var speakers: Dictionary = {}
var captured_packets := 0
var received_packets := 0
var concealed_packets := 0
var rejected_packets := 0
var input_setting_before := false
var resample_frames := PackedVector2Array()
var resample_cursor := 0.0
var hud: HBoxContainer
var mic_indicator: TextureRect
var mic_button: Button
var speaker_button: Button
var mic_toggles: Array = []
var all_toggles: Array = []
var player_controls: Array = []
var roster_signature := ""
var panel_body: Node
var status_text := ""
var status_labels: Array = []
var input_peak := 0.0
var capture_started := 0
var last_input := 0
var decoded_frames := 0
var recovery_attempts := 0
var last_signal := 0
var capture_rate := 0.0

func initialize(context: Node) -> void:
	client = context
	test_owned = client.Library.test_context()
	if test_owned: config_path = client.joined_history_path + ".voice"
	config.load(config_path)
	mic_wanted = bool(config.get_value("voice", "microphone", false))
	master_volume = clampf(float(config.get_value("voice", "volume", 100)), 0, 100)
	mute_all = bool(config.get_value("voice", "mute_all", false))
	client.network.voice_received.connect(receive)
	client.network.voice_reset.connect(reset)
	if get_tree().has_signal("on_request_permissions_result"):
		get_tree().connect("on_request_permissions_result", permission_result)
	hud = HBoxContainer.new()
	hud.add_theme_constant_override("separation", 6)
	client.root_control.add_child(hud)
	mic_button = client.game_interface.make_button("OFF", func(): set_microphone(not mic_wanted))
	mic_button.icon = client.game_interface.Retro.pixel_icon(load("res://Assets/Icons/voice_mic.svg"))
	mic_button.tooltip_text = "Microphone OFF · click to speak to your village"
	speaker_button = client.game_interface.make_button("", func(): client.game_interface.open_menu("Voice"))
	speaker_button.icon = client.game_interface.Retro.pixel_icon(load("res://Assets/Icons/voice_speaker.svg"))
	speaker_button.tooltip_text = "Team voice · local mute and volume controls"
	for button: Button in [mic_button, speaker_button]:
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 28)
		button.custom_minimum_size = Vector2(84 if button == mic_button else 52, 48)
		hud.add_child(button)
	if OS.has_feature("ios"):
		mic_indicator = TextureRect.new()
		mic_indicator.texture = mic_button.icon
		mic_indicator.custom_minimum_size = Vector2(22, 22)
		mic_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mic_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mic_indicator.modulate = Color("94e884")
		mic_indicator.hide()
		client.root_control.add_child(mic_indicator)

func available() -> bool:
	return ClassDB.class_exists("OpusEncoderNode") and ClassDB.class_exists("OpusDecoderNode")

func save_preferences() -> bool:
	config.set_value("voice", "microphone", mic_wanted)
	config.set_value("voice", "volume", master_volume)
	config.set_value("voice", "mute_all", mute_all)
	if config.save(config_path + ".tmp") != OK: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(config_path + ".tmp"), ProjectSettings.globalize_path(config_path)) == OK

func player_muted(identity: String) -> bool: return bool(config.get_value(identity, "muted", false))
func player_volume(identity: String) -> float: return clampf(float(config.get_value(identity, "volume", 100)), 0, 100)

func set_player_muted(identity: String, value: bool) -> void:
	config.set_value(identity, "muted", value)
	if value: drop_speaker(identity)
	save_preferences()

func set_player_volume(identity: String, value: float) -> void:
	config.set_value(identity, "volume", clampf(value, 0, 100))
	if value <= 0: drop_speaker(identity)
	update_gains()
	save_preferences()

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0, 100)
	if master_volume <= 0: clear_speakers()
	update_gains()
	save_preferences()

func set_all_muted(value: bool) -> void:
	mute_all = value
	# "Unmute everyone" also clears individual mutes, on this device only.
	if not value:
		for identity: String in config.get_sections():
			if identity != "voice": config.set_value(identity, "muted", false)
	clear_speakers()
	save_preferences()

func set_microphone(value: bool) -> void:
	mic_wanted = value
	recovery_attempts = 0
	if not value: stop_capture()
	save_preferences()
	if value and client.session_active(): start_capture()

func permission_result(permission: String, granted: bool) -> void:
	if permission != "android.permission.RECORD_AUDIO": return
	permission_pending = false
	# Android starts the native recorder before emitting this callback, even if
	# the player switched OFF or left the village while the dialog was open.
	if granted:
		if OS.has_feature("android"): release_permission_recorder()
		if mic_wanted and not suspended and client.session_active(): start_capture()
	elif not granted:
		mic_wanted = false
		status_text = "Microphone permission denied. You can still listen and play."
		save_preferences()

func release_permission_recorder() -> void:
	# JNI starts the driver directly, bypassing AudioServer's active flag.
	# Adopt that recorder first (ERR_ALREADY_IN_USE is expected), then stop it.
	# A lone set_active(false) would do nothing while the flag is still false.
	var previous := bool(ProjectSettings.get_setting_with_override("audio/driver/enable_input"))
	ProjectSettings.set_setting("audio/driver/enable_input", true)
	AudioServer.set_input_device_active(true)
	AudioServer.set_input_device_active(false)
	ProjectSettings.set_setting("audio/driver/enable_input", previous)

func start_capture() -> void:
	if microphone or permission_pending or suspended or not client.session_active(): return
	if not AudioServer.has_method("set_input_device_active") or not AudioServer.has_method("get_input_mix_rate"):
		status_text = "Voice input needs Godot 4.7.2 or a runtime with microphone frame capture. Update Godot on this device."
		mic_wanted = false
		save_preferences()
		return
	if OS.has_feature("macos") and not bool(ProjectSettings.get_setting_with_override("audio/driver/enable_input")):
		status_text = "Mac microphone input was not initialized. Pull the latest project, then restart Godot and the game."
		mic_wanted = false
		save_preferences()
		return
	if not available() or AudioServer.get_driver_name() == "Dummy":
		status_text = "Microphone input is unavailable on this runtime." if available() else codec_problem()
		mic_wanted = false
		save_preferences()
		return
	if OS.has_feature("android") and not OS.get_granted_permissions().has("android.permission.RECORD_AUDIO"):
		permission_pending = true
		status_text = "Allow microphone access to speak."
		if OS.request_permission("android.permission.RECORD_AUDIO"):
			permission_pending = false
		else: return
	input_setting_before = bool(ProjectSettings.get_setting_with_override("audio/driver/enable_input"))
	ProjectSettings.set_setting("audio/driver/enable_input", true)
	var selected := str(config.get_value("voice", "device", "Default"))
	AudioServer.input_device = selected if AudioServer.get_input_device_list().has(selected) else "Default"
	var error := AudioServer.set_input_device_active(true)
	if error != OK:
		# Godot may mark the input active even when the native driver failed.
		AudioServer.set_input_device_active(false)
		ProjectSettings.set_setting("audio/driver/enable_input", input_setting_before)
		mic_wanted = false
		status_text = "Microphone could not start (error %s). Check system permission and the selected device." % error
		if OS.has_feature("macos"): status_text += " macOS System Settings > Privacy & Security > Microphone: enable Godot (or the exported game), then restart it."
		save_preferences()
		return
	encoder = ClassDB.instantiate("OpusEncoderNode")
	encoder.set("sample_rate", RATE)
	encoder.set("channels", 1)
	encoder.set("bit_rate", 16000)
	encoder.set("application", 2048)
	microphone = true
	capture_started = Time.get_ticks_msec()
	last_input = capture_started
	last_signal = capture_started
	capture_rate = 0
	input_peak = 0
	status_text = ""
	client.network.voice_toggle.rpc_id(1, true)

func stop_capture() -> void:
	if microphone:
		AudioServer.set_input_device_active(false)
		ProjectSettings.set_setting("audio/driver/enable_input", input_setting_before)
		if not client.network.server_mode and not client.network.local_room.is_empty() and client.network.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			client.network.voice_toggle.rpc_id(1, false)
	microphone = false
	input_peak = 0
	if is_instance_valid(encoder): encoder.free()
	encoder = null
	resample_frames.clear()
	resample_cursor = 0
	capture_rate = 0

func codec_problem() -> String:
	if OS.has_feature("ios"): return "Voice is unavailable in this iPhone build: the iOS voice codec must be built and bundled on a Mac."
	if OS.has_feature("web"): return "Team voice is unavailable in this browser build. Use the native Windows, Mac or Android app."
	return "Voice codec is missing for this device. Reinstall the complete game package, including its native libraries."

func retry_capture() -> void:
	if permission_pending:
		status_text = "Answer the microphone permission dialog first."
		return
	stop_capture()
	set_microphone(true)

func recover_stalled_input() -> void:
	if recovery_attempts >= 1:
		stop_capture()
		mic_wanted = false
		status_text = "No microphone data after retry. Check microphone permission and select a working input, then tap Retry microphone."
		save_preferences()
		return
	recovery_attempts += 1
	stop_capture()
	start_capture()
	if microphone: status_text = "Reconnecting microphone…"

func pump_capture() -> void:
	var input_rate := AudioServer.get_input_mix_rate()
	if input_rate <= 0:
		stop_capture()
		mic_wanted = false
		status_text = "No microphone sample rate is available."
		save_preferences()
		return
	var count := AudioServer.get_input_frames_available()
	# Drop stale input after a long frame; never queue old speech behind gameplay.
	if count > int(input_rate * 0.16):
		AudioServer.get_input_frames(count - int(input_rate * 0.08))
		count = AudioServer.get_input_frames_available()
	if count <= 0:
		if Time.get_ticks_msec() - last_input > 6000: recover_stalled_input()
		return
	var frames := AudioServer.get_input_frames(mini(count, int(input_rate * 0.08)))
	if not frames.is_empty():
		last_input = Time.get_ticks_msec()
		status_text = ""
	for sample: Vector2 in frames: input_peak = maxf(input_peak, maxf(absf(sample.x), absf(sample.y)))
	if input_peak > 0.002: last_signal = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - last_signal > 8000:
		status_text = "Input is silent. Speak and check the input meter; if it stays at zero, check device mute, permission and microphone selection."
	# Headset / mobile audio routing can change the rate during a session.
	if capture_rate != input_rate:
		resample_frames.clear()
		resample_cursor = 0
		capture_rate = input_rate
	if is_equal_approx(input_rate, RATE): encoder.push_audio(frames)
	else:
		resample_frames.append_array(frames)
		var converted := PackedVector2Array()
		var ratio := input_rate / RATE
		while resample_cursor + 1 < resample_frames.size():
			var index := int(resample_cursor)
			converted.append(resample_frames[index].lerp(resample_frames[index + 1], resample_cursor - index))
			resample_cursor += ratio
		var used := int(resample_cursor)
		resample_frames = resample_frames.slice(used)
		resample_cursor -= used
		encoder.push_audio(converted)
	for frame in range(4):
		if not encoder.has_packet(): break
		var packet: PackedByteArray = encoder.pop_packet()
		if packet.is_empty() or packet.size() > 256: continue
		sequence += 1
		client.network.send_voice(sequence, packet)
		captured_packets += 1

func make_speaker(identity: String, first_sequence: int) -> Dictionary:
	var decoder: Node = ClassDB.instantiate("OpusDecoderNode")
	decoder.set("sample_rate", RATE)
	decoder.set("channels", 1)
	var player := AudioStreamPlayer.new()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = RATE
	generator.buffer_length = 0.12
	player.stream = generator
	add_child(player)
	player.play()
	var state := {"decoder": decoder, "player": player, "playback": player.get_stream_playback(), "queue": {}, "expected": first_sequence, "due": Time.get_ticks_msec() + 60, "last": Time.get_ticks_msec(), "loss": 0}
	speakers[identity] = state
	update_gains()
	return state

func receive(identity: String, packet_sequence: int, packet: PackedByteArray) -> void:
	if not client.session_active() or not available() or mute_all or master_volume <= 0 or player_muted(identity) or player_volume(identity) <= 0: return
	var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	if identity == str(own.get("identity", "")) or packet.is_empty() or packet.size() > 256: return
	var now := Time.get_ticks_msec()
	if speakers.has(identity) and (now - int(speakers[identity].last) > 300 or packet_sequence - int(speakers[identity].expected) > 25): drop_speaker(identity)
	var state: Dictionary = speakers[identity] if speakers.has(identity) else make_speaker(identity, packet_sequence)
	if packet_sequence < int(state.expected) or state.queue.has(packet_sequence): return
	if state.queue.size() >= 8: rejected_packets += 1; return
	state.queue[packet_sequence] = packet
	state.last = now
	received_packets += 1

func pump_playback() -> void:
	var now := Time.get_ticks_msec()
	var identities: Dictionary = {}
	for person: Dictionary in client.network.latest.get("players", {}).values(): identities[str(person.get("identity", ""))] = true
	for identity: String in speakers.keys():
		var state: Dictionary = speakers[identity]
		if not identities.has(identity) or now - int(state.last) > 200 or now - int(state.due) > 120:
			drop_speaker(identity); continue
		for chunk in range(4):
			if now < int(state.due): break
			var frames: PackedVector2Array
			if state.queue.has(int(state.expected)):
				frames = state.decoder.decode_frame(state.queue[int(state.expected)])
				state.queue.erase(int(state.expected))
				state.loss = 0
			elif int(state.loss) < 3:
				frames = state.decoder.decode_dropped()
				state.loss = int(state.loss) + 1
				concealed_packets += 1
			else: drop_speaker(identity); break
			state.expected = int(state.expected) + 1
			state.due = int(state.due) + 20
			if frames.size() != FRAME: rejected_packets += 1; continue
			if not state.playback.can_push_buffer(frames.size()): drop_speaker(identity); break
			if state.playback.push_buffer(frames): decoded_frames += frames.size()

func update_gains() -> void:
	for identity: String in speakers:
		var gain := master_volume * player_volume(identity) / 10000.0
		speakers[identity].player.volume_db = linear_to_db(maxf(0.00001, gain))

func drop_speaker(identity: String) -> void:
	if not speakers.has(identity): return
	var state: Dictionary = speakers[identity]
	state.player.stop()
	state.player.queue_free()
	state.decoder.free()
	speakers.erase(identity)

func clear_speakers() -> void:
	for identity: String in speakers.keys(): drop_speaker(identity)

func reset() -> void:
	stop_capture()
	clear_speakers()
	sequence = 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: suspended = true; stop_capture(); clear_speakers()
	elif what == NOTIFICATION_APPLICATION_RESUMED: suspended = false

func _process(_delta: float) -> void:
	input_peak = move_toward(input_peak, 0, _delta * 0.8)
	for index in range(status_labels.size()-1,-1,-1):
		var label: Node = status_labels[index].get_ref()
		if label == null: status_labels.remove_at(index)
		elif label.is_visible_in_tree(): label.text = diagnostic_text()
	var active: bool = client.session_active()
	var playing: bool = active and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened()
	hud.visible = playing and mic_indicator == null
	if mic_indicator != null:
		mic_indicator.position = MobileRuntime.safe_rect().position + Vector2(12, 48)
		mic_indicator.visible = playing and microphone and input_peak > 0.002
	hud.position = Vector2(12, 110 if client.get_viewport().get_visible_rect().size.x < 600 else 58)
	mic_button.text = "WAIT" if permission_pending else ("ON" if microphone else "OFF")
	mic_button.modulate = Color("94e884") if microphone else Color.WHITE
	mic_button.tooltip_text = "Microphone " + mic_button.text + (" · " + status_text if not status_text.is_empty() else "")
	speaker_button.modulate = Color("e69b80") if mute_all else Color.WHITE
	for index in range(mic_toggles.size()-1,-1,-1):
		var button: Node = mic_toggles[index].get_ref()
		if button == null: mic_toggles.remove_at(index)
		else: button.set_pressed_no_signal(mic_wanted)
	for index in range(all_toggles.size()-1,-1,-1):
		var button: Node = all_toggles[index].get_ref()
		if button == null: all_toggles.remove_at(index)
		else: button.set_pressed_no_signal(mute_all)
	for entry: Dictionary in player_controls:
		var button: Node = entry.button.get_ref()
		if button != null: button.set_pressed_no_signal(player_muted(entry.identity))
	if not active or suspended:
		if microphone: stop_capture()
		if not speakers.is_empty(): clear_speakers()
		return
	if mic_wanted and not microphone and not permission_pending: start_capture()
	if microphone: pump_capture()
	pump_playback()
	var signature := ""
	for person: Dictionary in client.network.latest.get("players", {}).values(): signature += str(person.get("identity", "")) + str(person.get("name", ""))
	if signature != roster_signature:
		roster_signature = signature
		if is_instance_valid(panel_body) and client.game_interface.menu == "Voice": populate(panel_body)
		if client.gameplay_settings.opened(): populate(client.gameplay_settings.voice_section)

func heading(body: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)

func slider(body: Node, title: String, value: float, callback: Callable) -> void:
	var label := Label.new()
	label.text = title + " · %d%%" % value
	body.add_child(label)
	var control := HSlider.new()
	control.min_value = 0
	control.max_value = 100
	control.step = 1
	control.value = value
	control.custom_minimum_size = Vector2(200, 44)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(control)
	control.value_changed.connect(func(amount: float): label.text = title + " · %d%%" % amount; callback.call(amount))

func populate(body: Node) -> void:
	if not is_instance_valid(body): return
	for child: Node in body.get_children(): body.remove_child(child); child.queue_free()
	if body == client.actions_body:
		panel_body = body
		body.add_child(client.game_interface.make_button("< Back to village", client.game_interface.close_menu))
	heading(body, "TEAM VOICE")
	heading(body, "Your listening choices affect only you.")
	if not available(): heading(body, codec_problem())
	var diagnostic := Label.new()
	diagnostic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagnostic.text = diagnostic_text()
	body.add_child(diagnostic)
	status_labels.append(weakref(diagnostic))
	var mic := CheckButton.new()
	mic.text = "Microphone ON / OFF"
	mic.button_pressed = mic_wanted
	mic.custom_minimum_size.y = 48
	body.add_child(mic)
	mic_toggles.append(weakref(mic))
	mic.toggled.connect(set_microphone)
	body.add_child(client.game_interface.make_button("Retry microphone", retry_capture))
	slider(body, "Master voice volume", master_volume, set_master_volume)
	var all := CheckButton.new()
	all.text = "Mute everyone"
	all.button_pressed = mute_all
	all.custom_minimum_size.y = 48
	body.add_child(all)
	all_toggles.append(weakref(all))
	all.toggled.connect(set_all_muted)
	var unmute: Button = client.game_interface.make_button("UNMUTE EVERYONE", func(): set_all_muted(false))
	body.add_child(unmute)
	var devices := AudioServer.get_input_device_list()
	if devices.is_empty(): devices.append("Default")
	var device := OptionButton.new()
	device.custom_minimum_size.y = 48
	var selected_device := str(config.get_value("voice", "device", "Default"))
	for name: String in devices:
		device.add_item(name)
		if name == selected_device: device.select(device.item_count-1)
	device.disabled = devices.size() < 2
	heading(body, "Microphone device")
	body.add_child(device)
	device.item_selected.connect(func(index: int):
		config.set_value("voice", "device", device.get_item_text(index))
		recovery_attempts = 0
		save_preferences()
		if microphone: stop_capture(); start_capture())
	var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	player_controls.clear()
	for person: Dictionary in client.network.latest.get("players", {}).values():
		var identity := str(person.get("identity", ""))
		if identity == str(own.get("identity", "")): continue
		heading(body, str(person.get("name", "Villager")))
		var muted := CheckButton.new()
		muted.text = "Mute this player"
		muted.button_pressed = player_muted(identity)
		muted.custom_minimum_size.y = 48
		body.add_child(muted)
		player_controls.append({"identity": identity, "button": weakref(muted)})
		muted.toggled.connect(func(value: bool): set_player_muted(identity, value))
		slider(body, "Player voice volume", player_volume(identity), func(value: float): set_player_volume(identity, value))

func _exit_tree() -> void:
	stop_capture()
	clear_speakers()
	if test_owned:
		for suffix: String in ["", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(config_path + suffix))

func diagnostic_text() -> String:
	var level := int(clampf(input_peak, 0, 1) * 100)
	var text := "Microphone %s · Input level %d%%\nSent %d · Received %d · Played %d frames" % ["ON" if microphone else "OFF", level, captured_packets, received_packets, decoded_frames]
	text += "\nInput: %s · %s" % [AudioServer.input_device, AudioServer.get_driver_name()]
	if not status_text.is_empty(): text += "\n" + status_text
	return text
