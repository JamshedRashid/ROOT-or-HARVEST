extends RefCounted
class_name CropVisuals

static func build(stages: Array[Node3D], profile: CropVisualProfile) -> void:
	for index: int in range(stages.size()):
		var stage := stages[index]
		stage.position = profile.stage_offset
		for child: Node in stage.get_children():
			stage.remove_child(child)
			child.queue_free()
		if profile.stage_scenes.size() == stages.size():
			stage.add_child(profile.stage_scenes[index].instantiate())
			continue
		if profile.plant_kind != "field":
			build_plant(stage, index, profile.plant_kind)
			continue
		if profile.brine_field:
			FarmVisuals.box(stage, Vector3(0, -0.08, 0), Vector3(3.3, 0.14, 3.3), Color("e4cc76"))
			FarmVisuals.box(stage, Vector3(0, 0.015, 0), Vector3(2.9, 0.06, 2.9), Color("e9eddb"))
			FarmVisuals.box(stage, Vector3(0, 0.055, 0), Vector3(2.65, 0.04, 2.65), Color("86c9d3"))
			for crystal: int in range(index * 3):
				var x := -0.9 + (crystal % 3) * 0.85
				var z := -0.9 + (crystal / 3) * 0.75
				FarmVisuals.box(stage, Vector3(x, 0.1, z), Vector3(0.45 + (crystal % 2) * 0.15, 0.07, 0.4), Color("f5f3df"))
			continue
		FarmVisuals.box(stage, Vector3(0, -0.12, 0), Vector3(3.3, 0.16, 3.3), Color("73964b"))
		FarmVisuals.box(stage, Vector3(0, -0.04, 0), Vector3(2.9, 0.12, 2.9), profile.soil_color)
		for furrow: int in range(4):
			FarmVisuals.box(stage, Vector3(-1.05 + furrow * 0.7, 0.025, 0), Vector3(0.4, 0.09, 2.85), profile.soil_color.lightened(0.12))
		for x: int in range(4):
			for z: int in range(4):
				var height := 0.15 + index * profile.height_per_stage
				var location := Vector3(-1.05 + x * 0.7, height / 2, -1.05 + z * 0.7)
				FarmVisuals.box(stage, location, Vector3(0.08, height, 0.08), profile.stem_color if index < 3 else profile.mature_stem_color)
				if index > 0:
					FarmVisuals.box(stage, location + Vector3(0.12, height * 0.15, 0), Vector3(0.3, 0.04, 0.1), profile.leaf_color)
				if index > 1 and profile.show_fruit:
					FarmVisuals.box(stage, location + Vector3(0, height * 0.45, 0), profile.fruit_size, profile.fruit_color if index == 3 else Color("8aab58"))
				elif profile.tall_stalk:
					for y: int in range(index + 1):
						FarmVisuals.box(stage, Vector3(location.x, 0.15 + y * 0.45, location.z), Vector3(0.13, 0.035, 0.13), Color("b0bb6b"))

static func build_plant(stage: Node3D, index: int, kind: String) -> void:
	FarmVisuals.box(stage, Vector3(0, -0.12, 0), Vector3(3.3, 0.16, 3.3), Color("73964b"))
	FarmVisuals.box(stage, Vector3(0, -0.04, 0), Vector3(2.9, 0.12, 2.9), Color("73543a"))
	if kind == "bamboo":
		for stalk: int in range(7):
			var x := -0.9 + (stalk % 3) * 0.9
			var z := -0.9 + (stalk / 3) * 0.9
			var height := 0.35 + index * 0.7
			FarmVisuals.box(stage, Vector3(x, height / 2, z), Vector3(0.12, height, 0.12), Color("667b3c"))
			for y: int in range(index + 1):
				FarmVisuals.box(stage, Vector3(x, 0.25 + y * 0.65, z), Vector3(0.17, 0.04, 0.17), Color("bac471"))
			if index > 0:
				FarmVisuals.box(stage, Vector3(x, height * 0.8, z), Vector3(0.65, 0.09, 0.4), Color("4c7743"))
		return
	if kind == "lemon":
		# Keep the trunk and canopy after picking; only the fruit ripens again.
		FarmVisuals.box(stage, Vector3(0, 0.95, 0), Vector3(0.28, 1.9, 0.28), Color("795437"))
		for side: float in [-1.0, 1.0]:
			var branch := FarmVisuals.box(stage, Vector3(side * 0.35, 1.6, 0), Vector3(0.16, 1, 0.16), Color("795437"))
			branch.rotation.z = side * -0.65
		for at: Vector3 in [Vector3(-0.6, 2, 0), Vector3(0.6, 2, 0), Vector3(0, 2.55, 0), Vector3(0, 2.05, -0.55), Vector3(0, 2.05, 0.55)]:
			FarmVisuals.box(stage, at, Vector3(1.15, 0.95, 1.1), Color("448647"))
		if index > 0:
			for at: Vector3 in [Vector3(-0.7, 2.05, 0.6), Vector3(0.65, 1.8, 0.6), Vector3(0, 2.65, 0.58), Vector3(0.7, 2.15, -0.6)]:
				FarmVisuals.box(stage, at, Vector3(0.23, 0.3, 0.22), Color("ebcd42") if index == 3 else Color("8bad4e"))
		return
	for x: int in range(3):
		for z: int in range(3):
			var at := Vector3(-0.9 + x * 0.9, 0, -0.9 + z * 0.9)
			if kind == "tea":
				var height := 0.3 + index * 0.15
				FarmVisuals.box(stage, at + Vector3(0, height / 2, 0), Vector3(0.1, height, 0.1), Color("795437"))
				FarmVisuals.box(stage, at + Vector3(0, height, 0), Vector3(0.55 + index * 0.06, 0.3, 0.6), Color("3d7443"))
				if index == 3:
					FarmVisuals.box(stage, at + Vector3(0.1, height + 0.18, 0.1), Vector3(0.23, 0.08, 0.2), Color("a9c869"))
			else:
				for side: float in [-1.0, 0.0, 1.0]:
					var height := 0.25 + index * 0.22
					var leaf := FarmVisuals.box(stage, at + Vector3(side * 0.12, height / 2, 0), Vector3(0.11, height, 0.045), Color("62914e"))
					leaf.rotation.z = side * -0.3
				if index == 3:
					FarmVisuals.box(stage, at + Vector3(0, 0.08, 0.18), Vector3(0.36, 0.14, 0.2), Color("cba575"))
