extends Node3D

const OUTFIT = preload("res://Assets/ProfessionCharacters/village_outfit.gd")
const MOVEMENT = preload("res://Assets/ProfessionCharacters/UAL1_Standard.glb")
const WORK = preload("res://Assets/ProfessionCharacters/UAL2_Standard.glb")
const MOVING_LAND_SECONDS := 0.10
const MOVING_ROLL_RECOVERY := 1.0
const IDLE_ACTION_INTERVAL := 30.0
const IDLE_ACTION_SECONDS := 10.0
const IDLE_ACTIONS := [&"Idle_FoldArms", &"Idle_Talking"]
const ROLE_MODELS := {"builder": Vector2i(2, 1), "dairy_farmer": Vector2i(1, 0), "dairy": Vector2i(1, 0), "farmer": Vector2i(0, 1), "woodcutter": Vector2i(1, 1), "trader": Vector2i(2, 0)}
static var shared_library: AnimationLibrary
const LOOPS := [&"Idle", &"Crouch_Idle", &"Crouch_Fwd", &"Sitting_Idle", &"Sprint", &"Jog_Fwd", &"Walk", &"Walk_Carry", &"Idle_Torch", &"Jump", &"Fixing_Kneeling", &"TreeChopping"]

class SeatLook extends SkeletonModifier3D:
	var pitch := 0.0
	var yaw := 0.0

	func _process_modification() -> void:
		if is_zero_approx(pitch) and is_zero_approx(yaw): return
		var rig := get_skeleton()
		var bone := rig.find_bone("Head")
		var pose := rig.get_bone_global_pose(bone).basis.orthonormalized()
		var local_pitch := (pose.inverse() * Vector3.RIGHT).normalized()
		var local_yaw := (pose.inverse() * Vector3.UP).normalized()
		var rotation := rig.get_bone_pose_rotation(bone)
		rig.set_bone_pose_rotation(bone, (rotation * Quaternion(local_yaw, yaw) * Quaternion(local_pitch, pitch)).normalized())

var seat_look: SeatLook
var player: AnimationPlayer
var body: Node3D
var skeleton: Skeleton3D
var carry: Node3D
var hand: Node3D
var prop_in_carry := false
var prop_in_left := false
var prop_is_axe := false
var prop_is_pail := false
var prop_handle_offset := 0.0
var prop: Node3D
var prop_source := 0
var prop_variant := 0
var idle_time := 0.0
var next_idle_action := 0
var was_seated := false
var bench_pose := false
var was_grounded := true
var action_serial := 0
var roll_id := 0
var action_clip: StringName
var action_time := 0.0
var clip: StringName
var stamina_bar: ProgressBar
var stamina_fill: StyleBoxFlat
var torch: Node3D
var outfit: OUTFIT

func setup(role: String) -> void:
	body = MOVEMENT.instantiate()
	add_child(body)
	player = body.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	if shared_library == null: shared_library = build_library()
	player.remove_animation_library("")
	player.add_animation_library("", shared_library)
	body.scale = Vector3.ONE * 1.32
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.hide()
	var design: Vector2i = ROLE_MODELS.get(role, ROLE_MODELS["farmer"])
	outfit = OUTFIT.new()
	body.add_child(outfit)
	outfit.fit(skeleton, design.x, design.y == 1)
	seat_look = SeatLook.new()
	skeleton.add_child(seat_look)
	hand = Node3D.new()
	body.add_child(hand)
	carry = Node3D.new()
	add_child(carry)
	outfit.pose_updated.connect(align_bench_pose)
	outfit.pose_updated.connect(update_grips)
	play(&"Idle")

func build_library() -> AnimationLibrary:
	var source := WORK.instantiate()
	var work_player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
	var source_library := player.get_animation_library("")
	var library := AnimationLibrary.new()
	for original: StringName in source_library.get_animation_list():
		var id := StringName(String(original).trim_suffix("_Loop"))
		if id in LOOPS or id in [&"Idle_Talking", &"Jump_Land", &"Jump_Start", &"Roll", &"Sitting_Enter", &"Sitting_Exit"]:
			library.add_animation(id, source_library.get_animation(original))
	for id: StringName in [&"Farm_Harvest", &"Farm_PlantSeed", &"Farm_Watering", &"Idle_FoldArms", &"OverhandThrow", &"TreeChopping", &"Walk_Carry"]:
		var original := id if work_player.has_animation(id) else StringName(String(id) + "_Loop")
		if work_player.has_animation(original): library.add_animation(id, work_player.get_animation(original))
	source.free()
	for id: StringName in library.get_animation_list():
		var animation := library.get_animation(id).duplicate() as Animation
		animation.loop_mode = Animation.LOOP_LINEAR if id in LOOPS else Animation.LOOP_NONE
		library.remove_animation(id)
		library.add_animation(id, animation)
	return library

