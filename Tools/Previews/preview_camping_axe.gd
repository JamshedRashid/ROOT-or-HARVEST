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
	worker.role = "woodcutter"
	world.add_child(worker)
	worker.set_axe_variant(1)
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
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://Docs/woodcutter-camping-axe.png") == OK)
	worker.hide()
	var model: Node3D=load("res://Scenes/Visuals/CampingWoodcutterAxe.tscn").instantiate()
	world.add_child(model)
	root.size=Vector2i(400,400)
	camera.size=1.2
	camera.position=Vector3(0.5,0.1,3)
	camera.look_at(Vector3(0,-0.15,0))
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://Assets/Previews/camping_axe.png")
	print("WOODCUTTER AXE RENDER: PASS")
	quit()
