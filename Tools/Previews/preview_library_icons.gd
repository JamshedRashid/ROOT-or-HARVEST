extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(384,320)
 var world:=Node3D.new()
 root.add_child(world)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("e3e8dc")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_energy=0.7
 world.add_child(env)
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-45,-35,0)
 world.add_child(sun)
 var camera:=Camera3D.new()
 world.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 for kind: String in ["HolsteinCow","BrownCow","Goat","Sheep","BighornSheep","Chicken","GroundedPigeon","Turkey","PekinDuck","WildDuck"]:
  var model=preload("res://Scripts/Visuals/library_animal.gd").new()
  world.add_child(model)
  model.configure(kind,1)
  camera.size=2.7 if kind in ["HolsteinCow","BrownCow"] else 1.8 if kind in ["Goat","Sheep","BighornSheep"] else 1.2
  camera.position=Vector3(3,2.3,4)
  camera.look_at(Vector3(0,camera.size*0.24,0))
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Assets/Previews/animal_"+kind+".png")
  model.free()
 quit()
