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
 var dolphins: Node3D=atmosphere.dolphins
 var sighting=preload("res://Scripts/World/ocean_dolphins.gd")
 var count:=0
 for second in range(3600):
  if sighting.sighting(second,182026).active:count+=1
 check(count>180 and count<450,"Dolphin is visible occasionally, about 5-12 percent of the time")
 var previous_start: float=-1
 for epoch in range(30):
  var event: Dictionary=sighting.sighting(epoch*120,182026)
  if previous_start>=0:check(float(event.start)-previous_start>=90 and float(event.start)-previous_start<=150,"Sighting interval stays within 90-150 seconds")
  previous_start=event.start
 check(sighting.sighting(125,182026)==sighting.sighting(125,182026),"Same shared clock and seed produce identical sightings")
 if DisplayServer.get_name()!="headless":
  var event: Dictionary=sighting.sighting(0,atmosphere.seed_value)
  atmosphere.elapsed=float(event.start)+float(event.duration)*0.5
  atmosphere.rain=0
  dolphins.tick(atmosphere)
  check(dolphins.animal.visible and dolphins.animation!=null and not dolphins.swim.is_empty(),"Visible dolphin uses the imported rigged swim animation")
  var at: Vector3=dolphins.animal.position
  check(at.x>atmosphere.terrain.village.end.x+50 and at.z>atmosphere.terrain.dock_z+15,"Dolphin stays offshore and clear of the dock/boat route")
  var before: Vector3=dolphins.animal.position
  var saved: Dictionary=atmosphere.save_state()
  atmosphere.elapsed=0
  atmosphere.restore(saved)
  dolphins.tick(atmosphere)
  check(dolphins.animal.position.is_equal_approx(before),"Existing atmosphere save restores sighting position without new save fields")
  ui.hide()
  var camera: Camera3D=main.get_node("CameraPivot/MainCamera")
  camera.projection=Camera3D.PROJECTION_PERSPECTIVE
  camera.global_position=at+Vector3(-8,3,7)
  camera.look_at(at+Vector3(0,0.2,0))
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/ocean-dolphin.png")
  atmosphere.elapsed=float(event.start)+float(event.duration)+1
  dolphins.tick(atmosphere)
  check(not dolphins.animal.visible and not dolphins.splash.emitting,"Dolphin and splash stop after the brief sighting")
 print("DOLPHIN SIGHTINGS RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
