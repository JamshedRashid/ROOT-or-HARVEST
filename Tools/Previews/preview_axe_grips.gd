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
	for variant in [0,1]:
		worker.set_axe_variant(variant)
		for state in ["IDLE","CHOPPING"]:
			worker.pose(state,0.1,0.25,{})
			worker.sickle.hide()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://Docs/axe-grip-"+str(variant)+"-"+state.to_lower()+".png")
	worker.hide()
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.position=Vector3.ZERO
	camera.rotation=Vector3.ZERO
	camera.fov=75
	var controller=preload("res://Scripts/Multiplayer/Client/valley_controller.gd").new(null)
	for variant in [0,1]:
		worker.set_axe_variant(variant)
		worker.pose("IDLE",0,0,{})
		var arm: Node3D=worker.right_arm.duplicate()
		controller.strip_tools(arm)
		camera.add_child(arm)
		arm.position=Vector3(0.6,-1.05,-0.3)
		arm.rotation=Vector3(-1.05,0,PI+0.15)
		arm.scale=Vector3(0.9,1.1,0.9)
		var tool: Node3D=worker.axe.duplicate()
		arm.add_child(tool)
		tool.position=Vector3(0.03,-0.8,0.1)
		tool.rotation=Vector3(PI,0,PI)
		tool.get_child(0).rotation=Vector3(PI,-PI/2,0)
		tool.show()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://Docs/axe-grip-"+str(variant)+"-first-person.png")
		arm.queue_free()
		await process_frame
	print("AXE GRIP RENDERS: idle, chopping and first-person for both skins")
	quit()
