extends "res://Tests/friends_save_continue_integration.gd"

var crops: Array[Dictionary] = []

func verify(world: Node3D, label: String) -> void:
	var grid: GridManager = world.get_node("GridManager")
	var ground: float = world.get_node("FarmWork").height()
	for entry: Dictionary in crops:
		var crop := grid.get_building(entry.cell) as Crop
		check(crop != null, label + " restores " + entry.kind)
		if crop == null: continue
		check(is_equal_approx(crop.global_position.y, entry.y), label + " preserves saved root height " + entry.kind)
		# Restored authoritative crops resume growing while the client joins.
		check(absf(crop.growth_progress - 0.42) < 0.02 and crop.orientation == entry.turn, label + " preserves growth and rotation " + entry.kind)
		var stages: Array[Node3D] = [crop.stage_1, crop.stage_2, crop.stage_3, crop.stage_4]
		for index in range(stages.size()):
			var stage := stages[index]
			check(is_equal_approx(stage.global_position.y, ground), "%s %s stage %d roots at ground" % [label, entry.kind, index])
			var bottom := INF
			for mesh: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
				if mesh.mesh == null: continue
				var bounds: AABB = mesh.global_transform * mesh.get_aabb()
				bottom = minf(bottom, bounds.position.y)
			check(bottom <= ground + 0.001 and bottom >= ground - 0.25, "%s %s stage %d soil meets terrain" % [label, entry.kind, index])

func add_crop(world: Node3D, data: CropData, height: Variant = null) -> void:
	var grid: GridManager = world.get_node("GridManager")
	var save: Node = world.get_node("SaveManager")
	for y in range(2, 30):
		for x in range(2, 30):
			var cell := Vector2i(x, y)
			if not grid.can_place_footprint(cell, data.footprint): continue
			var turn := crops.size() % 4
			var entry := {"orientation": turn, "growth_progress": 0.42}
			if height != null: entry.position_y = height
			var crop := save.create_building(data, cell, entry) as Crop
			crop.set_process(false)
			crops.append({"cell": cell, "kind": data.building_type, "y": crop.global_position.y, "turn": turn})
			return
	check(false, "Free cell for " + data.building_type)

func run() -> void:
	test_port = 24913
	var solo_path := "user://savegame.json"
	var solo_before := FileAccess.get_file_as_bytes(solo_path)
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false, "Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var world: Node3D = ui.local_server.rooms[code].world
	var save: Node = world.get_node("SaveManager")
	var catalog: GameCatalog = world.get_node("BuildingPlacement").catalog
	for data: BuildingData in catalog.buildings:
		if data is CropData: add_crop(world, data)
	var registered := crops.size()
	for kind: String in ["coffee_plant", "peppermint_field", "cocoa_tree"]:
		for height: float in [0.0, -0.5, 4.0]: add_crop(world, catalog.building_for(kind), height)
	verify(world, "Host")
	check(save.save_game(), "All crop types and legacy root heights save")
	ui.local_server.publish_world(code)
	var remote := guest()
	await wait_join(remote)
	check(not remote.local_room.is_empty(), "Guest joins over real ENet")
	var remote_ui: ValleyClientUI = remote.get_node("ClientUI")
	verify(ui.world, "Host replica")
	verify(remote_ui.world, "Guest replica")
	await stop_guest(remote)
	await stop(host)
	host = launch(true)
	await wait_join(host)
	ui = host.get_node("ClientUI")
	verify(ui.local_server.rooms[code].world, "Reopened host")
	verify(ui.world, "Reopened replica")
	await stop(host)
	# Exercise the same fix in Solo without loading or replacing the player's save.
	var solo: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
	solo.get_node("SaveManager").save_path = "user://crop-grounding-solo-test.json"
	root.add_child(solo)
	await process_frame
	crops.clear()
	for data: BuildingData in catalog.buildings:
		if data is CropData: add_crop(solo, data)
	verify(solo, "Solo")
	solo.queue_free()
	await process_frame
	check(solo_before == FileAccess.get_file_as_bytes(solo_path), "Existing Solo save remains byte-for-byte unchanged")
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + code + ".json" + suffix))
	for path: String in [host_history, guest_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("CROP GROUNDING RESULT: %d registered crop types, all four stages; %d failures" % [registered, failures])
	quit(1 if failures else 0)
