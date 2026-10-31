extends SceneTree
const Clouds = preload("res://Scripts/World/sky_cloud_library.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(1280,720)
	var world := Node3D.new()
	root.add_child(world)
	var holder := WorldEnvironment.new()
	holder.environment = Environment.new()
	holder.environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	var material := ShaderMaterial.new()
	material.shader = preload("res://Assets/Shaders/valley_sky.gdshader")
	sky.sky_material = material
	holder.environment.sky = sky
	world.add_child(holder)
	var camera := Camera3D.new()
	camera.fov = 85
	world.add_child(camera)
	var output := "res://Docs/SkyPreviews"
	DirAccess.make_dir_recursive_absolute(output)
	var brightness: Dictionary = {}
	var scenarios := [
		["dawn",0.02,0.2,0.0,0,1],
		["morning",0.12,0.25,0.0,1,1],
		["noon",0.25,0.3,0.0,1,1],
		["afternoon",0.38,0.3,0.0,1,1],
		["sunset",0.48,0.2,0.0,2,1],
		["night",0.75,0.2,0.0,3,1],
		["moonrise",0.52,0.2,0.0,3,1],
		["storm",0.25,0.95,0.9,4,1],
		["low_quality",0.25,0.45,0.0,5,0]]
	for scenario: Array in scenarios:
		Clouds.configure(material,int(scenario[4]),int(scenario[5]))
		for name: String in ["cloud_tex_01","cloud_tex_02"]:
			var texture: NoiseTexture2D = material.get_shader_parameter(name)
			for attempt in range(300):
				if texture.get_image() != null: break
				await create_timer(0.02).timeout
			assert(texture.get_image() != null,"Cloud noise texture must finish generating")
		material.set_shader_parameter("daytime",scenario[1])
		material.set_shader_parameter("clock",125.0)
		material.set_shader_parameter("cloud_cover",scenario[2])
		material.set_shader_parameter("storm",scenario[3])
		var angle: float = float(scenario[1])*TAU
		var direction := Vector3(cos(angle),sin(angle),sin(angle)*0.25).normalized()
		if scenario[0] in ["night","moonrise"]: direction = -direction
		camera.look_at(direction)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		assert(picture.save_png(output+"/"+str(scenario[0])+".png") == OK)
		if scenario[0] == "noon":
			material.set_shader_parameter("clock",185.0)
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			assert(picture.get_data() != root.get_texture().get_image().get_data(),"Cloud layers must visibly move with time")
		var sum := 0.0
		for y in range(0,picture.get_height(),24):
			for x in range(0,picture.get_width(),24):
				var pixel := picture.get_pixel(x,y)
				sum += pixel.r+pixel.g+pixel.b
		brightness[str(scenario[0])] = sum
		print("SKY RENDERED: ",scenario[0]," brightness=",sum)
	assert(float(brightness.noon) > float(brightness.night),"Day sky must be brighter than night")
	assert(float(brightness.noon) > float(brightness.storm),"Storm weather must darken the day sky")
	for index in range(7): assert(Clouds.texture_for(index,1) != null)
	print("SOURCE SKY RESULT: nine render scenarios, smooth cloud layers, low-quality textures and daylight/storm brightness checks passed")
	quit()
