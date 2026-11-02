extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(640,640)
 var world:=Node3D.new()
 root.add_child(world)
 var environment:=WorldEnvironment.new()
 environment.environment=Environment.new()
 environment.environment.background_mode=Environment.BG_COLOR
 environment.environment.background_color=Color("f5f2e5")
 environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_energy=0.65
 world.add_child(environment)
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-40,-35,0)
 world.add_child(sun)
 var loft:=PigeonLoft.new()
 loft.building_data=load("res://Content/Buildings/pigeon_loft_data.tres")
 loft.build_workshop_visual()
 var model:=Node3D.new()
 for child: Node in loft.get_children():
  loft.remove_child(child)
  model.add_child(child)
 loft.free()
 world.add_child(model)
 var camera:=Camera3D.new()
 world.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=6.3
 camera.position=Vector3(6,5,8)
 camera.look_at(Vector3(0,2.3,0))
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://Assets/Previews/pigeon_loft.png")
 quit()
