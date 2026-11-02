extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(1280,800)
 var world: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 var save: Node=world.get_node("SaveManager")
 save.save_path="user://flock-preview-only.json"
 root.add_child(world)
 await create_timer(0.3).timeout
 var coop: YardCoop=save.create_building(save.get_building_data("chicken_coop"),Vector2i(12,12),{"legacy_road_exempt":true})
 var loft: PigeonLoft=save.create_building(save.get_building_data("pigeon_loft"),Vector2i(15,12),{})
 save.authoritative=false
 coop.add_bird("hen")
 coop.add_bird("rooster")
 coop.add_bird("hen")
 coop.flock[-1]["style"]="rocky"
 coop.add_bird("chick")
 loft.add_bird("pigeon")
 loft.add_bird("pigeon")
 var cycle: DayNightCycle=world.get_node("DayNightCycle")
 cycle.enabled=false
 cycle.day_fraction=0.12
 cycle.apply_lighting()
 var context: Node=world.get_node("WorldAtmosphere")
 context.set_process(false)
 context.elapsed=15
 coop.render_flock()
 loft.render_flock()
 var player: Node=world.get_node("TownPlayer")
 player.set_process(false);player.set_physics_process(false)
 var pivot: Node=world.get_node("CameraPivot")
 pivot.set_process(false);pivot.set_physics_process(false)
 var camera: Camera3D=world.get_node("CameraPivot/MainCamera")
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=55
 var center: Vector3=(coop.global_position+loft.global_position)*0.5
 camera.global_position=center+Vector3(9,8,17)
 camera.look_at(center+Vector3(0,1.3,1.8))
 world.get_node("UI").hide()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://Docs/yard-flock-preview.png")
 quit()
