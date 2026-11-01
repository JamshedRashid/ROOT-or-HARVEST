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
 var robins: Node3D=atmosphere.robins
 var wildlife: Node3D=atmosphere.wildlife
 var cycle: DayNightCycle=main.get_node("DayNightCycle")
 cycle.day_fraction=0.25
 cycle.apply_lighting()
 atmosphere.rain=0
 check(is_equal_approx(terrain.FOREST_REACH,190*1.25),"Outer forest reach grows by 25 percent")
 var extra:=Vector3(terrain.center.x-210,terrain.base_y,terrain.center.z+40)
 check(terrain.walkable_point(extra) and not work.grid.is_inside_grid(work.grid.world_to_grid(extra)),"Extra forest is explorable without expanding the village building grid")
 check(atmosphere.birds.size()==4,"All old box birds are replaced by a four-robin pool")
 var event: Dictionary=robins.window(0,atmosphere.seed_value)
 atmosphere.elapsed=float(event.start)+5
 robins.tick(atmosphere)
 check(robins.models[0].visible and robins.clips[0]=="A_Fly_01","Robin flies with the imported wing animation")
 var destinations: Array[Vector3]=[]
 var habitats: Dictionary={}
 for epoch in range(8):
  for index in range(4):
   var perch: Dictionary=robins.destination(atmosphere,index,epoch)
   destinations.append(perch.at)
   habitats[int(perch.habitat)]=true
 check(habitats.has(0) and habitats.has(1) and habitats.has(2) and habitats.has(3),"Perch selection covers trees, buildings, grass and crop areas")
 check(destinations[0]!=destinations[4],"Bird locations vary between visits")
 atmosphere.elapsed=float(event.start)+18
 robins.tick(atmosphere)
 check(not robins.clips[0].contains("Fly"),"Perched robin changes to native idle/preen/call behavior")
 var camera: Camera3D=main.get_node("CameraPivot/MainCamera")
 ui.hide()
 if DisplayServer.get_name()!="headless":
  camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  camera.size=1.6
  var at: Vector3=robins.models[0].global_position
  camera.global_position=at+Vector3(2,0.7,2)
  camera.look_at(at+Vector3(0,0.15,0))
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/robin-perched.png")
 atmosphere.elapsed=float(event.start)+80
 robins.tick(atmosphere)
 check(not robins.models.any(func(bird: Node3D):return bird.visible),"Bird activity includes completely quiet gaps")
 var species_seen: Dictionary={}
 var sightings_checked:=0
 for epoch in range(30):
  var encounter: Dictionary=wildlife.window(epoch*190,atmosphere.seed_value)
  species_seen[int(encounter.species)]=true
 check(species_seen.size()==3,"Rare wildlife schedule includes wolf, deer and fox")
 for species in range(3):
  for epoch in range(30):
   var encounter: Dictionary=wildlife.window(epoch*190,atmosphere.seed_value)
   if int(encounter.species)!=species:continue
   atmosphere.elapsed=float(encounter.start)+12
   wildlife.tick(atmosphere)
   if wildlife.plan.is_empty():continue
   sightings_checked+=1
   var animal: Node3D=wildlife.animals[species]
   check(animal.visible and not terrain.village.grow(16).has_point(Vector2(animal.global_position.x,animal.global_position.z)),"Wildlife remains outside actual village: "+animal.name)
   if DisplayServer.get_name()!="headless":
    camera.size=4.0
    camera.global_position=animal.global_position+Vector3(5,2.4,5)
    camera.look_at(animal.global_position+Vector3(0,0.8,0))
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://Docs/forest-"+animal.name.to_lower()+".png")
   atmosphere.elapsed=float(encounter.start)+28
   wildlife.tick(atmosphere)
   check(not wildlife.animals.any(func(value: Node3D):return value.visible),"Wildlife disappears after its brief visit")
   break
 check(sightings_checked==3,"All three species have valid wooded routes")
 print("ROBIN AND FOREST WILDLIFE RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
