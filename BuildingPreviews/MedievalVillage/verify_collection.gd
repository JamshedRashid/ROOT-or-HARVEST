extends SceneTree

func _initialize() -> void: run.call_deferred()

func meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D and node.mesh != null else 0
	for child: Node in node.get_children(): count += meshes(child)
	return count

func run() -> void:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://collection.json"))
	assert(entries.size() == 35)
	for entry: Dictionary in entries:
		var model: Node3D = load("res://"+str(entry.scene)).instantiate()
		assert(meshes(model) > 0,"Missing visual model")
		assert(model.get_meta("preview_only",false))
		assert(model.get_meta("proposed_building_type","") == entry.purpose)
		assert(FileAccess.file_exists("res://Renders/%02d_%s.png" % [int(entry.number),str(entry.id)]))
		model.free()
	assert(FileAccess.file_exists("res://.gdignore"))
	print("STANDALONE COLLECTION CHECK: 35 scenes, visible meshes, purpose metadata, rendered previews and parent isolation verified")
	quit()
