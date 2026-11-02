extends "res://Tests/friends_save_continue_integration.gd"
const Collision=preload("res://Scripts/Characters/model_walk_collision.gd")
func run() -> void:
 test_port=24942
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 if code.is_empty():check(false,"Host connects");quit(1);return
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var world: Node3D=ui.local_server.rooms[code].world
 var save: Node=world.get_node("SaveManager")
 var work: FarmWork=world.get_node("FarmWork")
 ui.set_process(false)
 ui.set_physics_process(false)
 var crop: Building=save.create_building(save.get_building_data("paddy"),Vector2i(5,5),{})
 var tree: Building=save.create_building(save.get_building_data("lemon_tree"),Vector2i(8,5),{})
 var stool: Building=save.create_building(save.get_building_data("farm_stool"),Vector2i(12,5),{})
 await create_timer(0.2).timeout
 check(Collision.low_crop(crop),"Field crop classified as passable")
 check(not Collision.low_crop(tree),"Lemon tree remains solid")
 check(work.player_walkable(crop.global_position),"Player can cross low crop")
 var tree_shapes:=Collision.shapes(tree,work.height())
 check(not tree_shapes.is_empty(),"Fruit tree has actual visual obstacles")
 if not tree_shapes.is_empty():
  var center: Vector2=tree_shapes[0].get_center()
  check(not work.player_walkable(tree.to_global(Vector3(center.x,0,center.y))),"Player cannot pass through fruit-tree geometry")
 for turn in range(4):
  stool.apply_orientation(turn)
  var shapes:=Collision.shapes(stool,work.height())
  check(not shapes.is_empty(),"Rotated prop has collision")
  if shapes.is_empty():continue
  var center:=shapes[0].get_center()
  check(not work.player_walkable(stool.to_global(Vector3(center.x,0,center.y))),"Rotated prop blocks its model")
  var bounds:=FarmWork.prop_bounds(stool)
  check(work.player_walkable(stool.to_global(Vector3(bounds.end.x+0.4,0,0))),"Rotated prop leaves unused plot walkable")
 # A simple native-looking wall: broad reservation, narrow actual design.
 var data:=BuildingData.new()
 data.building_type="collision_test_wall"
 var item:=Building.new()
 item.setup(Vector2i(15,5),data)
 world.add_child(item)
 item.global_position=work.world(Vector2i(15,5))
 FarmVisuals.box(item,Vector3(0,1,0),Vector3(0.4,2,1.5),Color.WHITE)
 work.grid.add_building_footprint(item.grid_position,Vector2i.ONE,item)
 check(not work.player_walkable(item.global_position),"Building body stays solid")
 check(work.player_walkable(item.global_position+Vector3(0.9,0,0)),"Empty margin beside building is passable")
 var person: Dictionary={"position":[crop.global_position.x,crop.global_position.z],"direction":[1.0,0.0],"y":work.height(),"velocity":[0.0,0.0],"sprint":true}
 var before: float=person.position[0]
 preload("res://Scripts/Multiplayer/valley_motion.gd").step(world,person,0.1,5.0)
 check(float(person.position[0])>before,"Authoritative movement runs across crop")
 work.grid.remove_building(item.grid_position)
 item.queue_free()
 await stop(host)
 print("MODEL WALK COLLISION FAILURES: ",failures)
 quit(1 if failures else 0)
