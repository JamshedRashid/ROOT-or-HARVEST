extends SceneTree
func _initialize() -> void: run.call_deferred()
func luminance_at(picture: Image, camera: Camera3D, at: Vector3) -> float:
 var pixel := camera.unproject_position(at)
 var c := picture.get_pixel(clampi(int(pixel.x),0,picture.get_width()-1),clampi(int(pixel.y),0,picture.get_height()-1))
 return c.get_luminance()
func run() -> void:
 root.size = Vector2i(1100,750)
 var world := Node3D.new()
 root.add_child(world)
 var holder := WorldEnvironment.new()
 holder.name="VillageLight"
 holder.environment=Environment.new()
 holder.environment.background_mode=Environment.BG_COLOR
 holder.environment.background_color=Color("050810")
 world.add_child(holder)
 var sun := DirectionalLight3D.new()
 sun.name="SunLight"
 world.add_child(sun)
 var cycle := DayNightCycle.new()
 cycle.enabled=false
 world.add_child(cycle)
 cycle.day_fraction=0.75
 cycle.apply_lighting()
 var ground := MeshInstance3D.new()
 var plane := PlaneMesh.new()
 plane.size=Vector2(35,35)
 ground.mesh=plane
 var material := StandardMaterial3D.new()
 material.albedo_color=Color("647951")
 ground.material_override=material
 world.add_child(ground)
 var camera := Camera3D.new()
 world.add_child(camera)
 camera.position=Vector3(12,16,15)
 camera.look_at(Vector3.ZERO)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=24
 var torch: Node3D=load("res://Scenes/Visuals/fire_torch.tscn").instantiate()
 world.add_child(torch)
 torch.hide()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var before := root.get_texture().get_image()
 torch.show()
 await create_timer(2.0).timeout
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var after := root.get_texture().get_image()
 var near_before:=luminance_at(before,camera,Vector3(3,0,0))
 var near_after:=luminance_at(after,camera,Vector3(3,0,0))
 print("TORCH GROUND brightness before=",near_before," after=",near_after)
 assert(near_after>near_before*1.4,"Torch must visibly illuminate surrounding ground")
 assert(cycle.environment.ambient_light_energy<0.2 and cycle.sun.light_energy<0.05,"Night must be darker")
 assert(torch.lights[0].omni_range==7.0,"Torch light covers circular nearby area")
 after.save_png("res://Docs/village-vfx-fire.png")
 var camp: Node3D=load("res://Scenes/Visuals/campfire.tscn").instantiate()
 world.add_child(camp)
 torch.clock=0
 camp.clock=0
 torch._process(0)
 camp._process(0)
 assert(is_equal_approx(camp.lights[0].omni_range,torch.lights[0].omni_range*1.25),"Campfire range is 25 percent larger than torch")
 assert(is_equal_approx(camp.lights[0].light_energy,torch.lights[0].light_energy*1.25),"Campfire brightness is 25 percent greater than torch")
 print("CAMPFIRE RESULT: 25 percent range and brightness checks passed")
 print("NIGHT TORCH RENDER RESULT: passed darker night and visible ground illumination")
 quit()
