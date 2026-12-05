extends Node3D

signal pose_updated

# Classic skin proportions. The lower leg follows the mannequin's knee without rounding the silhouette.
const PIXEL := 0.055
const BOOTS := Color("5f3d29")
const EYES := Color("30241c")
const LIMB_LAYERS := ["Body", "Shirt", "Trousers", "Boots", "Outer layer"]
const RING := [Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)]

var rig: Skeleton3D
var limb_rig := Skeleton3D.new()
var limb_material := StandardMaterial3D.new()
var animation: AnimationPlayer
var pelvis: int
var spine: int
var head_bone: int
var torso := Node3D.new()
var waist := Node3D.new()
var head := Node3D.new()
var limbs: Array[Dictionary] = []
static var materials: Dictionary = {}

func add_limb(upper_name: String, lower_name: String, anchor: Vector3, end_name: String) -> Dictionary:
	var upper := Node3D.new()
	var lower := Node3D.new()
	add_child(upper)
	upper.add_child(lower)
	lower.position.y = -6 * PIXEL
	var chain := {
		"upper": upper, "lower": lower, "first": rig.find_bone(upper_name),
		"middle": rig.find_bone(lower_name), "anchor": anchor * PIXEL,
		"end": rig.find_bone(end_name),
	}
	limbs.append(chain)
	return chain

func _process(_delta: float) -> void:
	pose()

func pose() -> void:
	var hip_motion := rig.get_bone_global_pose(pelvis).origin - rig.get_bone_global_rest(pelvis).origin
	var hip := Vector3(0, 12 * PIXEL, 0) + hip_motion
	var chopping := animation.current_animation == &"TreeChopping"
	if chopping: hip.y = 0.70 + clampf(hip_motion.y * 0.12, -0.025, 0.02)
	var hip_basis := turn(pelvis)
	var original_body := turn(spine)
	var body_basis := upper_body_pose(original_body)
	var body_adjustment := body_basis * original_body.transposed()
	var torso_base := hip + (hip_basis.y - body_basis.y) * 3 * PIXEL
	waist.transform = Transform3D(hip_basis, hip)
	torso.transform = Transform3D(body_basis, torso_base)
	head.transform = Transform3D(upper_body_pose(turn(head_bone)), torso_base + body_basis * Vector3(0, 12 * PIXEL, 0))
	for limb in limbs:
		var is_leg := limb.has("boot")
		var first: Vector3 = rig.get_bone_global_pose(limb.first).origin
		var middle: Vector3 = rig.get_bone_global_pose(limb.middle).origin
		var endpoint: Vector3 = rig.get_bone_global_pose(limb.end).origin
		var upper_basis := segment_basis(middle - first, turn(limb.first).z)
		var lower_basis := segment_basis(endpoint - middle, turn(limb.middle).z)
		if not is_leg:
			upper_basis = body_adjustment * upper_basis
			lower_basis = body_adjustment * lower_basis
		var anchor: Vector3 = (waist.transform if is_leg else torso.transform) * limb.anchor
		if chopping and is_leg:
			plant_chopping_leg(limb, anchor)
			update_limb_skin(limb, limb.boot, 10.25)
			continue
		limb.upper.transform = Transform3D(upper_basis, anchor)
		limb.lower.transform = Transform3D(upper_basis.inverse() * lower_basis, Vector3.DOWN * 6 * PIXEL)
		if is_leg:
			var foot_basis := lower_basis.slerp(turn(limb.end), 0.60)
			limb.boot.transform = Transform3D(lower_basis.inverse() * foot_basis, Vector3.DOWN * 4.25 * PIXEL)
			update_limb_skin(limb, limb.boot, 10.25)
		else:
			var finger: Vector3 = rig.get_bone_global_pose(limb.finger).origin
			var hand_basis := body_adjustment * segment_basis(finger - endpoint, turn(limb.end).z)
			limb.wrist.transform = Transform3D(lower_basis.inverse() * lower_basis.slerp(hand_basis, 0.72), Vector3.DOWN * 3.9 * PIXEL)
			update_limb_skin(limb, limb.wrist, 9.9)
	pose_updated.emit()

func palm(left: bool) -> Transform3D:
	var wrist: Node3D = limbs[2 if left else 0].wrist
	return wrist.global_transform.translated_local(Vector3.DOWN * 1.15 * PIXEL)

func upper_body_pose(basis: Basis) -> Basis:
	return basis

