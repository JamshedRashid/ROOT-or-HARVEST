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
 var boat: TradeBoat = main.get_node("TradeBoat")
 var terrain: Node3D = main.get_node("WorldAtmosphere").terrain
 terrain.configure_bounds(main)
 var edge: float = terrain.village.end.x
 check(boat.home_position.x > edge+25,"Boat moors well offshore at the end of a 30 metre dock")
 for level in range(1,4):
  boat.dock_level = level
  boat.update_visual(0)
  check(boat.capacity() == level*10,"Boat level %s carries %s goods" % [level,level*10])
  var total := 0.0
  for phase_name in ["LOADING","OUTBOUND","SELLING","RETURNING"]:
   boat.state = phase_name
   total += boat.duration()
  check(is_equal_approx(total,60-(level-1)*10),"Full trip level %s lasts exactly %s seconds" % [level,total])
  check(boat.boat_model != null and boat.visual_dock_level == level,"Correct wooden model selected per level")
 boat.dock_level = 1
 boat.state = "OUTBOUND"
 boat.elapsed = boat.duration()*0.5
 boat.update_visual(0)
 var checkpoint := boat.save_state()
 boat.restore(checkpoint)
 check(is_equal_approx(boat.elapsed/boat.duration(),0.5),"New save retains fractional trip progress")
 checkpoint.motion_version = 4
 checkpoint.elapsed = TradeBoat.TRAVEL_TIME/2
 boat.restore(checkpoint)
 check(is_equal_approx(boat.elapsed/boat.duration(),0.5),"Old version 4 trip migrates halfway without changing cargo or payout phase")
 for distance in [1,8,16,24,29]:
  var p := Vector3(edge+distance,terrain.base_y,terrain.dock_z)
  check(terrain.walkable_point(p) and is_equal_approx(terrain.height_at(p.x,p.z),terrain.base_y+TradeBoat.DECK_HEIGHT),"Dock surface is walkable and level at %sm" % distance)
  check(distance <= 1 or not terrain.walkable_point(p+Vector3(0,0,2)),"Water beside dock blocked at %sm" % distance)
 check(not terrain.walkable_point(Vector3(edge+31,terrain.base_y,terrain.dock_z)),"Walking beyond dock end blocked")
 boat.state = "IDLE"
 boat.elapsed = 0
 boat.update_visual(0)
 var camera: Camera3D = main.get_node("CameraPivot/MainCamera")
 camera.global_position = Vector3(edge+40,terrain.base_y+23,terrain.dock_z+32)
 camera.look_at(Vector3(edge+18,terrain.base_y,terrain.dock_z))
 camera.size = 48
 await process_frame
 check(boat.hit_test(camera.unproject_position(boat.home_position+Vector3(0,0.6,0)),camera),"Direct boat click selects Trade Depot")
 check(not boat.hit_test(camera.unproject_position(Vector3(edge+15,terrain.base_y,terrain.dock_z+5)),camera),"Nearby water does not select Trade Depot")
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/long-wooden-dock.png")
 check(is_equal_approx(boat.vessel.rotation.y,PI/2),"Moored boat lies parallel to the dock")
 check(boat.dock_deck.has_node("DockFloor"),"Dock has a continuous physical floor under modular art")
 if DisplayServer.get_name() != "headless":
  camera.projection = Camera3D.PROJECTION_PERSPECTIVE
  camera.global_position = boat.home_position+Vector3(1,0.6,-7)
  camera.look_at(boat.home_position+Vector3(0,0.45,0))
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/wooden-boat-side.png")
 print("LONG DOCK RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
