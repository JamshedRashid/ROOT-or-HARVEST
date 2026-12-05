extends "res://Assets/ProfessionCharacters/village_avatar_rig.gd"

static var bevel_meshes: Dictionary = {}

const BD_SKIN := Color("c7824d")
const NORSE_SKIN := Color("e5ad7c")
const BD_SHIRTS := [Color("686a30"), Color("a13d2d"), Color("3e7288")]
const NORSE_SHIRTS := [Color("b69460"), Color("955447"), Color("b67a32")]
const BLACK_HAIR := Color("302320")
const CLOTH_BROWN := Color("6d4930")
const STRAW := Color("c9923c")
const GOLD := Color("ce9c51")

func upper_body_pose(basis: Basis) -> Basis:
	if animation.assigned_animation not in [&"Crouch_Idle", &"Crouch_Fwd"]:
		return basis
	var sideways := Vector3(basis.x.x, 0.0, basis.x.z).normalized()
	var pitch_up := (basis.y - sideways * basis.y.dot(sideways)).normalized()
	var lean := pitch_up.signed_angle_to(Vector3.UP, sideways)
	return basis.rotated(sideways, clampf(lean * 0.38, -0.34, 0.34))

func fit(skeleton: Skeleton3D, role: int, bangladesh: bool) -> void:
	rig = skeleton
	animation = get_parent().find_children("*", "AnimationPlayer", true, false)[0]
	pelvis = rig.find_bone("pelvis")
	spine = rig.find_bone("spine_03")
	head_bone = rig.find_bone("Head")
	for piece in [torso, waist, head, limb_rig]: add_child(piece)
	limb_material.vertex_color_use_as_albedo = true
	limb_material.vertex_color_is_srgb = true
	limb_material.roughness = 0.95
	var skin_color := BD_SKIN if bangladesh else NORSE_SKIN
	var shirt: Color = (BD_SHIRTS if bangladesh else NORSE_SHIRTS)[role]
	var pants := Color("774b33") if role == 2 and bangladesh else Color("4b4037")
	make_head(role, bangladesh, skin_color)
	chamfer(torso, Vector3(0, 7.5, 0), Vector3(8.0, 9.3, 4.7), shirt, 0.43)
	chamfer(waist, Vector3(0, 1.5, 0), Vector3(8, 3.5, 4.7), shirt, 0.3)
	if bangladesh:
		bangladesh_clothes(role, shirt)
	else:
		norse_clothes(role, shirt)
	for side: float in [-1.0, 1.0]:
		var suffix := "r" if side < 0.0 else "l"
		var arm := add_limb("upperarm_" + suffix, "lowerarm_" + suffix, Vector3(side * 5.75, 11.8, 0), "hand_" + suffix)
		arm["finger"] = rig.find_bone("middle_01_" + suffix)
		var wrist := Node3D.new()
		arm.lower.add_child(wrist)
		arm["wrist"] = wrist
		var sleeve := shirt.lightened(0.13)
		var bands := [[4.95, shirt, "Shirt"], [6.0, sleeve, "Shirt"], [12.0, skin_color, "Body"]]
		if not bangladesh and role == 2:
			bands = [[3.3, Color("9d7043"), "Outer layer"], [4.15, CLOTH_BROWN, "Outer layer"], [9.9, Color("4f4740"), "Shirt"], [12.0, skin_color, "Body"]]
		elif not bangladesh and role == 1:
			bands = [[4.95, shirt, "Shirt"], [5.65, Color("c6a06c"), "Shirt"], [7.35, shirt.darkened(0.12), "Shirt"], [12.0, skin_color, "Body"]]
		build_limb_mesh(arm, bands)
		var leg := add_limb("thigh_" + suffix, "calf_" + suffix, Vector3(side * 2, 0, 0), "foot_" + suffix)
		var boot := Node3D.new()
		leg.lower.add_child(boot)
		leg["boot"] = boot
		if bangladesh:
			var cutoff := 7.35 if role == 2 else 4.15
			var sandal := Color("544039") if role == 1 else Color("805135")
			build_limb_mesh(leg, [[cutoff, pants, "Trousers"], [9.9, skin_color, "Body"], [10.6, sandal, "Boots"], [11.3, skin_color, "Body"], [12.0, sandal.darkened(0.23), "Boots"]])
			if role == 1:
				chamfer(boot, Vector3(0, -0.7, 0.7), Vector3(4.1, 1.8, 5.2), sandal, 0.34)
			else:
				chamfer(boot, Vector3(0, -1.55, 0.9), Vector3(4.14, 0.62, 5.38), sandal, 0.16)
		else:
			build_limb_mesh(leg, [[7.35, pants, "Trousers"], [8.2, Color("b59367"), "Boots"], [9.3, BOOTS, "Boots"], [9.9, Color("b59367"), "Boots"], [12.0, BOOTS, "Boots"]])
			chamfer(boot, Vector3(0, -1.0, 0.65), Vector3(4.2, 1.5, 5.2), BOOTS, 0.30)
	pose()

