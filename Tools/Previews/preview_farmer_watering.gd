extends SceneTree

func _initialize() -> void: run.call_deferred()

func run() -> void:
	root.size = Vector2i(700,800)
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("dfE7dd")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.5
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40,-35,0)
	light.light_energy = 0.8
	world.add_child(light)
	var worker := VoxelFarmer.new()
	worker.role = "farmer"
	world.add_child(worker)
	worker.pose("IDLE",0,0,{})
	worker.sickle.hide()
	worker.hammer.hide()
	worker.fishing_rod.hide()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.3
	camera.position = Vector3(3,2.3,6)
	world.add_child(camera)
	camera.look_at(Vector3(0,1.3,0))
	worker.role="farmer"
	worker.set_watering_variant(1)
	worker.pose("IDLE",0,0,{})
	worker.axe.hide()
	worker.sickle.hide()
	worker.water_pail.show()
	worker.right_arm.rotation.x=-0.3
	worker.right_elbow.rotation.x=-0.4
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://Docs/farmer-watering-can.png")
	quit()
