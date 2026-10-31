extends SceneTree
const Bits = preload("res://Scripts/Characters/resource_bits_visuals.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(1440,900)
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("e2e9df")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.5
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45,-30,0)
	light.light_energy = 0.85
	world.add_child(light)
	var names := ["Leaf log","Plain log","Normal wood pile","Single oak plank","Oak planks - Small","Oak planks - Medium","Oak planks - Large","Metal water bucket"]
	var models: Array[Node3D] = [Bits.model("Wood_Log_A",1),Bits.model("Wood_Log_B",1),Bits.model("Wood_Log_Stack",1),Bits.model("Wood_Plank_A",1),Bits.model("Wood_Planks_Stack_Small",1),Bits.model("Wood_Planks_Stack_Medium",1),Bits.model("Wood_Planks_Stack_Large",1),Bits.bucket(true)]
	for i in range(models.size()):
		var point := Vector3((i%4-1.5)*3,0,floori(i/4.0)*4-2)
		world.add_child(models[i])
		models[i].position = point
		if i < 2: models[i].position.y = 0.3
		if i == 7: models[i].position.y = 0.56; models[i].scale = Vector3.ONE*2
		var text := Label3D.new()
		text.text = names[i]
		text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		text.font_size = 32
		text.pixel_size = 0.008
		text.modulate = Color("24372b")
		text.outline_size = 0
		text.position = point+Vector3(0,-0.15,1.15)
		world.add_child(text)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8
	camera.position = Vector3(0,10,14)
	world.add_child(camera)
	camera.look_at(Vector3(0,0.3,0))
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://Docs/resource-bits-models.png") == OK)
	print("RESOURCE BITS VISUAL CHECK: rendered selected logs, oak planks and corrected metal bucket")
	quit()
