extends "res://Tests/friends_save_continue_integration.gd"

func verify(world: Node3D) -> void:
	var ground: float = world.get_node("FarmWork").height()
	for cell: Vector2i in [Vector2i(24, 24), Vector2i(25, 24), Vector2i(26, 24)]:
		var crop: Crop = world.get_node("GridManager").get_building(cell)
		for stage: Node3D in [crop.stage_1, crop.stage_2, crop.stage_3, crop.stage_4]:
			check(is_equal_approx(stage.global_position.y, ground), "tree model root sits on ground at saved building height %s" % crop.global_position.y)

func run() -> void:
	test_port = 24866
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var world: Node3D = ui.local_server.rooms[code].world
	var save: Node = world.get_node("SaveManager")
	var index := 0
	for kind: String in ["tree_farm", "oak_tree_farm", "red_oak_tree_farm"]:
		save.create_building(save.get_building_data(kind), Vector2i(24 + index, 24), {"position_y": [0.0, 1.7, -0.5][index]})
		index += 1
	verify(world)
	check(save.save_game(), "ground-aligned tree farms save without changing world coordinates")
	ui.local_server.publish_world(code)
	await create_timer(0.2).timeout
	verify(ui.world)
	await stop(host)
	host = launch(true)
	await wait_join(host)
	ui = host.get_node("ClientUI")
	verify(ui.local_server.rooms[code].world)
	verify(ui.world)
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + code + ".json" + suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history + suffix))
	print("TREE FARM GROUND RESULT: %d failures" % failures)
	quit(1 if failures else 0)
