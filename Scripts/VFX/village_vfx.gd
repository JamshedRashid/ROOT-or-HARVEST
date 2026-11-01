extends RefCounted
## Cosmetic emitters only. No inventory, saves or gameplay RNG.
const SHADER = preload("res://Assets/Shaders/village_particles.gdshader")

static func emitter(parent: Node3D, texture_name: String, tint: Color, count: int, life: float, size: float, velocity: float) -> CPUParticles3D:
 var particles := CPUParticles3D.new()
 particles.name = "VillageParticles"
 particles.amount = count
 particles.lifetime = life
 particles.local_coords = false
 particles.direction = Vector3.UP
 particles.spread = 30
 particles.initial_velocity_min = velocity*0.7
 particles.initial_velocity_max = velocity
 particles.gravity = Vector3(0,-0.15,0)
 particles.scale_amount_min = size*0.6
 particles.scale_amount_max = size
 var gradient := Gradient.new()
 gradient.offsets = PackedFloat32Array([0,0.15,1])
 gradient.colors = PackedColorArray([Color(tint.r,tint.g,tint.b,0),tint,Color(tint.r,tint.g,tint.b,0)])
 particles.color_ramp = gradient
 var mesh := QuadMesh.new()
 mesh.size = Vector2.ONE
 var material := ShaderMaterial.new()
 material.shader = SHADER
 material.set_shader_parameter("particle_texture",load("res://Assets/VFX/Brackeys/"+texture_name+".png"))
 mesh.material = material
 particles.mesh = mesh
 particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 particles.visibility_aabb = AABB(Vector3(-5,-2,-5),Vector3(10,12,10))
 parent.add_child(particles)
 return particles

static func smoke(parent: Node3D, at: Vector3, size: float = 0.7) -> CPUParticles3D:
 var particles := emitter(parent,"smoke_01",Color(0.52,0.49,0.44,0.18),5,3.5,size,0.55)
 particles.position = at
 particles.gravity = Vector3(0.04,0.08,0)
 return particles

static func burst(world: Node3D, at: Vector3, kind: String) -> void:
 if not is_instance_valid(world) or not world.is_inside_tree(): return
 var host := world.get_parent()
 if host is ValleyNetwork and host.server_mode:
  host.publish_vfx(world,at,kind)
  return
 if DisplayServer.get_name() == "headless": return
 if world.get_tree().get_nodes_in_group("village_vfx_burst").size() >= 24: return
 var root := Node3D.new()
 root.add_to_group("village_vfx_burst")
 world.add_child(root)
 root.global_position = at+Vector3(0,0.1,0)
 var tint := Color(0.40,0.28,0.15,0.65) if kind == "wood" else Color(0.48,0.40,0.28,0.35)
 var p := emitter(root,"dirt_01",tint,6,0.65,0.35,0.8)
 p.one_shot = true
 p.explosiveness = 1.0
 p.gravity = Vector3(0,-1.8,0)
 p.spread = 65
 p.restart()
 world.get_tree().create_timer(1.0).timeout.connect(root.queue_free)
