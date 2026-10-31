extends SceneTree

func _initialize() -> void: run.call_deferred()

func run() -> void:
	for type: String in ["mill","drinking_well"]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(512,512)
		viewport.transparent_bg = true
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var world := Node3D.new()
		viewport.add_child(world)
		var environment := WorldEnvironment.new()
		environment.environment = Environment.new()
		environment.environment.background_mode = Environment.BG_COLOR
		environment.environment.background_color = Color(0,0,0,0)
		environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.environment.ambient_light_color = Color.WHITE
		environment.environment.ambient_light_energy = 0.5
		world.add_child(environment)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-45,-35,0)
		light.light_energy = 0.85
		world.add_child(light)
		var data: BuildingData = load("res://Content/Buildings/%s_data.tres" % type)
		var model: Node3D = data.visual_scene.instantiate()
		world.add_child(model)
		model.set_process(false)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 8.2 if type == "mill" else 4.2
		camera.position = Vector3(11,9,15) if type == "mill" else Vector3(7,6,9)
		world.add_child(camera)
		camera.look_at(Vector3(0,3.0 if type == "mill" else 1.45,0))
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png("res://Assets/Previews/%s.png" % type) == OK)
		viewport.queue_free()
		await process_frame
	print("KAYKIT MILL / WELL STORE RENDERS: PASS")
	quit()
