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
 var terrain: Node3D=main.get_node("WorldAtmosphere").terrain
 var range_data: RefCounted=terrain.mountains
 check(range_data != null and range_data.peaks.size()==5,"Five authored winter mountains replace the northern ridge")
 check(is_equal_approx(range_data.target_peak/range_data.old_peak,1.35),"Target summit is exactly 35 percent higher than the former maximum")
 var top: Vector2i=Vector2i.ZERO
 var highest: float=-10000
 for at: Vector2i in range_data.samples:
  if float(range_data.samples[at])>highest:highest=float(range_data.samples[at]);top=at
 check(highest-terrain.base_y>range_data.old_peak*1.32,"Sampled authored summit preserves at least 32 percent extra height")
 check(terrain.get_node("WinterMountainRange").get_child_count()>=5,"Every imported mountain has a physical collision body")
 check(absf(terrain.height_at(top.x,top.y)-highest)<0.1,"Player floor query agrees with the actual summit geometry")
 await physics_frame
 await physics_frame
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(top.x,highest+5,top.y),Vector3(top.x,highest-20,top.y))
 var hit: Dictionary=main.get_world_3d().direct_space_state.intersect_ray(ray)
 check(not hit.is_empty() and absf(float(hit.position.y)-highest)<0.25,"Physical summit collision matches the walkable model surface")
 print("MOUNTAIN heights: old=",range_data.old_peak," target=",range_data.target_peak," sampled=",highest-terrain.base_y)
 if DisplayServer.get_name() != "headless":
  ui.hide()
  var camera: Camera3D=main.get_node("CameraPivot/MainCamera")
  camera.projection=Camera3D.PROJECTION_PERSPECTIVE
  var cycle: DayNightCycle=main.get_node("DayNightCycle")
  cycle.day_fraction=0.25
  cycle.apply_lighting()
  for view in ["village","side","high"]:
   camera.global_position=Vector3(terrain.center.x,terrain.base_y+12,terrain.village.position.y+100) if view=="village" else Vector3(terrain.center.x-180,terrain.base_y+35,terrain.village.position.y-35) if view=="side" else Vector3(terrain.center.x,terrain.base_y+160,terrain.village.position.y+100)
   camera.look_at(Vector3(terrain.center.x-55,terrain.base_y+range_data.target_peak*0.4,terrain.village.position.y-85))
   await process_frame
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://Docs/winter-mountains-"+view+".png")
 print("WINTER MOUNTAIN RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
