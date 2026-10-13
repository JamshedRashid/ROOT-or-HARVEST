extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 root.size=Vector2i(1100,900)
 var scene := Node3D.new()
 root.add_child(scene)
 var environment := WorldEnvironment.new()
 environment.environment=Environment.new()
 environment.environment.background_mode=Environment.BG_COLOR
 environment.environment.background_color=Color("d7e1d6")
 environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color=Color("ffe9cb")
 environment.environment.ambient_light_energy=0.65
 scene.add_child(environment)
 var light := DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-45,-25,0)
 light.shadow_enabled=true
 scene.add_child(light)
 scene.add_child(load("res://Scenes/Buildings/CafeVisual.tscn").instantiate())
 var camera := Camera3D.new()
 scene.add_child(camera)
 camera.position=Vector3(10,8,12)
 camera.look_at(Vector3(0,1.8,0))
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=12
 camera.current=true
 await create_timer(0.5).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/cafe-preview.png")
 quit()
