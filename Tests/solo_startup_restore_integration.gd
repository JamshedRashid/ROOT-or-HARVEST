extends "res://Tests/delivery_integration.gd"

const PATH := "user://solo-startup-restore-integration.json"

func open_world() -> Node3D:
 var world: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
 world.get_node("SaveManager").save_path = PATH
 root.add_child(world)
 return world

func run() -> void:
 DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
 main = open_world()
 await process_frame
 await process_frame
 var terrain: Node3D = main.get_node("WorldAtmosphere").terrain
 var inside: Vector3 = main.get_node("FarmWork").world(Vector2i(15, 15))
 var forest := Vector3(terrain.village.position.x - 20, 0, terrain.center.z)
 var dock := Vector3(terrain.village.end.x + 2.5, 0, terrain.dock_z)
 var ocean := Vector3(terrain.ocean_x + 20, 0, terrain.center.z)
 var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
 main.queue_free()
 await process_frame
 for point: Vector3 in [inside, forest, dock, ocean]:
  snapshot["solo"]["player"] = {"x": point.x, "z": point.z}
  var file := FileAccess.open(PATH, FileAccess.WRITE)
  file.store_string(JSON.stringify(snapshot))
  file.close()
  main = open_world()
  await process_frame
  await process_frame
  terrain = main.get_node("WorldAtmosphere").terrain
  var player: TownPlayer = main.get_node("TownPlayer")
  var actual := Vector2(player.global_position.x, player.global_position.z)
  if point == ocean:
   check(terrain.walkable_point(player.global_position), "Invalid saved ocean position falls back to walkable land")
  else:
   check(actual.distance_to(Vector2(point.x, point.z)) < 0.01, "Fresh scene restores saved position %s exactly" % point)
  check(not main.get_node("SaveManager").loading, "Startup finishes loading")
  main.queue_free()
  await process_frame
 DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
 print("SOLO STARTUP RESTORE RESULT: %s failures" % failures)
 quit(1 if failures else 0)
