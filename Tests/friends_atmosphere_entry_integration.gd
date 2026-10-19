extends "res://Tests/friends_save_continue_integration.gd"

func run() -> void:
	root.size = Vector2i(1280, 1000)
	test_port = 24862
	var client := launch(false)
	await wait_join(client)
	code = client.local_room
	if code.is_empty(): check(false, "host starts"); quit(1); return
	var ui: ValleyClientUI = client.get_node("ClientUI")
	await create_timer(0.2).timeout
	var atmosphere: Node3D = ui.world.get_node("WorldAtmosphere")
	check(ui.entry_gate.blocked and not ui.world.visible, "new player world is hidden during profession selection")
	if DisplayServer.get_name() != "headless":
		check(atmosphere.sky_material != null and atmosphere.has_node("Ocean") and atmosphere.stars.size() == 12, "hidden client still initializes ocean, sky and shooting stars")
	client.select_profession.rpc_id(1, "farmer")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if ui.session_active(): break
	check(ui.session_active() and ui.world.visible, "profession choice reveals the world")
	var world: Node3D = ui.local_server.rooms[code].world
	var cycle: DayNightCycle = world.get_node("DayNightCycle")
	var authority: Node3D = world.get_node("WorldAtmosphere")
	if DisplayServer.get_name() != "headless":
		var ocean: MeshInstance3D = atmosphere.get_node_or_null("Ocean")
		check(ocean != null and ocean.is_visible_in_tree() and ocean.material_override == atmosphere.water_material, "ocean is visible with existing animated water shader after entry")
		var holder: WorldEnvironment = ui.world.get_node("VillageLight")
		check(holder.environment.background_mode == Environment.BG_SKY and ui.world.get_node("CameraPivot/MainCamera").environment == holder.environment, "gameplay camera renders the existing sky")
	for phase: float in [0.02, 0.48, 0.75]:
		cycle.day_fraction = phase
		authority.weather = "sunny"
		authority.rain = 0.0
		authority.event = {"kind": "shower", "start": authority.elapsed, "seed": 15}
		authority.next_star = authority.elapsed + 1000.0
		ui.local_server.publish_world(code)
		await create_timer(0.15).timeout
		var local: DayNightCycle = ui.world.get_node("DayNightCycle")
		check(absf(local.day_fraction - cycle.day_fraction) < 0.01, "sunrise/sunset/night clock follows host: " + str(phase))
		if DisplayServer.get_name() != "headless":
			check(absf(float(atmosphere.sky_material.get_shader_parameter("daytime")) - local.day_fraction) < 0.01, "sky shader receives synchronized time")
			if phase == 0.75: check(atmosphere.stars.any(func(star: MeshInstance3D): return star.is_visible_in_tree()), "host meteor shower becomes visible at night")
			if "--capture-atmosphere" in OS.get_cmdline_user_args():
				var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
				ui.set_process(false)
				var terrain: Node3D = atmosphere.terrain
				camera.global_position = Vector3(terrain.ocean_x - 30, terrain.base_y + 18, terrain.center.z)
				camera.look_at(Vector3(terrain.ocean_x + 400, terrain.base_y + 20, terrain.center.z))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://friends-ocean-" + str(phase) + ".png")
	await stop(client)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + code + ".json" + suffix))
	for path: String in [guest_history, host_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("FRIENDS ATMOSPHERE ENTRY RESULT: %d failures" % failures)
	quit(1 if failures else 0)