func make_head(role: int, bangladesh: bool, skin_color: Color) -> void:
	var hair_color := BLACK_HAIR if bangladesh else Color("b57c35") if role != 0 else Color("66412c")
	chamfer(head, Vector3(0, 4, 0), Vector3(8.05, 8.1, 7.15), skin_color, 0.70)
	chamfer(head, Vector3(0, 7.65, -0.37), Vector3(8.6, 2.2, 7.35), hair_color, 0.60)
	chamfer(head, Vector3(0, 5.1, -3.0), Vector3(8.45, 4.5, 1.9), hair_color, 0.55)
	for side: float in [-1.0, 1.0]:
		chamfer(head, Vector3(side * 4.12, 3.6, -0.22), Vector3(1.05, 1.75, 1.35), skin_color.darkened(0.06), 0.22)
		block(head, Vector3(side * 1.63, 4.02, 3.60), Vector3(0.66, 1.18, 0.16), EYES, "Body")
		var brow := chamfer(head, Vector3(side * 1.63, 5.12, 3.62), Vector3(1.43, 0.33, 0.24), hair_color, 0.09)
		brow.rotation.z = side * 0.10
	chamfer(head, Vector3(0, 3.38, 3.72), Vector3(0.93, 0.65, 0.52), skin_color.darkened(0.06), 0.14)
	chamfer(head, Vector3(0, 2.28, 3.62), Vector3(1.58, 0.39, 0.18), Color("653529"), 0.1)
	for i in range(4):
		var tuft := chamfer(head, Vector3((i - 1.5) * 1.88, 7.49 - (i % 2) * 0.42, 2.83), Vector3(2.17, 1.75 + (i % 2) * 0.55, 2.25), hair_color.lightened(i * 0.04), 0.27)
		tuft.rotation.z = -0.17 + i * 0.09
	if not bangladesh and role != 1:
		for side: float in [-1.0, 1.0]:
			for i in range(3):
				var lock := chamfer(head, Vector3(side * (3.92 + i * 0.12), 6.85 - i * 1.05, 0.2 + i * 0.27), Vector3(1.75, 1.54, 4.9 - i * 0.68), hair_color.lightened(0.05 * (2 - i)), 0.35)
				lock.rotation.z = side * (0.22 + i * 0.08)
	if role == 1:
		chamfer(head, Vector3(0, 1.13, 3.41), Vector3(4.9, 1.72, 1.02), hair_color, 0.26)
		for side: float in [-1.0, 1.0]:
			chamfer(head, Vector3(side * 2.23, 2.07, 3.35), Vector3(1.05, 1.9, 1.0), hair_color, 0.2)
		if not bangladesh:
			var tail := chamfer(head, Vector3(-1.05, 3.55, -4.02), Vector3(2.6, 3.8, 2.5), hair_color, 0.4)
			tail.rotation.z = -0.32
	elif bangladesh and role == 0:
		chamfer(head, Vector3(0, 2.61, 3.65), Vector3(2.2, 0.47, 0.27), hair_color, 0.15)
	if bangladesh and role == 0:
		round_piece(head, Vector3(0, 8.82, 0.04), 6.35, 6.75, 0.83, STRAW, 12)
		round_piece(head, Vector3(0, 10.14, 0.04), 3.12, 4.32, 2.58, STRAW.lightened(0.12), 12)
		round_piece(head, Vector3(0, 9.24, 0.04), 4.12, 4.40, 0.52, Color("9a642e"), 12)
	elif bangladesh and role == 1:
		var wrap := chamfer(head, Vector3(0, 7.66, 0.12), Vector3(9.02, 2.86, 8.04), Color("dfca9f"), 0.62)
		wrap.rotation.z = -0.14
		var fold := chamfer(head, Vector3(0.0, 7.83, 4.05), Vector3(8.16, 0.49, 0.62), Color("c8ae84"), 0.16)
		fold.rotation.z = 0.17
		var tail := chamfer(head, Vector3(-3.68, 4.95, -2.87), Vector3(1.48, 4.5, 0.63), Color("d9c29a"), 0.13)
		tail.rotation.z = -0.23
	elif bangladesh:
		var pencil := chamfer(head, Vector3(-4.04, 5.63, 1.17), Vector3(0.52, 0.51, 2.8), GOLD, 0.10)
		pencil.rotation.x = -0.27

