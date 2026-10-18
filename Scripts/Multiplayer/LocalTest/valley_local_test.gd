extends RefCounted
class_name ValleyLocalTest

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyClientUI

func _init(context: ValleyClientUI) -> void:
	ctx = context

func start_local_test() -> void:
	start_session(false)

func start_lan_host() -> void:
	if ctx.nickname.text.strip_edges().is_empty():
		ctx.status.text = "Choose your name."
		return
	start_session(true)

func start_session(lan: bool) -> void:
	if ctx.controller != null: ctx.controller.reset()
	ctx.network.close()
	ctx.stop_local_test()
	if ctx.world != null:
		ctx.world.queue_free()
		ctx.world = null
	ctx.actors.clear()
	ctx.network.latest.clear()
	ctx.network.local_room = ""
	ctx.applied_layout = ""
	ctx.applied_world = 0
	ctx.network.received_snapshots = 0
	ctx.local_container = Node.new()
	ctx.local_container.name = "LocalValleyTest"
	ctx.get_tree().root.add_child(ctx.local_container)
	var api := SceneMultiplayer.new()
	api.root_path = ctx.local_container.get_path()
	ctx.get_tree().set_multiplayer(api, ctx.local_container.get_path())
	ctx.local_server = ValleyNetwork.new()
	ctx.local_server.name = "Valley"
	ctx.local_server.local_testing = not lan
	ctx.local_server.lan_host_mode = lan
	ctx.local_server.village_name = ctx.village_title.text.strip_edges()
	ctx.local_server.starting_player_balance = ctx.starting_player_balance
	ctx.local_server.starting_village_balance = ctx.starting_village_balance
	ctx.local_container.add_child(ctx.local_server)
	var port := ctx.host_port if lan else 24778
	var error := ctx.local_server.listen(port)
	if error != OK:
		ctx.status.text = "Could not start the valley host (error %s). Close another running host and try again." % error
		ctx.stop_local_test()
		return
	var previous_code := ctx.room_code.text.strip_edges().to_lower()
	var prefix := "lan-" if lan else "sandbox-"
	var resume := (previous_code.begins_with(prefix) or previous_code == ctx.continue_code) and ctx.local_server.valid_room(previous_code) and preload("res://Scripts/Multiplayer/Client/valley_library.gd").exists(previous_code)
	var code := previous_code if resume else prefix + Crypto.new().generate_random_bytes(8).hex_encode()
	error = ctx.network.connect_to_server("127.0.0.1", port, ctx.nickname.text if not ctx.nickname.text.strip_edges().is_empty() else "Tester", code, not resume, int(ctx.capacity.value))
	if error != OK: ctx.status.text = "Local test connection could not start."
	else: ctx.status.text = "Opening your Wi-Fi valley. Keep this game open for friends to join." if lan else "Opening your isolated test valley. One tester can try all six characters."
	ctx.get_viewport().gui_release_focus()

func stop_local_test() -> void:
	if is_instance_valid(ctx.local_server): ctx.local_server.close()
	if is_instance_valid(ctx.local_container):
		var path := ctx.local_container.get_path()
		ctx.get_tree().set_multiplayer(null, path)
		ctx.local_container.queue_free()
	ctx.local_server = null
	ctx.local_container = null

