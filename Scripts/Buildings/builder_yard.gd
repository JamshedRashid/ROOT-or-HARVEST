extends Building
class_name BuilderYard
func _ready() -> void:
 FarmVisuals.hut(self, Vector3(0, 0, -1.7), 2.4, Color("d9bc87"), Color("527d77"))
 var workshop := Node3D.new()
 workshop.position.z = 1.2
 add_child(workshop)
 for x: float in [-1.5, 1.5]:
  for z: float in [-1.3, 1.3]:
   FarmVisuals.box(workshop, Vector3(x, 0.2, z), Vector3(0.5, 0.4, 0.5), Color("a36b50"))
   FarmVisuals.box(workshop, Vector3(x, 1.7, z), Vector3(0.13, 3, 0.13), Color("907c46"))
 for side: float in [-1, 1]:
  var roof := FarmVisuals.box(workshop, Vector3(0, 3.1, side * 0.8), Vector3(4, 0.15, 2), Color("aaa36c"))
  roof.rotation.x = side * 0.3
 for z: float in [-0.8, 0.8]:
  FarmVisuals.box(workshop, Vector3(0, 0.5, z), Vector3(0.15, 1, 0.15), Color("6c5139"))
 FarmVisuals.box(workshop, Vector3(0, 1.05, 0), Vector3(2.5, 0.2, 2), Color("9e7b4e"))
 for i: int in range(4):
  FarmVisuals.box(workshop, Vector3(-1.2, 0.3 + i * 0.23, -1.2), Vector3(0.25, 0.2, 2.3), Color("b4925f"))
 var saw := FarmVisuals.box(workshop, Vector3(0.5, 1.25, 0), Vector3(0.9, 0.04, 0.35), Color("a3b8b7"))
 saw.rotation.y = 0.3
