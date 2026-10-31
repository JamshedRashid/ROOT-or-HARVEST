extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
	test_port = 24869
	var host := launch(false)
	await wait_join(host)
	check(not host.local_room.is_empty(), "hardware test connects its local host")
	if host.local_room.is_empty(): quit(2); return
	code = host.local_room
	host.select_profession.rpc_id(1,"farmer")
	var ui: ValleyClientUI = host.get_node("ClientUI")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if ui.session_active(): break
	var remote := guest()
	await wait_join(remote)
	remote.select_profession.rpc_id(1, "woodcutter")
	var remote_ui: ValleyClientUI = remote.get_node("ClientUI")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if remote_ui.session_active(): break
	remote_ui.voice.set_all_muted(false)
	remote_ui.voice.set_master_volume(100)
	remote_ui.voice.set_player_muted(host.identity_token.sha256_text(), false)
	remote_ui.voice.set_player_volume(host.identity_token.sha256_text(), 100)
	ui.game_interface.close_menu()
	print("HARDWARE AUDIO DRIVER: ", AudioServer.get_driver_name())
	ui.voice.set_microphone(true)
	await create_timer(2.0).timeout
	print("HARDWARE MICROPHONE OPENED: ", ui.voice.microphone)
	print("HARDWARE OPUS PACKETS: ", ui.voice.captured_packets)
	print("HARDWARE RELAY ACCEPTED/REJECTED: ", ui.local_server.voice_relay.accepted, "/", ui.local_server.voice_relay.rejected)
	print("HARDWARE REMOTE RECEIVED: ", remote_ui.voice.received_packets)
	print("HARDWARE REMOTE PLAYBACK FRAMES: ", remote_ui.voice.decoded_frames)
	var pipeline: bool = remote_ui.voice.received_packets > 0 and remote_ui.voice.decoded_frames > 0
	var opened: bool = ui.voice.microphone
	var packets: int = ui.voice.captured_packets
	check(opened and packets > 0 and pipeline, "Windows microphone reaches remote decoded playback")
	ui.voice.recover_stalled_input()
	check(ui.voice.microphone and ui.voice.recovery_attempts == 1, "one stalled-input recovery reopens the native device")
	await create_timer(1.0).timeout
	check(ui.voice.captured_packets > packets, "reopened microphone sends fresh audio")
	ui.voice.recover_stalled_input()
	check(not ui.voice.microphone and not ui.voice.mic_wanted and ui.voice.status_text.contains("after retry"), "repeated capture stalls stop instead of endlessly reopening hardware")
	ui.voice.retry_capture()
	check(ui.voice.microphone and ui.voice.recovery_attempts == 0, "Retry microphone explicitly starts a fresh attempt")
	ui.voice._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not ui.voice.microphone and ui.voice.mic_wanted, "phone pause stops capture while preserving user preference")
	ui.voice._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await create_timer(0.3).timeout
	check(ui.voice.microphone, "capture resumes after returning to the village")
	ui.voice.set_microphone(false)
	packets = ui.voice.captured_packets
	await create_timer(0.2).timeout
	print("HARDWARE OFF STOPS PACKETS: ", not ui.voice.microphone and packets == ui.voice.captured_packets)
	check(not ui.voice.microphone and packets == ui.voice.captured_packets, "OFF stops transmitted audio")
	ui.voice.permission_pending = true
	ui.voice.set_microphone(false)
	ui.voice.permission_result("android.permission.RECORD_AUDIO", true)
	check(not ui.voice.microphone and not ui.voice.mic_wanted and not ui.voice.permission_pending, "late permission grant cannot undo OFF")
	ui.voice.mic_wanted = true
	ui.voice.permission_result("android.permission.RECORD_AUDIO", false)
	check(not ui.voice.mic_wanted and ui.voice.status_text.contains("denied"), "permission denial leaves microphone OFF with explanation")
	if not opened: print("HARDWARE BLOCKER: ", ui.voice.status_text)
	await stop_guest(remote)
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for history: String in [host_history, guest_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(history+suffix))
	print("No audio was recorded or saved. Human audibility and cross-device acoustics are unverified.")
	print("HARDWARE VOICE RESULT: %d failures" % failures)
	quit(0 if failures == 0 else 2)