func bangladesh_clothes(role: int, shirt: Color) -> void:
	for y in [5.1, 7.35, 9.6]:
		chamfer(torso, Vector3(0.12, y, 2.4), Vector3(0.42, 0.45, 0.22), shirt.lightened(0.23), 0.07)
	var pocket := chamfer(torso, Vector3(2.05, 8.25, 2.44), Vector3(2.1, 1.85, 0.28), shirt.darkened(0.12), 0.12)
	pocket.rotation.z = 0.05
	if role < 2:
		var checks := [Color("235b5b"), Color("3c7777"), Color("6b9390")] if role == 0 else [Color("444357"), Color("64647a"), Color("8a889d")]
		wrap_skirt(waist, checks, true)
		var knot := chamfer(waist, Vector3(1.32, -0.35, 2.72), Vector3(2.2, 1.75, 0.72), checks[1], 0.25)
		knot.rotation.z = 0.32
		if role == 0:
			for side: float in [-1.0, 1.0]:
				scarf(torso, side * 2.35, 10.9, 6 if side < 0 else 5, Color("ac392e"), Color("efd0b2"), true)
	else:
		scarf(torso, 2.45, 11.45, 5, Color("cb8d2a"), Color("f3be54"), false)
		make_belt()
		chamfer(waist, Vector3(-2.18, 0.35, 2.70), Vector3(2.75, 2.85, 1.30), Color("a87439"), 0.23)
		chamfer(waist, Vector3(-2.18, 1.35, 3.06), Vector3(2.83, 0.65, 0.75), Color("c3904b"), 0.10)

func norse_clothes(role: int, shirt: Color) -> void:
	wrap_skirt(waist, [shirt, shirt.darkened(0.12), shirt.lightened(0.08)], false)
	make_belt()
	if role == 0:
		mantle(torso, Color("67663b"), Color("4f512d"), 10.7)
		var fold := chamfer(torso, Vector3(-0.3, 9.56, 2.96), Vector3(7.75, 1.18, 0.75), Color("747147"), 0.22)
		fold.rotation.z = 0.28
	elif role == 1:
		for side: float in [-1.0, 1.0]:
			var trim := chamfer(torso, Vector3(side * 0.78, 10.48, 2.51), Vector3(0.47, 3.2, 0.21), Color("c9a171"), 0.09)
			trim.rotation.z = side * 0.23
		for y in [9.75, 10.66]:
			lace(y, Color("c9a171"))
	else:
		mantle(torso, Color("ac8355"), Color("694a34"), 9.2)
		for y in [9.33, 10.35]:
			lace(y, Color("e2c59a"))

func make_belt() -> void:
	chamfer(waist, Vector3(0, 1.22, 0), Vector3(8.35, 1.13, 5.1), CLOTH_BROWN, 0.17)
	chamfer(waist, Vector3(0.18, 1.21, 2.59), Vector3(1.62, 1.24, 0.36), GOLD, 0.11)
	block(waist, Vector3(0.18, 1.21, 2.79), Vector3(0.76, 0.57, 0.11), CLOTH_BROWN, "Belt")
	chamfer(waist, Vector3(1.43, -0.53, 2.54), Vector3(0.73, 2.7, 0.31), CLOTH_BROWN, 0.11)

func scarf(parent: Node3D, x: float, y: float, rows: int, base: Color, accent: Color, checked: bool) -> void:
	chamfer(parent, Vector3(x, y + 0.27, 0.6), Vector3(1.9, 1.10, 4.2), base, 0.22)
	for row in range(rows):
		for column in range(2):
			var color := base
			if checked:
				color = accent if (row + column) % 2 == 0 else base
			elif row >= rows - 2:
				color = accent if row % 2 else base
			block(parent, Vector3(x + (column - 0.5) * 0.91, y - row * 0.96, 2.62), Vector3(0.91, 0.96, 0.32), color, "Outer layer")

func mantle(parent: Node3D, cloth: Color, edge: Color, height: float) -> void:
	var rings := [Vector3(2.35, 12.27, 2.05), Vector3(5.12, 11.57, 3.01), Vector3(6.40, height + 0.40, 3.45), Vector3(6.30, height, 3.42)]
	fabric(parent, rings, [cloth, cloth, edge], false, 0.42)

