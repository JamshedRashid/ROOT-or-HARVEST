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
 var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Content/village_expansion_manifest.json"))
 var entries: Array=[]
 for crop: Array in manifest.crops: entries.append({"id":crop[0],"type":"crop"})
 for building: Array in manifest.buildings: entries.append({"id":building[0],"type":"building"})
 for item: String in manifest.items: entries.append({"id":"expansion_"+item,"item":item,"type":"item"})
 var camera := Camera3D.new()
 scene.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.current=true
 var model: Node3D
 for info: Dictionary in entries:
  if is_instance_valid(model): model.free()
  model=Node3D.new()
  var script_path := "res://Scripts/Crops/village_crop_visual.gd" if info.type=="crop" else "res://Scripts/Buildings/village_expansion_visual.gd" if info.type=="building" else "res://Scripts/Visuals/village_product_visual.gd"
  model.set_script(load(script_path))
  if info.type=="item": model.item=info.item
  else: model.kind=info.id
  scene.add_child(model)
  camera.position=Vector3(8,6,10)
  camera.look_at(Vector3(0,1.35 if info.type=="building" else 0.9 if info.type=="crop" else 0.3,0))
  camera.size=10 if info.type=="building" else 5.7 if info.type=="crop" else 1.9
  environment.environment.background_mode=Environment.BG_CLEAR_COLOR if info.type=="item" else Environment.BG_COLOR
  root.transparent_bg=info.type=="item"
  await create_timer(0.15).timeout
  await RenderingServer.frame_post_draw
  var picture := root.get_texture().get_image()
  picture.save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"+info.id+"-expansion-full.png")
  picture.resize(448,366,Image.INTERPOLATE_LANCZOS)
  picture.save_png("res://Assets/Previews/"+info.id+".png")
  print("RENDERED ",info.id)
 scene.queue_free()
 await process_frame
 quit()