func play(id: StringName) -> void:
	if clip == id or not player.has_animation(id): return
	clip = id
	var speed := player.get_animation(id).length / IDLE_ACTION_SECONDS if id in IDLE_ACTIONS else 1.0
	player.play(id, 0.12, speed)

func trigger(id: StringName, seconds: float = 0.0) -> void:
	if not player.has_animation(id): return
	action_clip = id
	action_time = seconds if seconds > 0.0 else player.get_animation(id).length
	if clip == id:
		if not player.is_playing():
			clip = &""
			play(id)
		player.seek(0.0)
	else:
		play(id)

func roll_playing() -> bool:
	return action_clip == &"Roll" and player.is_playing() and player.current_animation == &"Roll"

func update_motion(delta: float, motion: Dictionary, moving: bool, equipped: String, _swing: float, _role: String) -> void:
	var seat := int(motion.get("seat", -1))
	var seated := seat >= 0
	if seated:
		bench_pose = seat < 1000
	var grounded := bool(motion.get("grounded", true))
	var walking_with_cargo := not equipped.is_empty() and not equipped.begins_with("tool:")
	var rolling := int(motion.get("roll_id", 0))
	action_time = maxf(0.0, action_time - delta)
	if seated != was_seated:
		trigger(&"Sitting_Enter" if seated else &"Sitting_Exit")
	elif rolling != roll_id and rolling > 0:
		trigger(&"Roll")
	elif grounded != was_grounded and not roll_playing() and not motion.has("work_yaw"):
		trigger(&"Jump_Land" if grounded else &"Jump_Start")
	if grounded and moving and action_clip == &"Jump_Land" and player.current_animation == &"Jump_Land":
		# Keep the initial touchdown pose, then match the feet to ground movement.
		var recovery_left := maxf(0.0, MOVING_LAND_SECONDS - player.current_animation_position)
		action_time = minf(action_time, recovery_left)
	# The full tumble is done by this point. Blend into locomotion before the
	# library clip's slow stand-up can play over ongoing movement.
	if grounded and moving and roll_playing() and player.current_animation_position >= MOVING_ROLL_RECOVERY:
		action_clip = &""
		action_time = 0.0
	var serial := int(motion.get("action_serial", 0))
	var working := motion.has("work_yaw") and float(motion.get("action_remaining", 0.0)) > 0.0
	if serial != action_serial and (working or not roll_playing()) and float(motion.get("action_remaining", 0.0)) > 0.0:
		var next := StringName(motion.get("action_clip", ""))
		trigger(next, float(motion.action_remaining) if working else 0.0)
	action_serial = serial
	was_seated = seated
	was_grounded = grounded
	roll_id = rolling
	var standing_idle := not (moving or seated or not grounded or bool(motion.get("sneak", false)) or walking_with_cargo or equipped == "tool:torch" or working)
	if not standing_idle:
		idle_time = 0.0
		next_idle_action = 0
		if action_clip in IDLE_ACTIONS:
			action_clip = &""
			action_time = 0.0
	elif action_time <= 0.0 and not roll_playing():
		idle_time += delta
		if idle_time >= IDLE_ACTION_INTERVAL:
			trigger(IDLE_ACTIONS[next_idle_action], IDLE_ACTION_SECONDS)
			next_idle_action = (next_idle_action + 1) % IDLE_ACTIONS.size()
			idle_time = 0.0
	if action_time > 0.0 or roll_playing():
		play(action_clip)
	elif seated:
		play(&"Sitting_Idle")
	elif not grounded:
		play(&"Jump")
	elif bool(motion.get("sneak", false)):
		play(&"Crouch_Fwd" if moving else &"Crouch_Idle")
	elif moving:
		play(&"Walk_Carry" if walking_with_cargo else &"Jog_Fwd" if bool(motion.get("jogging", false)) else &"Sprint" if bool(motion.get("running", false)) else &"Walk")
	else:
		play(&"Idle_Torch" if equipped == "tool:torch" else &"Idle")
	if equipped == "tool:torch" and torch == null:
		torch = make_torch()
		body.add_child(torch)
		update_grips()
	if torch != null: torch.visible = equipped == "tool:torch"

static func make_torch() -> Node3D:
	var root := Node3D.new()
	var head := load("res://Scenes/Visuals/fire_torch.tscn").instantiate() as Node3D
	head.scale = Vector3.ONE * 0.44
	head.position.y = -0.38
	root.add_child(head)
	return root