func plant_chopping_leg(limb: Dictionary, hip: Vector3) -> void:
	var side := signf(limb.anchor.x)
	var boot_center := Vector3(side * 2.55, 1.75, side * 1.25) * PIXEL
	var line := boot_center - hip
	var direction := line.normalized()
	var bend := (Vector3.BACK - direction * direction.z).normalized()
	var length := 6.0 * PIXEL
	var knee := (hip + boot_center) * 0.5 + bend * sqrt(maxf(0.0, length * length - line.length_squared() * 0.25))
	var thigh_basis := segment_basis(knee - hip, Vector3.BACK)
	var calf_basis := segment_basis(boot_center - knee, Vector3.BACK)
	limb.upper.transform = Transform3D(thigh_basis, hip)
	limb.lower.transform = limb.upper.transform.affine_inverse() * Transform3D(calf_basis, knee)
	var shin: Transform3D = limb.upper.transform * limb.lower.transform
	limb.boot.transform = shin.affine_inverse() * Transform3D(Basis.IDENTITY, boot_center)

func build_limb_mesh(limb: Dictionary, bands: Array) -> void:
	var first_bone := limb_rig.get_bone_count()
	for i in range(3):
		limb_rig.add_bone("Limb_%s" % (first_bone + i))
	limb["skin_bones"] = PackedInt32Array([first_bone, first_bone + 1, first_bone + 2, 0])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[float] = [0.0, 2.0, 3.3, 4.15, 4.95, 5.65, 6.0, 6.6, 7.35, 8.2, 8.5, 9.3, 9.9, 10.6, 11.3, 12.0]
	var band := 0
	var corners := [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for row in range(rings.size() - 1):
		while rings[row] >= float(bands[band][0]): band += 1
		for side in range(4):
			var normal: Vector2 = (RING[side] + RING[(side + 1) % 4]).normalized()
			for corner: Vector2i in corners:
				limb_vertex(surface, limb.skin_bones, rings[row + corner.y], RING[(side + corner.x) % 4], Vector3(normal.x, 0, normal.y), bands[band])
	for cap: int in [0, 1]:
		var end := cap == 1
		var cap_order := [0, 1, 2, 0, 2, 3] if not end else [0, 2, 1, 0, 3, 2]
		for corner: int in cap_order:
			limb_vertex(surface, limb.skin_bones, 12.0 if end else 0.0, RING[corner], Vector3.DOWN if end else Vector3.UP, bands[-1 if end else 0])
	surface.index()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = limb_material
	mesh.skin = limb_rig.create_skin_from_rest_transforms()
	mesh.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 5, 4))
	add_child(mesh)
	mesh.skeleton = mesh.get_path_to(limb_rig)

func limb_vertex(surface: SurfaceTool, bones: PackedInt32Array, distance: float, corner: Vector2, normal: Vector3, band: Array) -> void:
	var middle := smoothstep(3.3, 8.5, distance)
	var tip := smoothstep(8.2, 11.3, distance)
	surface.set_bones(bones)
	surface.set_weights(PackedFloat32Array([1.0 - middle, middle * (1.0 - tip), middle * tip, 0.0]))
	surface.set_uv(Vector2(LIMB_LAYERS.find(band[2]), 0))
	surface.set_color(band[1])
	surface.set_normal(normal)
	surface.add_vertex(Vector3(corner.x, -distance, corner.y) * PIXEL)

func update_limb_skin(limb: Dictionary, tip: Node3D, tip_offset: float) -> void:
	var upper: Transform3D = limb.upper.transform
	var lower: Transform3D = upper * limb.lower.transform
	var frames := [
		upper,
		lower.translated_local(Vector3.UP * 6 * PIXEL),
		(lower * tip.transform).translated_local(Vector3.UP * tip_offset * PIXEL),
	]
	for i in range(3):
		var frame: Transform3D = frames[i]
		var bone: int = limb.skin_bones[i]
		limb_rig.set_bone_pose_position(bone, frame.origin)
		limb_rig.set_bone_pose_rotation(bone, frame.basis.get_rotation_quaternion())

func turn(bone: int) -> Basis:
	return (rig.get_bone_global_pose(bone).basis * rig.get_bone_global_rest(bone).basis.inverse()).orthonormalized()

func segment_basis(direction: Vector3, forward: Vector3) -> Basis:
	var up := -direction.normalized()
	var right := up.cross(forward).normalized()
	if right.is_zero_approx(): right = up.cross(Vector3.RIGHT).normalized()
	return Basis(right, up, right.cross(up))

func block(parent: Node3D, center: Vector3, dimensions: Vector3, color: Color, layer: String) -> MeshInstance3D:
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.95
		materials[color] = material
	var mesh := BoxMesh.new()
	mesh.size = dimensions * PIXEL
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = materials[color]
	part.position = center * PIXEL
	part.set_meta("wardrobe_layer", layer)
	parent.add_child(part)
	return part
