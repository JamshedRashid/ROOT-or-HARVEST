extends "res://Tests/delivery_integration.gd"
func run() -> void:
 root.size = Vector2i(1280,800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://long-dock-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var atmosphere: Node3D=main.get_node("WorldAtmosphere")
 var terrain: Node3D=atmosphere.terrain
 var cycle: DayNightCycle=main.get_node("DayNightCycle")
 var camera: Camera3D=main.get_node("CameraPivot/MainCamera")
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.global_position=Vector3(terrain.village.end.x+38,terrain.base_y+4,terrain.dock_z+18)
 camera.look_at(Vector3(terrain.village.end.x+150,terrain.base_y+2,terrain.dock_z-8))
 ui.hide()
 var brightness: Dictionary={}
 for scenario in [["day",0.25,0.0],["sunset",0.48,0.0],["night",0.75,0.0],["rain",0.25,0.9]]:
  cycle.day_fraction=scenario[1]
  cycle.apply_lighting()
  atmosphere.rain=scenario[2]
  atmosphere.elapsed=125.0
  atmosphere.visuals(0)
  check(is_equal_approx(float(atmosphere.water_material.get_shader_parameter("daytime")),scenario[1]),"Water receives sky clock for "+scenario[0])
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var picture:=root.get_texture().get_image()
  picture.save_png("res://Docs/ocean-"+scenario[0]+".png")
  if scenario[0]=="day":
   atmosphere.water_material.set_shader_parameter("clock",150.0)
   await process_frame
   await RenderingServer.frame_post_draw
   check(picture.get_data()!=root.get_texture().get_image().get_data(),"Water ripples visibly move over time")
  var sum:=0.0
  for y in range(400,750,25):
   for x in range(100,1200,25):sum+=picture.get_pixel(x,y).get_luminance()
  brightness[scenario[0]]=sum
 check(float(brightness.day)>float(brightness.night),"Night ocean is darker than daytime ocean")
 var ocean: MeshInstance3D=atmosphere.get_node("Ocean")
 check(ocean.position.y+0.11*1.5 < terrain.base_y+TradeBoat.DECK_HEIGHT,"Maximum storm wave height remains below dock deck")
 print("OCEAN SKY COLOUR RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
