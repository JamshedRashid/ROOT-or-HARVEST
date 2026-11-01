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
 for info: Array in [["drinking_well",Vector2i(4,4),"rustic-well"],["mill",Vector2i(12,4),"rustic-windmill"]]:
  var building: Building=save.create_building(save.get_building_data(info[0]),info[1],{"legacy_road_exempt":true})
  await create_timer(0.2).timeout
  camera.global_position=building.global_position+Vector3(9,8,12)
  camera.look_at(building.global_position+Vector3.UP*2.5)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/"+str(info[2])+".png")
 var boat: TradeBoat=world.get_node("TradeBoat")
 boat.set_process(false)
 boat.state="OUTBOUND"
 for i in range(3):
  boat.elapsed=0.8+i*0.6
  boat.update_visual(0.1)
  camera.global_position=boat.vessel.global_position+Vector3(7,6,10)
  camera.look_at(boat.vessel.global_position+Vector3.UP)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/rowing-oars-"+str(i)+".png")
 quit()
