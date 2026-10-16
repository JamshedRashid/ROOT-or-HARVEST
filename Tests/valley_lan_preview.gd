extends SceneTree
var failures := 0
var preview_size := Vector2i(390, 844)
const OUT := "/Users/jamshedrashid/.codex/.chatgpt-projects/g-p-6a6762ea51d08191b1552262b3fb8871/work/friends-valley/"
func _initialize() -> void:
	run.call_deferred()
func shot(name: String) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = preview_size
	await process_frame
	await process_frame
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
	root.size = Vector2i(390, 844)
	var client: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(client)
	var ui: ValleyClientUI = client.get_node("ClientUI")
	await shot("wifi-lobby-phone")
	ui.start_lan_host()
	for attempt in range(300):
		await create_timer(0.02).timeout
		if not client.local_room.is_empty() and ui.world != null: break
	if ui.world == null:
		client.close(); ui.stop_local_test(); quit(1); return
	client.select_profession.rpc_id(1, "farmer")
	for attempt in range(150):
		await create_timer(0.02).timeout
		if client.latest.get("players", {}).get(str(client.multiplayer.get_unique_id()), {}).get("role", "") == "farmer": break
	await shot("wifi-third-person-phone")
	var hud_bounds := ui.hud.get_global_rect()
	if hud_bounds.end.y > 844:
		print("FAIL: HUD overflows phone: ", hud_bounds)
		failures += 1
	ui.open_actions()
	await shot("wifi-store-phone")
	var bounds := ui.actions_panel.get_global_rect()
	if bounds.end.x > 390 or bounds.end.y > 844:
		print("FAIL: store overflows phone: ", bounds)
		failures += 1
	ui.actions_panel.hide()
	preview_size = Vector2i(1280, 800)
	root.mode = Window.MODE_WINDOWED
	root.size = preview_size
	ui.layout()
	await shot("wifi-third-person-desktop")
	ui.cycle_camera()
	await shot("wifi-first-person-desktop")
	ui.cycle_camera()
	await shot("wifi-isometric-desktop")
	client.close()
	ui.stop_local_test()
	client.queue_free()
	await process_frame
	print("VALLEY LAN PREVIEW RESULT: %s failures" % failures)
	quit(1 if failures else 0)
