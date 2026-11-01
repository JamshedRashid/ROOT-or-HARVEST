extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 root.size=Vector2i(1280,800)
 var world: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 var save: Node=world.get_node("SaveManager")
 save.save_path="user://style-render-isolated.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
 root.add_child(world)
 await process_frame
 await process_frame
 for node: Node in world.get_children():
  if node is CanvasLayer:node.hide()
 world.get_node("CameraPivot").set_process(false)
 world.get_node("TownPlayer").set_process(false)
 world.get_node("DayNightCycle").set_process(false)
 var env: Environment=world.find_children("*","WorldEnvironment",true,false)[0].environment
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color.WHITE
 env.ambient_light_energy=0.7
 var light:=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-45,-30,0)
 light.light_energy=1
 world.add_child(light)
 var camera: Camera3D=world.get_node("CameraPivot/MainCamera")
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=50
 var services: Node=world.get_node("SoloServices")
 services.worker_levels["well_style"]=1
 services.worker_levels["windmill_style"]=1
 var cell:=Vector2i(-1,-1)
 for y in range(8,28):
  for x in range(8,28):
   if cell.x<0 and world.get_node("GridManager").can_place_footprint(Vector2i(x,y),Vector2i(4,4)):cell=Vector2i(x,y)
 if cell.x<0:quit(1);return
 var barn: CowBarn=save.create_building(save.get_building_data("cow_barn"),cell,{"legacy_road_exempt":true})
 if barn==null:quit(1);return
 barn.set_process(false)
 for level in range(1,4):
  barn.barn_level=level
  barn.cow_count=level*2
  barn.refresh_barn()
  camera.global_position=barn.global_position+Vector3(16,13,22)
  camera.look_at(barn.global_position+Vector3(0,1.8,0))
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/cow-barn-level-"+str(level)+".png")
 quit()
