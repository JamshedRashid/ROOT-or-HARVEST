extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 root.size=Vector2i(1100,900)
 var scene := Node3D.new()
 root.add_child(scene)
 var environment := WorldEnvironment.new()
 environment.environment=Environment.new()
 environment.environment.background_mode=Environment.BG_COLOR
 environment.environment.background_color=Color("d7e1d6")
 environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color=Color("ffe9cb")
 environment.environment.ambient_light_energy=0.65
 scene.add_child(environment)
 var light := DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-45,-25,0)
 light.shadow_enabled=true
 scene.add_child(light)
 var kinds := ["tree_farm","oak_tree_farm","red_oak_tree_farm"]
 var model: Node3D
 var camera := Camera3D.new()
 scene.add_child(camera)
 camera.position=Vector3(10,8,12)
 camera.look_at(Vector3(0,1.8,0))
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=12
 camera.current=true
 for kind: String in kinds:
  if is_instance_valid(model): model.free()
  model=load("res://Scenes/Crops/"+kind+"_stage_3.tscn").instantiate()
  scene.add_child(model)
  camera.position=Vector3(6,5,7)
  camera.look_at(Vector3(0,1.0,0))
  camera.size=6.2
  await create_timer(0.3).timeout
  await RenderingServer.frame_post_draw
  var image := root.get_texture().get_image()
  image.save_png("res://Assets/Previews/"+kind+".png")
  image.save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"+kind+"-preview.png")
 scene.queue_free()
 await process_frame
 quit()
