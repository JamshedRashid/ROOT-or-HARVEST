extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(1280,720)
 var world:=Node3D.new()
 root.add_child(world)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("e9ebdc")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color.WHITE
 env.environment.ambient_light_energy=0.6
 world.add_child(env)
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-45,-30,0)
 world.add_child(sun)
 var models: Array[Node3D]=[]
 for i in range(3):
  var model=preload("res://Scripts/Visuals/library_animal.gd").new()
  world.add_child(model)
  model.configure(["Goat","Sheep","Pigeon"][i],i)
  model.position=Vector3((i-1)*2.0,0,0)
  models.append(model)
 var camera:=Camera3D.new()
 world.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=7.8
 camera.position=Vector3(4,3,7)
 camera.look_at(Vector3(0,0.3,0))
 for frame in range(16):
  models[0].pose(frame/8.0,1.0,0.0)
  models[1].pose(frame/8.0,0.0,1.0)
  models[2].pose(frame/8.0,0.0,0.0,1.0)
  await process_frame
  await RenderingServer.frame_post_draw
  if frame==8:root.get_texture().get_image().save_png("res://Docs/library-animal-animation-test.png")
 quit()
