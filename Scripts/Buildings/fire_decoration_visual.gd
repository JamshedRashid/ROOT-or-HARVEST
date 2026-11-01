extends Node3D
## Cosmetic local animation only; no production, resources, audio or RPC.
const FIRE := preload("res://Assets/Shaders/stylized_fire.gdshader")
@export_enum("Oven","Forge","Campfire","Torch") var effect_kind := 0
var materials: Array[ShaderMaterial] = []
var lights: Array[OmniLight3D] = []
var sparks: Array[Dictionary] = []
var clock := 0.0
var speed := 1.0
var power := 1.0
var paused := false
var sparks_enabled := true
func _ready() -> void:
    set_meta("preserve_model_proportions",true)
    match effect_kind:
        0: build_oven()
        1: build_forge()
        2: build_camp()
        3: build_torch()

func material(color: String, emissive: bool = false) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color = Color(color)
    result.roughness = 1.0
    if emissive: result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return result

func box(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = material(color)
    node.mesh = mesh
    parent.add_child(node)
    node.position = at
    return node

func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 10
    mesh.material = material(color)
    node.mesh = mesh
    parent.add_child(node)
    node.position = at
    return node

func flame(parent: Node3D, base: Vector3, width: float, height: float, seed: float) -> void:
    var card := MeshInstance3D.new()
    card.name = "Flame"
    var mesh := QuadMesh.new()
    mesh.size = Vector2(width,height)
    card.mesh = mesh
    card.position = base+Vector3(0,height*0.5,0)
    card.extra_cull_margin = height
    card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var shader := ShaderMaterial.new()
    shader.shader = FIRE
    shader.set_shader_parameter("phase",seed)
    card.material_override = shader
    materials.append(shader)
    parent.add_child(card)
    var light := OmniLight3D.new()
    light.position = base+Vector3(0,height*0.35,0.35)
    light.light_color = Color("ff9b3d")
    light.omni_range = 8.75 if effect_kind == 2 else 7.0 if effect_kind == 3 else 2.8
    light.omni_attenuation = 0.7 if effect_kind in [2,3] else 1.0
    light.light_energy = 1.5
    parent.add_child(light)
    lights.append(light)
    if DisplayServer.get_name() != "headless":
        var effects = preload("res://Scripts/VFX/village_vfx.gd")
        effects.smoke(parent,base+Vector3(0,height*0.8,0),0.65 if effect_kind == 3 else 1.0)
        var embers = effects.emitter(parent,"spark_01",Color(1.0,0.50,0.12,0.7),4,1.3,0.07,0.65)
        embers.position = base
        embers.gravity = Vector3(0,0.2,0)
        var tongues = effects.emitter(parent,"flame_01",Color(1.0,0.58,0.13,0.20),3,0.8,0.35,0.5)
        tongues.position = base+Vector3(0,height*0.3,0)

    for i in range(3):
        var ember := MeshInstance3D.new()
        var ember_mesh := SphereMesh.new()
        ember_mesh.radius = 0.022
        ember_mesh.height = 0.044
        ember_mesh.radial_segments = 4
        ember_mesh.rings = 2
        ember_mesh.material = material("ffb447",true)
        ember.mesh = ember_mesh
        ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(ember)
        sparks.append({"node":ember,"base":base,"height":height,"phase":seed+i*0.73})

func build_oven() -> void:
    var oven := self
    box(oven,Vector3(0,0.25,0),Vector3(2.7,0.5,2.0),"726858")
    box(oven,Vector3(0,1.1,-0.7),Vector3(2.7,1.4,0.35),"493f34")
    for side in [-1,1]:
        for level in range(3): box(oven,Vector3(side*1.1,0.65+level*0.42,0.1),Vector3(0.45,0.39,1.9),"ae8867")
    box(oven,Vector3(0,1.95,0),Vector3(2.8,0.45,2.05),"ad7653")
    box(oven,Vector3(0.8,2.8,-0.4),Vector3(0.6,1.35,0.65),"876e5d")
    flame(oven,Vector3(-0.25,0.5,0.5),1.6,1.45,0.0)
    for i in range(3):
        var loaf := cylinder(oven,Vector3(-0.65+i*0.58,0.58,1.12),0.19,0.18,"dca65a")
        loaf.scale = Vector3(1,1,1.5)

func build_forge() -> void:
    var forge := self
    box(forge,Vector3(0,0.55,0),Vector3(2.3,1.1,1.8),"656f70")
    box(forge,Vector3(0,1.12,0),Vector3(1.8,0.15,1.5),"332b29")
    for i in range(8): box(forge,Vector3(sin(i*2.5)*0.65,1.25,cos(i*2.5)*0.45),Vector3(0.32,0.15,0.27),"712d1c")
    box(forge,Vector3(-0.9,2.05,-0.75),Vector3(0.45,3.0,0.45),"798181")
    box(forge,Vector3(0,2.8,-0.75),Vector3(2.3,0.25,0.6),"626d70")
    flame(forge,Vector3(0,1.2,0.05),1.7,1.65,2.3)
    box(forge,Vector3(1.15,0.35,1.1),Vector3(0.65,0.7,0.65),"624637")
    box(forge,Vector3(1.15,0.85,1.1),Vector3(0.95,0.3,0.45),"a1adb0")

func build_camp() -> void:
    var camp := self
    for i in range(10):
        var a := i*TAU/10
        var rock := box(camp,Vector3(sin(a),0.2,cos(a)),Vector3(0.5,0.4,0.45),"89908a")
        rock.rotation.y = -a
    for i in range(3):
        var log_node := cylinder(camp,Vector3(0,0.25+i*0.07,0),0.16,1.5,"764833")
        log_node.rotation = Vector3(PI*0.5,i*PI/3,0)
    flame(camp,Vector3(0,0.3,0),1.7,2.3,4.7)

func build_torch() -> void:
    var torch := self
    cylinder(torch,Vector3(0,0.15,0),0.7,0.3,"8c9290")
    cylinder(torch,Vector3(0,1.05,0),0.13,1.9,"78543e")
    cylinder(torch,Vector3(0,2.0,0),0.24,0.45,"524d48")
    for i in range(4):
        var a := i*PI*0.5
        box(torch,Vector3(sin(a)*0.21,2.25,cos(a)*0.21),Vector3(0.07,0.5,0.07),"6b665f")
    flame(torch,Vector3(0,2.05,0),0.9,1.55,7.1)

func _process(delta: float) -> void:
    if not paused: clock += delta*speed
    for shader: ShaderMaterial in materials:
        shader.set_shader_parameter("animation_time",clock)
        shader.set_shader_parameter("intensity",power)
    for i in range(lights.size()): lights[i].light_energy = power*(1.25 if effect_kind == 2 else 1.0)*((3.2 if effect_kind in [2,3] else 1.4)+sin(clock*9+i*3)*0.12+sin(clock*15+i)*0.08)
    for ember: Dictionary in sparks:
        ember.node.visible = sparks_enabled
        var progress := fposmod(clock*0.4+float(ember.phase),1.0)
        ember.node.position = ember.base+Vector3(sin(clock*2+float(ember.phase))*0.22,progress*float(ember.height)*1.6,0)
        ember.node.scale = Vector3.ONE*(1.0-progress)
