extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var catalog: GameCatalog = load("res://Content/game_catalog.tres")
	for catalog_data: BuildingData in catalog.buildings:
		var type := catalog_data.building_type
		if OS.get_cmdline_user_args().has("--pond-only") and type != "pond": continue
		if OS.get_cmdline_user_args().has("--well-only") and type != "drinking_well": continue
		var viewport := SubViewport.new()
		viewport.size = Vector2i(480, 360)
		viewport.transparent_bg = true
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var world := Node3D.new()
		viewport.add_child(world)
		var environment := WorldEnvironment.new()
		environment.environment = Environment.new()
		environment.environment.background_mode = Environment.BG_COLOR
		environment.environment.background_color = Color.TRANSPARENT
		environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.environment.ambient_light_color = Color.WHITE
		environment.environment.ambient_light_energy = 0.7
		world.add_child(environment)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-50, -30, 0)
		light.light_energy = 1.2
		world.add_child(light)
		var data: BuildingData = catalog.building_for(type)
		var model := data.building_scene.instantiate() as Building
		model.setup(Vector2i.ZERO, data)
		model.placement_confirmed = false
		model.set_process(false)
		world.add_child(model)
		for descendant: Node in model.find_children("*", "Label3D", true, false): descendant.hide()
		if model is ProductionBuilding: model.production_label.hide()
		if model is MilkCow: model.milk_label.hide()
		if model is Crop: model.growth_progress = 1.0; model.update_visual()
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 5.8 if model is Crop else 8.5
		camera.position = Vector3(13, 13, 13)
		world.add_child(camera)
		camera.look_at(Vector3(0, 0.5 if model is Crop else 1.2, 0))
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("res://Assets/Previews/" + type + ".png")
		viewport.queue_free()
		await process_frame
	quit()
