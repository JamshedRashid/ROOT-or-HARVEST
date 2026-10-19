extends SceneTree
var failures := 0

func check(ok: bool, message: String) -> void:
 print(("PASS: " if ok else "FAIL: ") + message)
 if not ok: failures += 1

func _initialize() -> void: run.call_deferred()

func run() -> void:
 var tree_script = load("res://Scripts/Crops/tree_farm_visual.gd")
 var crop_script = load("res://Scripts/Crops/specialty_plant_visual.gd")
 for kind: String in ["tree_farm", "oak_tree_farm", "red_oak_tree_farm", "cocoa_tree", "coffee_bush", "peppermint_field"]:
  for stage in range(4):
   var visual: Node3D = tree_script.new() if kind.ends_with("farm") else crop_script.new()
   visual.plant_kind = kind
   visual.ripeness = stage
   root.add_child(visual)
   await process_frame
   var model: MeshInstance3D = visual.get_child(0)
   check(visual.get_child_count() == 1 and model.mesh.get_surface_count() > 0 and model.mesh.get_aabb().size.y > 0.1, "%s stage %d produces a single nonempty cached model" % [kind, stage])
   var cached: Node3D = visual.get_script().new()
   cached.plant_kind = kind
   cached.ripeness = stage
   root.add_child(cached)
   check(cached.get_child(0).mesh == model.mesh, "repeat instantiation shares cached geometry")
   await process_frame
   visual.free()
   cached.free()
 print("FRIENDS PROCEDURAL MESH RESULT: %d failures" % failures)
 quit(1 if failures else 0)
