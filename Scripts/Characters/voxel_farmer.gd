extends Node3D
class_name VoxelFarmer

const ProfessionAvatar = preload("res://Scripts/Characters/profession_avatar.gd")
var profession_visual: ProfessionAvatar
var autonomous_visual := false

func enable_profession_visual(model_role: String, autonomous: bool = false) -> void:
	if is_instance_valid(profession_visual): return
	if autonomous and DisplayServer.get_name() == "headless": return
	autonomous_visual = autonomous
	profession_visual = ProfessionAvatar.new()
	add_child(profession_visual)
	profession_visual.setup(model_role)
	rig.hide()
	stool.hide()

var role: String = "farmer"
var rope_coil: Node3D
var logs: Node3D
var axe: Node3D
var rig: Node3D
var head: Node3D
var torso: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_elbow: Node3D
var right_elbow: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_knee: Node3D
var right_knee: Node3D
var bundle: Node3D
var milk_pail: Node3D
var water_pail: Node3D
var sickle: Node3D
var stool: Node3D
var hammer: Node3D
var fishing_rod: Node3D
var fish_basket: Node3D
var phase: float = 0.0

func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

func box(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return FarmVisuals.box(parent, at, size, Color(color))

func _ready() -> void:
	rig = pivot(self, Vector3.ZERO)
	torso = pivot(rig, Vector3(0, 1.1, 0))
	box(torso, Vector3(0, 0.36, 0), Vector3(0.66, 0.72, 0.38), ("c29657" if role == "builder" else "4d9192" if role == "fisherman" else "467faa" if role == "visitor" else "f3eee0" if role == "farmer" else "8ca276" if role == "woodcutter" else "b66a55"))
	box(torso, Vector3(0, 0.72, 0.13), Vector3(0.22, 0.05, 0.15), "cbb896")
	box(torso, Vector3(0, 0.88, 0), Vector3(0.21, 0.2, 0.23), "b9845b")
	head = pivot(torso, Vector3(0, 1.08, 0))
	box(head, Vector3.ZERO, Vector3(0.51, 0.49, 0.46), "c49167")
	box(head, Vector3(0, 0.12, -0.21), Vector3(0.53, 0.25, 0.08), "3a3027")
	for side: float in [-1.0, 1.0]:
		box(head, Vector3(side * 0.12, 0.035, 0.238), Vector3(0.065, 0.055, 0.035), "292b27")
		box(head, Vector3(side * 0.13, 0.1, 0.24), Vector3(0.095, 0.025, 0.025), "423125")
		box(head, Vector3(side * 0.275, 0, 0), Vector3(0.045, 0.12, 0.13), "c49167")
	box(head, Vector3(0, -0.04, 0.27), Vector3(0.07, 0.1, 0.07), "ad744e")
	box(head, Vector3(0, -0.12, 0.245), Vector3(0.19, 0.035, 0.025), "4d3427")
	box(head, Vector3(0, 0.26, 0), Vector3(0.97, 0.1, 0.76), "dcb668")
	box(head, Vector3(0, 0.4, 0), Vector3(0.54, 0.2, 0.49), "d0a350")
	box(head, Vector3(0, 0.32, 0), Vector3(0.56, 0.065, 0.51), "7b6340")
	for x: int in range(6):
		box(head, Vector3(-0.4 + x * 0.16, 0.318, 0.32), Vector3(0.045, 0.01, 0.12), "eed092")
	# A single wrapped lungi with a checked textile surface, not two trouser legs.
	box(rig, Vector3(0, 0.91, 0), Vector3(0.74, 0.62, 0.48), "256d69")
	for x: int in range(6):
		for y: int in range(5):
			var color := "c1cfaa" if (x + y) % 2 == 0 else "337e7b"
			for side: float in [-1.0, 1.0]:
				box(rig, Vector3(-0.305 + x * 0.122, 0.66 + y * 0.122, side * 0.246), Vector3(0.112, 0.112, 0.012), color)
	box(rig, Vector3(0.32, 0.9, 0.26), Vector3(0.075, 0.57, 0.075), "205851")
	box(torso, Vector3(-0.22, 0.43, 0.225), Vector3(0.16, 0.72, 0.06), "b24a3f")
	for i: int in range(5):
		box(torso, Vector3(-0.22, 0.12 + i * 0.13, 0.262), Vector3(0.17, 0.028, 0.01), "e6c0a0")
	for side: float in [-1.0, 1.0]:
		var arm := pivot(torso, Vector3(side * 0.44, 0.59, 0))
		box(arm, Vector3(0, -0.12, 0), Vector3(0.25, 0.28, 0.29), ("c29657" if role == "builder" else "4d9192" if role == "fisherman" else "467faa" if role == "visitor" else "f3eee0" if role == "farmer" else "8ca276" if role == "woodcutter" else "b66a55"))
		box(arm, Vector3(0, -0.3, 0), Vector3(0.17, 0.18, 0.2), "c49167")
		var elbow := pivot(arm, Vector3(0, -0.39, 0))
		box(elbow, Vector3(0, -0.17, 0), Vector3(0.17, 0.34, 0.2), "c49167")
		box(elbow, Vector3(0, -0.36, 0), Vector3(0.2, 0.15, 0.22), "b9845b")
		var leg := pivot(rig, Vector3(side * 0.18, 0.85, 0))
		box(leg, Vector3(0, -0.2, 0), Vector3(0.21, 0.4, 0.23), "b9845b")
		var knee := pivot(leg, Vector3(0, -0.4, 0))
		box(knee, Vector3(0, -0.17, 0), Vector3(0.18, 0.34, 0.2), "c49167")
		box(knee, Vector3(0, -0.37, 0.09), Vector3(0.26, 0.1, 0.39), "463d2d")
		box(knee, Vector3(0, -0.31, 0.09), Vector3(0.2, 0.06, 0.17), "b9845b")
		if side < 0:
			left_arm = arm
			left_elbow = elbow
			left_leg = leg
			left_knee = knee
		else:
			right_arm = arm
			right_elbow = elbow
			right_leg = leg
			right_knee = knee
	sickle = pivot(right_elbow, Vector3(0.03, -0.4, 0.08))
	box(sickle, Vector3(0, -0.15, 0), Vector3(0.075, 0.3, 0.075), "82572e")
	for i: int in range(15):
		var angle := float(i) / 14.0 * PI
		var blade := box(sickle, Vector3(0.24 + cos(angle) * 0.24, 0.03 + sin(angle) * 0.29, 0), Vector3(0.075, 0.085, 0.035), "d4e0df")
		blade.rotation.z = angle
	bundle = pivot(rig, Vector3(0, 1.12, 0.42))
	for i: int in range(7):
		var stalk := box(bundle, Vector3((i - 3) * 0.08, 0, 0), Vector3(0.065, 0.7, 0.065), "c9953c")
		stalk.rotation.z = (i - 3) * 0.06
		box(bundle, Vector3((i - 3) * 0.08, 0.36, 0), Vector3(0.1, 0.18, 0.1), "efd27a")
	box(bundle, Vector3(0, -0.04, 0), Vector3(0.58, 0.08, 0.1), "876142")
	milk_pail = pivot(rig, Vector3(0, 0.97, 0.46))
	box(milk_pail, Vector3.ZERO, Vector3(0.43, 0.42, 0.43), "e6e5d8")
	box(milk_pail, Vector3(0, 0.23, 0), Vector3(0.45, 0.06, 0.45), "becac8")
	box(milk_pail, Vector3(0, 0.27, 0), Vector3(0.34, 0.025, 0.34), "fff6d9")
	for side: float in [-1.0, 1.0]:
		box(milk_pail, Vector3(side * 0.23, 0.37, 0), Vector3(0.025, 0.32, 0.025), "7a8e8c")
	box(milk_pail, Vector3(0, 0.52, 0), Vector3(0.48, 0.025, 0.025), "7a8e8c")
	water_pail = pivot(right_elbow, Vector3(0,-0.35,0.15))
	water_pail.name = "WaterPail"
	water_pail.hide()
	water_pail.add_child(preload("res://Scripts/Characters/resource_bits_visuals.gd").bucket(false))
	axe = pivot(right_elbow, Vector3(0, -0.35, 0.1))
	axe.add_child(preload("res://Scenes/Visuals/KayKitWoodcutterAxe.tscn").instantiate())
	logs = pivot(rig, Vector3(0, 1.1, 0.5))
	logs.add_child(preload("res://Scripts/Characters/resource_bits_visuals.gd").cargo("wood",3,get_instance_id()))
	rope_coil = pivot(rig, Vector3(0, 1.1, 0.5))
	for i: int in range(4):
		var coil := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.16
		mesh.outer_radius = 0.28
		mesh.rings = 12
		mesh.ring_segments = 8
		coil.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("d8bc75")
		coil.material_override = material
		coil.position.y = i * 0.07
		rope_coil.add_child(coil)
	stool = pivot(self, Vector3(0, 0.22, -0.08))
	box(stool, Vector3.ZERO, Vector3(0.7, 0.12, 0.55), "926548")
	for side: float in [-1.0, 1.0]:
		box(stool, Vector3(side * 0.25, -0.11, 0), Vector3(0.1, 0.22, 0.38), "795239")
	hammer = pivot(right_elbow, Vector3(0, -0.35, 0.1))
	box(hammer, Vector3(0, -0.1, 0), Vector3(0.07, 0.5, 0.07), "94774a")
	box(hammer, Vector3(0, 0.15, 0), Vector3(0.32, 0.16, 0.15), "87989a")
	fishing_rod = pivot(right_elbow, Vector3(0, -0.36, 0.1))
	box(fishing_rod, Vector3(0, 0, 1.2), Vector3(0.065, 0.065, 2.6), "b29b5d")
	box(fishing_rod, Vector3(0, -0.7, 2.5), Vector3(0.015, 1.5, 0.015), "ddd6b9")
	fish_basket = pivot(rig, Vector3(0, 1.0, 0.5))
	box(fish_basket, Vector3.ZERO, Vector3(0.72, 0.35, 0.48), "b18b4e")
	for i: int in range(3):
		box(fish_basket, Vector3(-0.22 + i * 0.22, 0.2, 0), Vector3(0.13, 0.1, 0.36), "7ba3a7")
	pose("RESTING", 0.0, 0.0, {})

func set_axe_variant(variant: int) -> void:
	variant=clampi(variant,0,1)
	if int(axe.get_meta("variant",0))==variant:return
	for child in axe.get_children():axe.remove_child(child);child.queue_free()
	axe.add_child(load("res://Scenes/Visuals/CampingWoodcutterAxe.tscn" if variant==1 else "res://Scenes/Visuals/KayKitWoodcutterAxe.tscn").instantiate())
	axe.set_meta("variant",variant)

func set_watering_variant(variant: int) -> void:
	variant=clampi(variant,0,1)
	if int(water_pail.get_meta("variant",0))==variant:return
	for child: Node in water_pail.get_children():water_pail.remove_child(child);child.queue_free()
	if variant==0:water_pail.add_child(preload("res://Scripts/Characters/resource_bits_visuals.gd").bucket(false))
	else:
		var model: Node3D=load("res://Assets/Models/Farm30/Watering Can.glb").instantiate()
		water_pail.add_child(model)
		var bounds:=AABB()
		var found:=false
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			var box: AABB=(water_pail.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
			bounds=box if not found else bounds.merge(box)
			found=true
		var factor:=0.65/maxf(0.01,bounds.size.y)
		model.scale=Vector3.ONE*factor
		model.position=Vector3(-bounds.get_center().x*factor,-(bounds.position.y+bounds.size.y*0.92)*factor,-bounds.get_center().z*factor)
	water_pail.set_meta("variant",variant)

var axe_world: Node
var work_vfx_timer := 0.0
func pose(state: String, dt: float, progress: float, cargo: Dictionary) -> void:
	if is_inside_tree() and not is_instance_valid(axe_world):
		var ancestor: Node=get_parent()
		while ancestor!=null:
			if ancestor.has_node("SaveManager"): axe_world=ancestor;break
			ancestor=ancestor.get_parent()
	if is_instance_valid(axe_world) and axe_world.get_node("SaveManager").world_kind=="your_town":
		set_axe_variant(int(axe_world.get_node("SoloServices").worker_levels.get("axe_variant",0)))
		set_watering_variant(int(axe_world.get_node("SoloServices").worker_levels.get("watering_variant",0)) if role=="farmer" else 0)
	work_vfx_timer -= dt
	if state in ["CHOPPING","HARVESTING"] and work_vfx_timer <= 0 and is_inside_tree():
		work_vfx_timer = 0.85
		var world: Node = axe_world
		if is_instance_valid(world) and world is Node3D:
			preload("res://Scripts/VFX/village_vfx.gd").burst(world,global_position-global_transform.basis.z*0.7,"wood" if role == "woodcutter" else "dust")
	hammer.visible = role == "builder" and state == "CHOPPING"
	fishing_rod.visible = role == "fisherman" and state == "FISHING"
	fish_basket.visible = cargo.has("fish")
	phase += dt * (10.0 if state in ["WALKING", "CARRYING", "RETURNING"] else 2.0)
	var step := sin(phase)
	var walking := state in ["WALKING", "CARRYING", "RETURNING"]
	var loaded := not cargo.is_empty()
	rig.position.y = absf(sin(phase * 2.0)) * 0.045 if walking else sin(phase) * 0.015
	torso.rotation = Vector3(0.03, 0, step * 0.035) if walking else Vector3.ZERO
	left_leg.rotation.x = step * 0.65 if walking else 0.0
	right_leg.rotation.x = -step * 0.65 if walking else 0.0
	left_knee.rotation.x = maxf(0, -step) * 0.65 if walking else 0.0
	right_knee.rotation.x = maxf(0, step) * 0.65 if walking else 0.0
	left_arm.rotation = Vector3(-step * 0.7, 0, -0.04) if walking else Vector3.ZERO
	right_arm.rotation = Vector3(step * 0.7, 0, 0.04) if walking else Vector3.ZERO
	left_elbow.rotation.x = -0.25
	right_elbow.rotation.x = -0.25
	bundle.visible = cargo.has("wheat") or cargo.has("sugarcane")
	logs.visible = int(cargo.get("wood",0)) > 0 or int(cargo.get("oak_wood",0)) > 0
	if logs.visible:
		var id := "wood" if int(cargo.get("wood",0)) > 0 else "oak_wood"
		var key := id+str(mini(2,int(cargo[id])))
		if str(logs.get_meta("cargo_key","")) != key:
			for child: Node in logs.get_children(): logs.remove_child(child); child.queue_free()
			logs.add_child(preload("res://Scripts/Characters/resource_bits_visuals.gd").cargo(id,int(cargo[id]),get_instance_id()))
			logs.set_meta("cargo_key",key)
	water_pail.visible = role=="farmer" and int(water_pail.get_meta("variant",0))==1 and state=="WALKING"
	rope_coil.visible = cargo.has("rope")
	axe.visible = role == "woodcutter" and not loaded and state != "RESTING"
	milk_pail.visible = (cargo.has("milk") or cargo.has("goat_milk")) or state == "MILKING"
	sickle.visible = role == "farmer" and not loaded and state not in ["RESTING", "MILKING", "DELIVERING"]
	stool.visible = state == "RESTING"
	if loaded:
		left_arm.rotation.x = -0.65
		right_arm.rotation.x = -0.65
		left_elbow.rotation.x = -0.95
		right_elbow.rotation.x = -0.95
	if state in ["HARVESTING", "MILKING", "RESTING", "STANDING"]:
		var crouch := 1.0 - progress if state == "STANDING" else minf(1.0, progress * 4.0) if state != "RESTING" else 1.0
		rig.position.y -= crouch * 0.5
		left_leg.rotation.x = -crouch * 0.9
		right_leg.rotation.x = -crouch * 0.9
		left_knee.rotation.x = crouch * 1.25
		right_knee.rotation.x = crouch * 1.25
		torso.rotation.x = crouch * 0.26
		if state == "HARVESTING":
			right_arm.rotation = Vector3(-0.9, sin(progress * TAU * 3.0) * 0.8, -0.35)
			right_elbow.rotation.x = -0.6 + sin(progress * TAU * 3.0) * 0.3
			left_arm.rotation.x = -1.1
			left_elbow.rotation.x = -0.9
		elif state == "MILKING":
			left_arm.rotation.x = -0.6 + sin(progress * TAU * 3.0) * 0.2
			right_arm.rotation.x = -0.6 - sin(progress * TAU * 3.0) * 0.2
			left_elbow.rotation.x = -1.1
			right_elbow.rotation.x = -1.1
		elif state == "RESTING":
			left_arm.rotation.x = -0.35
			right_arm.rotation.x = -0.35
			left_elbow.rotation.x = -1.1
			right_elbow.rotation.x = -1.1
	if state == "CHOPPING":
		right_arm.rotation.x = -1.4 + sin(progress * TAU * 3.0) * 0.9
		right_elbow.rotation.x = -0.5
		torso.rotation.y = sin(progress * TAU * 3.0) * 0.14
	if state == "DELIVERING":
		var lower := sin(progress * PI)
		torso.rotation.x = lower * 0.45
		bundle.position.y = 1.12 - lower * 0.55
		milk_pail.position.y = 0.97 - lower * 0.45
	else:
		bundle.position.y = 1.12
		milk_pail.position.y = 0.97

	if autonomous_visual and is_instance_valid(profession_visual):
		var work_clip: StringName
		match state:
			"CHOPPING": work_clip = &"TreeChopping" if role == "woodcutter" else &"Fixing_Kneeling"
			"HARVESTING", "MILKING": work_clip = &"Farm_Harvest"
		if not work_clip.is_empty():
			profession_visual.play(work_clip)
		else:
			var sitting := {"seat": 0} if state == "RESTING" else {}
			profession_visual.update_motion(dt, sitting, walking, "cargo" if loaded else "", 0.0, role)
		var prop: Node3D
		for item: Node3D in [axe, sickle, hammer, bundle, logs, milk_pail, rope_coil, water_pail]:
			if item.visible: prop = item
		profession_visual.show_prop(prop, loaded)