func wrap_skirt(parent: Node3D, colors: Array, checks: bool) -> void:
	var rings := []
	for row in range(6):
		var t := float(row) / 5.0
		var width := lerpf(4.37, 5.95 if checks else 5.65, t)
		var length := 5.0 if checks else 4.35
		rings.append(Vector3(width, 0.7 - length * t, lerpf(2.68, 4.05, t)))
	fabric(parent, rings, colors, checks, 0.12 if checks else 0.25)

func fabric(parent: Node3D, rings: Array, palette: Array, checks: bool, opening: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 16
	var corners := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,0), Vector2i(1,1), Vector2i(0,1)]
	for row in range(rings.size() - 1):
		for col in range(columns):
			var index := (row % 2) + (col % 2) if checks else mini(row, palette.size() - 1) if rings.size() == 4 else (col % 4) / 2
			var color: Color = palette[index]
			if not checks: color = color.darkened(0.045 * (col % 3))
			for corner: Vector2i in corners:
				var ring: Vector3 = rings[row + corner.y]
				var gap := opening * (float(row + corner.y) / (rings.size() - 1))
				var angle := lerpf(gap, TAU - gap, float(col + corner.x) / columns)
				var fold := 1.0 + cos(angle * 6.0) * 0.028
				surface.set_color(color)
				surface.add_vertex(Vector3(sin(angle) * ring.x * fold, ring.y, cos(angle) * ring.z * fold) * PIXEL)
	surface.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1
	part.material_override = material
	parent.add_child(part)

func lace(y: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var stitch := chamfer(torso, Vector3(0, y, 2.92), Vector3(2.0, 0.23, 0.24), color, 0.06)
		stitch.rotation.z = side * 0.42

func round_piece(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, color: Color, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top * PIXEL
	mesh.bottom_radius = bottom * PIXEL
	mesh.height = height * PIXEL
	mesh.radial_segments = sides
	mesh.rings = 1
	var part := block(parent, at, Vector3.ONE, color, "Accessories")
	part.mesh = mesh

func chamfer(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, radius: float) -> MeshInstance3D:
	var part := block(parent, at, dimensions, color, "Body")
	var key := Vector4(dimensions.x, dimensions.y, dimensions.z, radius)
	if not bevel_meshes.has(key):
		bevel_meshes[key] = bevel_box(dimensions * PIXEL, minf(radius, dimensions[dimensions.min_axis_index()] * 0.44) * PIXEL)
	part.mesh = bevel_meshes[key]
	return part

func pose_rowing(boat_rig: Node3D, left_elbow: Node3D, right_elbow: Node3D) -> void:
	set_process(false)
	rotation.x = boat_rig.rotation.x
	pose()
	for limb in limbs:
		if not limb.has("wrist"):
			continue
		var elbow_source := right_elbow if limb.anchor.x > 0.0 else left_elbow
		var shoulder: Vector3 = torso.transform * limb.anchor
		var grip := to_local(elbow_source.to_global(Vector3(0, -0.36, 0)))
		var bend_target := to_local(elbow_source.global_position)
		var reach := grip - shoulder
		var axis := reach.normalized()
		var bend := bend_target - shoulder
		bend = (bend - axis * bend.dot(axis)).normalized()
		var half_reach := reach.length() * 0.5
		var height := sqrt(maxf(0.0, pow(5.5 * PIXEL, 2) - half_reach * half_reach))
		var elbow := shoulder + reach * 0.5 + bend * height
		var upper := Transform3D(segment_basis(elbow - shoulder, Vector3.BACK), shoulder)
		var forearm := Transform3D(segment_basis(grip - elbow, Vector3.BACK), elbow)
		limb.upper.transform = upper
		limb.lower.transform = upper.affine_inverse() * forearm
		limb.wrist.position = forearm.affine_inverse() * grip
		update_limb_skin(limb, limb.wrist, 10.25)

static func bevel_box(size: Vector3, radius: float) -> ArrayMesh:
	var half := size * 0.5
	var inset := half - Vector3.ONE * radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var us := [-half[u], -inset[u], inset[u], half[u]]
		var vs := [-half[v], -inset[v], inset[v], half[v]]
		for side in [-1.0, 1.0]:
			for x in range(3):
				for y in range(3):
					for corner: Vector2i in corners:
						var sample := Vector3.ZERO
						sample[axis] = side * half[axis]
						sample[u] = side * float(us[x + corner.x])
						sample[v] = vs[y + corner.y]
						var inner := sample.clamp(-inset, inset)
						var normal := (sample - inner).normalized()
						surface.set_normal(normal)
						surface.add_vertex(inner + normal * radius)
	surface.index()
	return surface.commit()
