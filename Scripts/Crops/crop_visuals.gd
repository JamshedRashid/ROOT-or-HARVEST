extends RefCounted
class_name CropVisuals

static func build(stages: Array[Node3D], profile: CropVisualProfile) -> void:
	for index: int in range(stages.size()):
		var stage := stages[index]
		for child: Node in stage.get_children():
			stage.remove_child(child)
			child.queue_free()
		if profile.stage_scenes.size() == stages.size():
			stage.add_child(profile.stage_scenes[index].instantiate())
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