func show_prop(source: Node3D, cargo: bool, left: bool = false) -> void:
	var source_id := source.get_instance_id() if is_instance_valid(source) else 0
	var variant := int(source.get_meta("variant", 0)) if source_id != 0 else 0
	if source_id != prop_source or variant != prop_variant or cargo != prop_in_carry:
		if is_instance_valid(prop):
			prop.hide()
			prop.queue_free()
		prop = null
		prop_source = source_id
		prop_variant = variant
		prop_in_carry = cargo
		if source_id != 0:
			var actor := get_parent()
			prop_is_axe = source == actor.axe
			prop_is_pail = source == actor.water_pail or str(source.get_meta("item", "")) == "well_water"
			prop_handle_offset = 0.15 if source == actor.sickle else 0.10 if source == actor.hammer else 0.0
			if actor.has_meta("hoe") and source == actor.get_meta("hoe"):
				prop_handle_offset = 0.05
			prop = source.duplicate() as Node3D
			(carry if cargo else hand).add_child(prop)
			prop.transform = Transform3D.IDENTITY
			if prop_is_axe:
				# The camping model's shaft is offset from its local Z axis.
				prop.rotation.z = PI
				prop.position.y = 0.184 if variant == 1 else 0.0
			prop.show()
	prop_in_left = left
	update_grips()

func align_bench_pose() -> void:
	if not bench_pose or not (was_seated or clip == &"Sitting_Exit"):
		body.position = Vector3.ZERO
		return
	# The bench anchors are at ground level. The authored sit lowers the pelvis
	# to 0.38m and shifts it back 0.37m, so lift it onto the 0.89m seat plank
	# and leave clearance between the torso and the backrest.
	var hip_height := outfit.waist.position.y * body.scale.y
	var seated_weight := 1.0 if clip == &"Sitting_Idle" else 1.0 - smoothstep(0.38, 0.82, hip_height)
	var forward := lerpf(0.62, 0.49, seated_weight) if was_seated else 0.49 * seated_weight
	body.position = Vector3(0.0, 0.65 * seated_weight, forward)

func update_grips() -> void:
	if is_instance_valid(torch) and torch.visible:
		torch.global_transform = Transform3D(body.global_basis, outfit.palm(true).origin)
	if not is_instance_valid(prop):
		return
	var palm := outfit.palm(prop_in_left)
	if prop_in_carry:
		var midpoint := (outfit.palm(true).origin + outfit.palm(false).origin) * 0.5
		carry.global_position = palm.origin if prop_is_pail else midpoint + global_basis.z * 0.07
		return
	if prop_is_axe and clip != &"TreeChopping":
		# At rest, point the axe forward and down from the palm, clear of the forearm.
		var outward := 0.18 if prop_in_left else -0.18
		palm.basis = body.global_basis * Basis.from_euler(Vector3(0.40, outward, PI))
	elif prop_is_axe or (prop_is_pail and clip == &"Farm_Watering"):
		# Retain the authored tool swing and move its pivot to the rendered hand.
		var bone := skeleton.find_bone("hand_l" if prop_in_left else "hand_r")
		palm.basis = skeleton.global_basis * skeleton.get_bone_global_pose(bone).basis
	elif prop_is_pail:
		palm.basis = body.global_basis
	elif prop_handle_offset > 0.0:
		palm.basis *= Basis(Vector3.RIGHT, PI / 2.0)
	hand.global_transform = palm
	if prop_handle_offset > 0.0:
		prop.position.y = prop_handle_offset

func update_seated_look(pitch: float, yaw: float, delta: float) -> void:
	var weight := 1.0 - exp(-8.0 * delta)
	seat_look.pitch = lerpf(seat_look.pitch, pitch, weight)
	seat_look.yaw = lerpf(seat_look.yaw, yaw, weight)

func show_stamina(motion: Dictionary) -> void:
	var stamina := float(motion.get("stamina", 20.0))
	if stamina_bar == null:
		if stamina >= 20.0: return
		var layer := CanvasLayer.new()
		add_child(layer)
		stamina_bar = ProgressBar.new()
		layer.add_child(stamina_bar)
		stamina_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		stamina_bar.offset_left = -65
		stamina_bar.offset_right = 65
		stamina_bar.offset_top = 52
		stamina_bar.offset_bottom = 61
		stamina_bar.max_value = 20.0
		stamina_bar.show_percentage = false
		stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamina_fill = StyleBoxFlat.new()
		stamina_fill.set_corner_radius_all(4)
		stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
	stamina_bar.visible = stamina < 20.0
	stamina_bar.value = stamina
	stamina_fill.bg_color = Color("d36149").lerp(Color("83c372"), stamina / 20.0)
