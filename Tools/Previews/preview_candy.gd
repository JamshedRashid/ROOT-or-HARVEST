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
 var model: Node3D
 var camera := Camera3D.new()
 scene.add_child(camera)
 camera.position=Vector3(10,8,12)
 camera.look_at(Vector3(0,1.8,0))
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=12
 camera.current=true
 var entries := ["candy_shop","candy_canes","chocolate_covered_strawberries","candy_corn","trick_or_treat_bag","marshmallow"]
 for id: String in entries:
  if is_instance_valid(model): model.free()
  var path := "res://Scenes/Buildings/CandyShopVisual.tscn" if id=="candy_shop" else "res://Scenes/Buildings/"+id+"_product.tscn"
  model=load(path).instantiate()
  scene.add_child(model)
  camera.position=Vector3(10,8,12) if id=="candy_shop" else Vector3(3,2.5,4)
  camera.look_at(Vector3(0,1.8,0) if id=="candy_shop" else Vector3(0,0.65,0))
  camera.size=12 if id=="candy_shop" else 3.0 if id=="trick_or_treat_bag" else 2.3
  if id=="trick_or_treat_bag": camera.look_at(Vector3(0,1.0,0))
  environment.environment.background_mode=Environment.BG_COLOR if id=="candy_shop" else Environment.BG_CLEAR_COLOR
  root.transparent_bg=id!="candy_shop"
  await create_timer(0.3).timeout
  await RenderingServer.frame_post_draw
  var picture := root.get_texture().get_image()
  picture.save_png("res://Assets/Previews/"+id+".png")
  picture.save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"+id+"-3d.png")
 scene.queue_free()
 await process_frame
 quit()
