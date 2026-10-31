extends Node3D
const BASE := "res://"
var entries: Array = []
var current: Node3D
var index := 0
var camera: Camera3D
var title: Label
var description: Label
var controls: HBoxContainer
var selector: OptionButton
var target := Vector3.ZERO
var yaw := 0.65
var elevation := 0.48
var zoom := 1.0
var span := 10.0
var spin := false
var capturing := false

func bounds(node: Node, transform: Transform3D = Transform3D.IDENTITY) -> AABB:
	var result := AABB()
	if node is Node3D: transform = transform * node.transform
	if node is MeshInstance3D and node.mesh != null: result = transform * node.get_aabb()
	for child: Node in node.get_children():
		var child_box := bounds(child,transform)
		if child_box.size.length() > 0:
			result = child_box if result.size.length() == 0 else result.merge(child_box)
	return result

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	entries = JSON.parse_string(FileAccess.get_file_as_string(BASE+"collection.json"))
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("e3e9e0")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("e5ecff")
	world.environment.ambient_light_energy = 0.35
	world.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50,-35,0)
	light.light_color = Color("fff1da")
	light.light_energy = 0.85
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 150
	add_child(light)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200,200)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("c4cfb7")
	ground_material.roughness = 1.0
	plane.material = ground_material
	ground.mesh = plane
	ground.position.y = -0.12
	add_child(ground)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 500
	add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := VBoxContainer.new()
	panel.position = Vector2(20,16)
	panel.add_theme_constant_override("separation",8)
	layer.add_child(panel)
	title = Label.new()
	title.add_theme_font_size_override("font_size",26)
	title.add_theme_color_override("font_color",Color("223428"))
	panel.add_child(title)
	description = Label.new()
	description.add_theme_color_override("font_color",Color("344d3d"))
	description.add_theme_font_size_override("font_size",16)
	panel.add_child(description)
	controls = HBoxContainer.new()
	panel.add_child(controls)
	var previous := Button.new()
	previous.text = "< Previous"
	previous.custom_minimum_size = Vector2(110,42)
	previous.pressed.connect(func(): show_building(posmod(index-1,entries.size())))
	controls.add_child(previous)
	selector = OptionButton.new()
	selector.custom_minimum_size = Vector2(310,42)
	for entry: Dictionary in entries: selector.add_item("%02d  %s" % [int(entry.number),entry.title])
	selector.item_selected.connect(show_building)
	controls.add_child(selector)
	var next := Button.new()
	next.text = "Next >"
	next.custom_minimum_size = Vector2(100,42)
	next.pressed.connect(func(): show_building((index+1)%entries.size()))
	controls.add_child(next)
	var rotate := CheckButton.new()
	rotate.text = "Auto rotate"
	rotate.toggled.connect(func(value: bool): spin = value)
	controls.add_child(rotate)
	var note := Label.new()
	note.text = "Drag to orbit | Wheel to zoom | Left / Right arrows to browse | Preview only - not installed in gameplay"
	note.add_theme_color_override("font_color",Color("344d3d"))
	panel.add_child(note)
	show_building(0)
	if "--capture-gallery" in OS.get_cmdline_user_args():
		capturing = true
		controls.hide()
		note.hide()
		capture_all.call_deferred()

func show_building(chosen: int) -> void:
	index = chosen
	if is_instance_valid(current): remove_child(current); current.free()
	var data: Dictionary = entries[index]
	current = load(BASE+str(data.scene)).instantiate()
	add_child(current)
	var area := bounds(current)
	assert(area.size.length() > 0,"Building must contain visible geometry")
	target = area.get_center()
	span = maxf(area.size.y*1.3,maxf(area.size.x,area.size.z))
	zoom = 1.0
	yaw = 0.65
	elevation = 0.48
	selector.select(index)
	title.text = "%02d  %s" % [int(data.number),str(data.title)]
	description.text = str(data.pack)+" | "+str(data.description)+"\nProposed target: "+str(data.purpose)+" | Actual 3D assets; gameplay integration pending"
	update_camera()

func update_camera() -> void:
	camera.size = span*1.6*zoom
	var offset := Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))
	camera.position = target+offset*maxf(35,span*3)
	camera.look_at(target,Vector3.UP)

func _process(delta: float) -> void:
	if spin and not capturing: yaw += delta*0.3; update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if capturing: return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x*0.008
		elevation = clampf(elevation+event.relative.y*0.006,0.1,1.3)
		update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.5,zoom*0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(2.5,zoom*1.1)
		update_camera()
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_RIGHT: show_building((index+1)%entries.size())
		elif event.keycode == KEY_LEFT: show_building(posmod(index-1,entries.size()))

func capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(BASE+"Renders")
	for chosen in range(entries.size()):
		show_building(chosen)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file := BASE+"Renders/%02d_%s.png" % [int(entries[chosen].number),str(entries[chosen].id)]
		assert(get_viewport().get_texture().get_image().save_png(file) == OK)
		print("RENDERED ",file)
	print("GALLERY CHECK: ",entries.size()," scenes loaded and rendered successfully")
	get_tree().quit()
