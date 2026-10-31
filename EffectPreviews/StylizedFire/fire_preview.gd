extends Node3D
const FIRE := preload("res://stylized_fire.gdshader")
var materials: Array[ShaderMaterial] = []
var lights: Array[OmniLight3D] = []
var sparks: Array[Dictionary] = []
var environment: Environment
var sun: DirectionalLight3D
var camera: Camera3D
var clock := 0.0
var speed := 1.0
var power := 1.0
var paused := false
var night := true
var sparks_enabled := true
var status: Label
var toolbar: HBoxContainer
var platforms: Array[Node3D] = []
var focused := -1
var capturing := false

func material(color: String, emissive: bool = false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(color)
	result.roughness = 1.0
	if emissive: result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return result

func box(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(color)
	node.mesh = mesh
	parent.add_child(node)
	node.position = at
	return node

func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.material = material(color)
	node.mesh = mesh
	parent.add_child(node)
	node.position = at
	return node

func flame(parent: Node3D, base: Vector3, width: float, height: float, seed: float) -> void:
	var card := MeshInstance3D.new()
	card.name = "Flame"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width,height)
	card.mesh = mesh
	card.position = base+Vector3(0,height*0.5,0)
	card.extra_cull_margin = height
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := ShaderMaterial.new()
	shader.shader = FIRE
	shader.set_shader_parameter("phase",seed)
	card.material_override = shader
	materials.append(shader)
	parent.add_child(card)
	var light := OmniLight3D.new()
	light.position = base+Vector3(0,height*0.35,0.35)
	light.light_color = Color("ff9b3d")
	light.omni_range = 4.0
	light.light_energy = 1.5
	parent.add_child(light)
	lights.append(light)
	for i in range(5):
		var ember := MeshInstance3D.new()
		var ember_mesh := SphereMesh.new()
		ember_mesh.radius = 0.022
		ember_mesh.height = 0.044
		ember_mesh.radial_segments = 4
		ember_mesh.rings = 2
		ember_mesh.material = material("ffb447",true)
		ember.mesh = ember_mesh
		ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(ember)
		sparks.append({"node":ember,"base":base,"height":height,"phase":seed+i*0.73})

func label3d(parent: Node3D, text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = 32
	label.pixel_size = 0.011
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color("ffe8bd")
	parent.add_child(label)

func station(x: float, title: String, number: int) -> Node3D:
	var node := Node3D.new()
	node.position.x = x
	add_child(node)
	cylinder(node,Vector3(0,-0.12,0),2.2,0.24,"35473e")
	label3d(node,"%02d  %s" % [number,title],Vector3(0,0.05,2.7))
	platforms.append(node)
	return node

func build_props() -> void:
	var oven := station(-8.4,"BAKERY OVEN",1)
	box(oven,Vector3(0,0.25,0),Vector3(2.7,0.5,2.0),"726858")
	box(oven,Vector3(0,1.1,-0.7),Vector3(2.7,1.4,0.35),"493f34")
	for side in [-1,1]:
		for level in range(3): box(oven,Vector3(side*1.1,0.65+level*0.42,0.1),Vector3(0.45,0.39,1.9),"ae8867")
	box(oven,Vector3(0,1.95,0),Vector3(2.8,0.45,2.05),"ad7653")
	box(oven,Vector3(0.8,2.8,-0.4),Vector3(0.6,1.35,0.65),"876e5d")
	flame(oven,Vector3(-0.25,0.5,0.5),1.6,1.45,0.0)
	for i in range(3):
		var loaf := cylinder(oven,Vector3(-0.65+i*0.58,0.58,1.12),0.19,0.18,"dca65a")
		loaf.scale = Vector3(1,1,1.5)
	var forge := station(-2.8,"WORKSHOP FORGE",2)
	box(forge,Vector3(0,0.55,0),Vector3(2.3,1.1,1.8),"656f70")
	box(forge,Vector3(0,1.12,0),Vector3(1.8,0.15,1.5),"332b29")
	for i in range(8): box(forge,Vector3(sin(i*2.5)*0.65,1.25,cos(i*2.5)*0.45),Vector3(0.32,0.15,0.27),"712d1c")
	box(forge,Vector3(-0.9,2.05,-0.75),Vector3(0.45,3.0,0.45),"798181")
	box(forge,Vector3(0,2.8,-0.75),Vector3(2.3,0.25,0.6),"626d70")
	flame(forge,Vector3(0,1.2,0.05),1.7,1.65,2.3)
	box(forge,Vector3(1.15,0.35,1.1),Vector3(0.65,0.7,0.65),"624637")
	box(forge,Vector3(1.15,0.85,1.1),Vector3(0.95,0.3,0.45),"a1adb0")
	var camp := station(2.8,"CAMPFIRE",3)
	for i in range(10):
		var a := i*TAU/10
		var rock := box(camp,Vector3(sin(a),0.2,cos(a)),Vector3(0.5,0.4,0.45),"89908a")
		rock.rotation.y = -a
	for i in range(3):
		var log_node := cylinder(camp,Vector3(0,0.25+i*0.07,0),0.16,1.5,"764833")
		log_node.rotation = Vector3(PI*0.5,i*PI/3,0)
	flame(camp,Vector3(0,0.3,0),1.7,2.3,4.7)
	var torch := station(8.4,"VILLAGE TORCH",4)
	cylinder(torch,Vector3(0,0.15,0),0.7,0.3,"8c9290")
	cylinder(torch,Vector3(0,1.05,0),0.13,1.9,"78543e")
	cylinder(torch,Vector3(0,2.0,0),0.24,0.45,"524d48")
	for i in range(4):
		var a := i*PI*0.5
		box(torch,Vector3(sin(a)*0.21,2.25,cos(a)*0.21),Vector3(0.07,0.5,0.07),"6b665f")
	flame(torch,Vector3(0,2.05,0),0.9,1.55,7.1)

func button(parent: Node, text: String, callback: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(115,40)
	node.pressed.connect(callback)
	parent.add_child(node)
	return node

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var world := WorldEnvironment.new()
	environment = Environment.new()
	world.environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,-30,0)
	sun.shadow_enabled = true
	add_child(sun)
	box(self,Vector3(0,-0.35,0),Vector3(100,0.2,100),"293c32")
	build_props()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 150
	add_child(camera)
	camera.make_current()
	focus(-1)
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := VBoxContainer.new()
	ui.position = Vector2(24,20)
	ui.add_theme_constant_override("separation",12)
	layer.add_child(ui)
	var heading := Label.new()
	heading.text = "STYLIZED FIRE  /  GODOT PREVIEW"
	heading.add_theme_font_size_override("font_size",30)
	ui.add_child(heading)
	status = Label.new()
	status.text = "Original Godot recreation of the fire style · Preview only · No game changes"
	ui.add_child(status)
	toolbar = HBoxContainer.new()
	toolbar.add_theme_constant_override("separation",10)
	ui.add_child(toolbar)
	button(toolbar,"Day / Night",func(): night = not night; set_mood())
	var pause_button := button(toolbar,"Pause flames",func(): paused = not paused)
	pause_button.pressed.connect(func(): pause_button.text = "Resume flames" if paused else "Pause flames")
	button(toolbar,"Sparks ON / OFF",func(): sparks_enabled = not sparks_enabled)
	var select := OptionButton.new()
	for value: String in ["All four effects","Bakery oven","Workshop forge","Campfire","Village torch"]: select.add_item(value)
	select.item_selected.connect(func(value: int): focus(value-1))
	toolbar.add_child(select)
	var slider_row := HBoxContainer.new()
	ui.add_child(slider_row)
	for control_name: String in ["Speed","Intensity"]:
		var text := Label.new()
		text.text = control_name
		slider_row.add_child(text)
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(190,34)
		slider.min_value = 0.25
		slider.max_value = 2.0
		slider.step = 0.05
		slider.value = 1.0
		slider_row.add_child(slider)
		if control_name == "Speed": slider.value_changed.connect(func(value: float): speed = value)
		else: slider.value_changed.connect(func(value: float): power = value)
	set_mood()
	assert(materials.size() == 4 and lights.size() == 4 and sparks.size() == 20)
	if "--capture-fire" in OS.get_cmdline_user_args(): capture_preview.call_deferred()

func focus(chosen: int) -> void:
	focused = chosen
	for i in range(platforms.size()): platforms[i].visible = chosen < 0 or chosen == i
	var point := Vector3(0,1.0,0) if chosen < 0 else platforms[chosen].position+Vector3(0,1.4,0)
	camera.size = 15.7 if chosen < 0 else 6.0
	camera.position = point+Vector3(2,11,24) if chosen < 0 else point+Vector3(4,3,7)
	camera.look_at(point)

func set_mood() -> void:
	environment.background_color = Color("152033") if night else Color("b8d3dd")
	environment.ambient_light_color = Color("879cce") if night else Color("e3eaff")
	environment.ambient_light_energy = 0.35 if night else 0.6
	sun.light_energy = 0.16 if night else 0.9

func _process(delta: float) -> void:
	if not paused: clock += delta*speed
	for shader: ShaderMaterial in materials:
		shader.set_shader_parameter("animation_time",clock)
		shader.set_shader_parameter("intensity",power)
	for i in range(lights.size()): lights[i].light_energy = power*(1.4+sin(clock*9+i*3)*0.12+sin(clock*15+i)*0.08)
	for ember: Dictionary in sparks:
		ember.node.visible = sparks_enabled
		var progress := fposmod(clock*0.4+float(ember.phase),1.0)
		ember.node.position = ember.base+Vector3(sin(clock*2+float(ember.phase))*0.22,progress*float(ember.height)*1.6,0)
		ember.node.scale = Vector3.ONE*(1.0-progress)

func capture_preview() -> void:
	capturing = true
	DirAccess.make_dir_recursive_absolute("res://captures/frames")
	paused = true
	var frozen := clock
	_process(0.25)
	assert(clock == frozen,"Pause must freeze the flame simulation")
	paused = false
	_process(0.25)
	assert(clock > frozen,"Resume must advance the flame simulation")
	print("FIRE CONTROLS: pause/resume and four effect instances verified")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("res://captures/fire_night.png") == OK)
	night = false
	set_mood()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("res://captures/fire_day.png") == OK)
	night = true
	set_mood()
	focus(2)
	paused = true
	for frame in range(72):
		clock = frame/24.0
		_process(0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		assert(get_viewport().get_texture().get_image().save_png("res://captures/frames/%04d.png" % frame) == OK)
	print("FIRE PREVIEW: four shaders compiled/rendered; day/night captures and 72 animation frames saved")
	get_tree().quit()
