extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(1200,700)
 var world:=Node3D.new()
 root.add_child(world)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("e4e8d9")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_energy=0.7
 world.add_child(env)
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-45,-35,0)
 world.add_child(sun)
 var camera:=Camera3D.new()
 world.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 var barns: Array[CowBarn]=[]
 for i in range(3):
  var family: String=["cow","goat","sheep"][i]
  var barn:=CowBarn.new()
  barn.building_data=load("res://Content/Buildings/"+family+"_barn_data.tres")
  barn.process_mode=Node.PROCESS_MODE_DISABLED
  barn.cow_count=2
  barn.cow_designs=barn.breeds().duplicate()
  if barn.cow_designs.size()==1:barn.cow_designs.append(barn.cow_designs[0])
  world.add_child(barn)
  barn.milk_label.hide()
  for child: Node in barn.get_children():
   if child is LivestockWaterMarker:child.hide()
  barn.position.x=(i-1)*15
  barns.append(barn)
 camera.size=32
 camera.position=Vector3(12,24,43)
 camera.look_at(Vector3(0,2,1))
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://Docs/library-barns-preview.png")
 root.size=Vector2i(420,360)
 camera.size=18
 for i in range(barns.size()):
  for j in range(barns.size()):barns[j].visible=i==j
  var at:=barns[i].global_position
  camera.position=at+Vector3(15,12,20)
  camera.look_at(at+Vector3(0,2.4,0))
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Assets/Previews/animal_barn_"+["cow","goat","sheep"][i]+".png")
 quit()
