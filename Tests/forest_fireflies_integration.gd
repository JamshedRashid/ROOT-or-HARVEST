extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
 var world: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 world.get_node("SaveManager").save_path="user://fireflies-test.json"
 root.add_child(world)
 await create_timer(0.5).timeout
 var context: Node3D=world.get_node("WorldAtmosphere")
 context.set_process(false)
 var cycle: DayNightCycle=world.get_node("DayNightCycle")
 cycle.enabled=false
 cycle.day_fraction=0.75
 context.rain=0
 context.elapsed=10
 var swarm: Node=context.fireflies
 var player: Node3D=world.get_node("TownPlayer")
 player.set_physics_process(false)
 player.set_process(false)
 player.walk_mode=true
 var site:=Vector3.ZERO
 for at: Vector3 in context.terrain.perches:
  if not context.terrain.village.grow(8).has_point(Vector2(at.x,at.z)) and at.x<context.terrain.village.position.x-8 and context.terrain.height_at(at.x,at.z)<context.terrain.base_y+10:
   site=Vector3(at.x,context.terrain.height_at(at.x,at.z),at.z)
   break
 player.global_position=site
 swarm.choose(context,site,0)
 check(swarm.planned and swarm.count>=2 and swarm.count<=5,"Sparse group chooses forest site with two to five bugs")
 for i in range(80):swarm.tick(context,0.1)
 var visible_count:=0
 for bug: Sprite3D in swarm.bugs:
  if bug.visible:visible_count+=1
 check(visible_count==swarm.count and visible_count<=5,"Night shows only the planned small group")
 var first: Vector3=swarm.bugs[0].global_position
 context.elapsed+=0.1
 swarm.tick(context,0.1)
 check(swarm.bugs[0].global_position.distance_to(first)<0.15,"Fireflies drift slowly")
 check(not context.terrain.village.has_point(Vector2(swarm.anchor.x,swarm.anchor.z)),"Firefly group remains outside playable village")
 var crow: Node=context.crow
 cycle.day_fraction=0.25
 crow.choose(context,0)
 context.elapsed=32
 crow.tick(context)
 check(crow.planned and crow.bird.visible and crow.bird.frame<14,"Crow perches with idle/peck sprite animation")
 var landed: Vector3=crow.bird.global_position
 context.elapsed=15
 crow.tick(context)
 check(crow.bird.frame>=35 and crow.bird.global_position.distance_to(landed)>1,"Crow approaches using wing animation")
 var kinds: Dictionary={}
 cycle.day_fraction=0.45
 for i in range(100):
  crow.choose(context,i)
  kinds[crow.kind]=true
 check(kinds.has("ocean") and kinds.size()>3,"Crow visits vary and include sunset ocean flight")
 cycle.day_fraction=0.75
 context.elapsed=10
 crow.tick(context)
 check(not crow.bird.visible,"Crow rests at night")
 var camera: Camera3D=world.get_node("CameraPivot/MainCamera")
 world.get_node("CameraPivot").set_process(false)
 world.get_node("CameraPivot").set_physics_process(false)
 world.get_node("UI").hide()
 cycle.apply_lighting()
 context.visuals(0.1)
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=65
 camera.global_position=swarm.anchor+Vector3(5,3.2,7)
 camera.look_at(swarm.anchor+Vector3.UP*1.2)
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://Docs/forest-fireflies.png")
 cycle.day_fraction=0.25
 for i in range(100):swarm.tick(context,0.1)
 check(not swarm.bugs[0].visible,"Fireflies fade out during daylight")
 cycle.day_fraction=0.75
 context.rain=1.0
 for i in range(100):swarm.tick(context,0.1)
 check(not swarm.bugs[0].visible,"Fireflies stay hidden in heavy rain")
 world.queue_free()
 await process_frame
 print("FIREFLIES FAILURES: ",failures)
 quit(1 if failures else 0)
