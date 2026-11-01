extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 root.size = Vector2i(1500,900)
 var canvas := Control.new()
 root.add_child(canvas)
 var bg := ColorRect.new()
 bg.color = Color("d9e2e1")
 bg.size = Vector2(1500,900)
 canvas.add_child(bg)
 var names := ["Prop_Boat_1","Prop_Boat_2","Prop_Boat_Oars_1","Prop_Boat_Oars_2","Prop_Lamp_Street","Wall_Prop_Lamp"]
 var titles := ["BOAT 1","BOAT 2","OARS 1","OARS 2","STREET LAMP","WALL LAMP"]
 for i in range(6):
  var origin := Vector2((i%3)*500,(i/3)*450)
  var container := SubViewportContainer.new()
  container.position = origin
  container.size = Vector2(500,405)
  canvas.add_child(container)
  var view := SubViewport.new()
  view.size = Vector2i(500,405)
  view.own_world_3d = true
  view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
  container.add_child(view)
  var world := Node3D.new()
  view.add_child(world)
  var env := WorldEnvironment.new()
  env.environment = Environment.new()
  env.environment.background_mode = Environment.BG_COLOR
  env.environment.background_color = Color("d9e2e1")
  env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
  env.environment.ambient_light_color = Color.WHITE
  env.environment.ambient_light_energy = 0.65
  world.add_child(env)
  var model := MeshInstance3D.new()
  model.mesh = load("res://BuildingPreviews/ModularVillage/"+names[i]+".obj")
  world.add_child(model)
  for surface in range(model.mesh.get_surface_count()):
   var mat := model.get_active_material(surface) as StandardMaterial3D
   if mat != null:
    var copy := mat.duplicate() as StandardMaterial3D
    copy.roughness = 0.9
    copy.cull_mode = BaseMaterial3D.CULL_DISABLED
    model.set_surface_override_material(surface,copy)
  var box := model.get_aabb()
  var center := box.get_center()
  var extent := maxf(box.size.x,maxf(box.size.y,box.size.z))
  var light := DirectionalLight3D.new()
  light.rotation_degrees = Vector3(-45,-35,0)
  light.light_energy = 1.1
  world.add_child(light)
  var camera := Camera3D.new()
  world.add_child(camera)
  camera.projection = Camera3D.PROJECTION_ORTHOGONAL
  camera.size = extent*1.25
  camera.position = center+Vector3(1.3,1.1,1.7).normalized()*extent*3
  camera.look_at(center)
  camera.current = true
  var label := Label.new()
  label.text = titles[i]
  label.position = origin+Vector2(0,405)
  label.size = Vector2(500,45)
  label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  label.add_theme_color_override("font_color",Color("253a3a"))
  label.add_theme_font_size_override("font_size",24)
  canvas.add_child(label)
 await create_timer(1).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://BuildingPreviews/ModularVillage/boats-oars-lamps.png")
 quit()
