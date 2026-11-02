extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(640,480)
 var items: Dictionary={"rustic_well":"well","rustic_windmill":"windmill"}
 for id: String in items:
  var scene:=Node3D.new()
  root.add_child(scene)
  var env:=WorldEnvironment.new()
  env.environment=Environment.new()
  env.environment.background_mode=Environment.BG_COLOR
  env.environment.background_color=Color("e4e9df")
  env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
  env.environment.ambient_light_color=Color.WHITE
  env.environment.ambient_light_energy=0.65
  scene.add_child(env)
  var model: Node3D=preload("res://Scripts/Buildings/building_style_visual.gd").new()
  model.kind=items[id]
  model.bounds=AABB(Vector3(-3,0,-3),Vector3(6,7,6))
  scene.add_child(model)
  model.build(1)
  var bounds:=AABB()
  var found:=false
  for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   var box: AABB=mesh.global_transform*mesh.get_aabb()
   bounds=box if not found else bounds.merge(box)
   found=true
  var extent:=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
  var light:=DirectionalLight3D.new()
  light.rotation_degrees=Vector3(-45,-35,0)
  light.light_energy=0.9
  scene.add_child(light)
  var camera:=Camera3D.new()
  camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  camera.size=extent*1.2
  scene.add_child(camera)
  camera.position=bounds.get_center()+Vector3(1.3,1.0,1.7).normalized()*extent*3
  camera.look_at(bounds.get_center())
  camera.current=true
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("C:/Users/HEMEL/.codex/.chatgpt-projects/g-p-6a6762ea51d08191b1552262b3fb8871/FriendsValley/Assets/Previews/"+id+".png")
  scene.queue_free()
  await process_frame
 quit()
