extends StorageBuilding
func _ready() -> void:
 for child in get_children():
  remove_child(child)
  child.queue_free()
 var body := MeshInstance3D.new()
 var mesh := CylinderMesh.new()
 mesh.top_radius = 1.05
 mesh.bottom_radius = 1.05
 mesh.height = 3.6
 mesh.radial_segments = 16
 var material := StandardMaterial3D.new()
 material.albedo_color = Color("176b4b")
 mesh.material = material
 body.mesh = mesh
 body.position.y = 0.3
 add_child(body)
 for y: float in [-0.7, 0.4, 1.5]:
  var ring := MeshInstance3D.new()
  var rim := CylinderMesh.new()
  rim.top_radius = 1.08
  rim.bottom_radius = 1.08
  rim.height = 0.09
  rim.radial_segments = 16
  var red := StandardMaterial3D.new()
  red.albedo_color = Color("c64842")
  rim.material = red
  ring.mesh = rim
  ring.position.y = y
  add_child(ring)
 var roof := MeshInstance3D.new()
 var cap := CylinderMesh.new()
 cap.top_radius = 0.15
 cap.bottom_radius = 1.2
 cap.height = 0.8
 cap.radial_segments = 16
 var cream := StandardMaterial3D.new()
 cream.albedo_color = Color("eee5c8")
 cap.material = cream
 roof.mesh = cap
 roof.position.y = 2.5
 add_child(roof)
 FarmVisuals.box(self, Vector3(0, -0.75, 1.08), Vector3(0.75, 1.5, 0.12), Color("433e30"))
 FarmVisuals.box(self, Vector3(0, 0.05, 1.18), Vector3(1.1, 0.1, 0.6), Color("c64842"))
 FarmVisuals.box(self, Vector3(0, -1.5, 1.4), Vector3(0.95, 0.12, 0.8), Color("ba9758"))
 make_storage_label()
