extends "res://Tests/delivery_integration.gd"
const Motion = preload("res://Scripts/Multiplayer/valley_motion.gd")

func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://player-placement-clearance-test.json"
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
 var player: TownPlayer = main.get_node("TownPlayer")
 player.set_process(false)
 var grid: GridManager = main.get_node("GridManager")
 var cell := Vector2i(22,22)
 for type: String in ["crop","rain_tree"]:
  var data: BuildingData = save.get_building_data(type)
  var first := grid.grid_to_world(cell)
  var low := Vector2(first.x,first.z)-Vector2.ONE*grid.cell_size*0.5
  var high := low+Vector2(data.footprint)*grid.cell_size
  var middle := (low+high)*0.5
  var positions: Array[Vector2] = [Vector2(low.x-0.1,middle.y),Vector2(high.x+0.1,middle.y),Vector2(middle.x,low.y-0.1),Vector2(middle.x,high.y+0.1),low-Vector2.ONE*0.1,high+Vector2.ONE*0.1,Vector2(low.x-0.1,high.y+0.1),Vector2(high.x+0.1,low.y-0.1)]
  var wallet := {"role":ValleyPersonalRules.store_role(data),"money":1000000,"inventory":{"wood":100,"bamboo":100,"rope":100}}
  var actor := {"identity":"clearance-player","position":[first.x,first.z]}
  for point: Vector2 in positions:
   actor.position = [point.x,point.y]
   player.walk_mode = false
   var issue := ValleyPersonalRules.placement_problem(main,actor,data,cell,wallet,[actor])
   check(issue.contains("villager"),type+" multiplayer rejects body-radius overlap at "+str(point))
   check(not grid.get_footprint_cells(cell,data.footprint).has(grid.world_to_grid(Vector3(point.x,0,point.y))),"Regression position's center is outside new footprint")
   player.walk_mode = true
   player.global_position = Vector3(point.x,work.height(),point.y)
   check(work.placement_problem(cell,data.footprint,type).contains("standing"),type+" Solo rejects body overlap even outside center cell")
  var safe := Vector2(low.x-Motion.RADIUS-0.08,middle.y)
  actor.position = [safe.x,safe.y]
  player.walk_mode = false
  check(ValleyPersonalRules.placement_problem(main,actor,data,cell,wallet,[actor]).is_empty(),type+" placement remains possible beyond collision clearance")
  var victim := {"identity":"other","position":[low.x-0.1,middle.y]}
  check(ValleyPersonalRules.placement_problem(main,actor,data,cell,wallet,[actor,victim]).contains("villager"),"Another player's body also blocks unsafe placement")
  var item: Building = save.create_building(data,cell,{})
  var point := Vector3(low.x-0.1,work.height(),middle.y)
  check(not Motion.clear_at(work,point),"Forced legacy placement recreates the stuck overlap")
  var person := {"position":[point.x,point.z],"direction":[0.0,0.0],"y":point.y,"velocity":[1.0,0.0]}
  Motion.step(main,person,1.0/60.0,7)
  var recovered := Vector3(person.position[0],person.y,person.position[1])
  check(Motion.clear_at(work,recovered),type+" stuck player automatically recovers to clear land")
  check(recovered.distance_to(point) < 0.5,"Recovery uses nearest clear point instead of a distant teleport")
  var stable := recovered
  for frame in range(20): Motion.step(main,person,1.0/60.0,7)
  check(Vector2(person.position[0]-stable.x,person.position[1]-stable.z).length() < 0.0001,"Recovered idle character does not drift or jitter")
  person.direction = [1.0,0.0]
  for frame in range(30): Motion.step(main,person,1.0/60.0,7)
  check(Motion.clear_at(work,Vector3(person.position[0],person.y,person.position[1])),"Recovery does not allow walking through planted obstacles")
  # Solo and multiplayer share the same movement recovery.
  player.walk_mode = true
  player.global_position = point
  player.motion.clear()
  player.move_screen(Vector2.ZERO,1.0/60.0)
  check(Motion.clear_at(work,player.global_position),"Solo movement recovers an existing planting overlap")
  grid.remove_building(cell)
  item.queue_free()
  await process_frame
 player.walk_mode = false
 var road: BuildingData = save.get_building_data("mud_road")
 var center := grid.grid_to_world(cell)
 var actor := {"identity":"road-player","position":[center.x,center.z]}
 check(ValleyPersonalRules.placement_problem(main,actor,road,cell,{"role":"builder","money":10000,"inventory":{"wood":100}},[actor]).is_empty(),"Walkable roads remain placeable under a character")
 main.queue_free()
 await process_frame
 for suffix: String in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://player-placement-clearance-test.json"+suffix))
 print("PLAYER PLACEMENT CLEARANCE RESULT: %s failures" % failures)
 quit(1 if failures else 0)
