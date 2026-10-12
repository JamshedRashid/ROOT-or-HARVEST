extends Node3D
func _ready() -> void:
 FarmVisuals.box(self, Vector3(0, 0.1, 0), Vector3(5.8, 0.2, 5.2), Color("9b8156"))
 for x: float in [-2.5, 2.5]:
  for z: float in [-2, 1.7]:
   FarmVisuals.box(self, Vector3(x, 1.5, z), Vector3(0.16, 3, 0.16), Color("8b9852"))
   for y: float in [0.6, 1.2, 1.8, 2.4]:
    FarmVisuals.box(self, Vector3(x, y, z), Vector3(0.2, 0.05, 0.2), Color("c5bd80"))
 FarmVisuals.box(self, Vector3(0, 1.15, -2), Vector3(5, 2.3, 0.12), Color("9d8153"))
 for x: float in [-2.0, -1.5, -1.0, -0.5, 0, 0.5, 1.0, 1.5, 2.0]:
  FarmVisuals.box(self, Vector3(x, 1.15, -1.9), Vector3(0.04, 2.3, 0.05), Color("c5b67b"))
 var roof := FarmVisuals.box(self, Vector3(0, 3.15, 0), Vector3(6.2, 0.14, 5.0), Color("557966"))
 roof.rotation.x = -0.12
 FarmVisuals.box(self, Vector3(0, 1.05, 1.25), Vector3(5, 0.18, 0.9), Color("805b3c"))
 FarmVisuals.box(self, Vector3(0, 0.55, 1.25), Vector3(4.9, 0.9, 0.1), Color("a38658"))
 FarmVisuals.box(self, Vector3(-1.4, 1.5, 1.25), Vector3(0.65, 0.7, 0.65), Color("a8b6a7"))
 FarmVisuals.box(self, Vector3(-1.4, 1.9, 1.25), Vector3(0.75, 0.12, 0.75), Color("465750"))
 FarmVisuals.box(self, Vector3(-0.95, 1.6, 1.25), Vector3(0.3, 0.15, 0.18), Color("a8b6a7"))
 for x: float in [0.1, 0.55, 1.0, 1.45]:
  FarmVisuals.box(self, Vector3(x, 1.26, 1.25), Vector3(0.24, 0.28, 0.24), Color("e6dbc0"))
 FarmVisuals.box(self, Vector3(0.8, 0.5, 2.5), Vector3(2.7, 0.14, 0.5), Color("8b6542"))
 for x: float in [-0.2, 1.8]:
  FarmVisuals.box(self, Vector3(x, 0.25, 2.5), Vector3(0.12, 0.5, 0.35), Color("8b6542"))
 var sign := Label3D.new()
 sign.text = "চা • TEA"
 sign.position = Vector3(0, 2.65, 1.82)
 sign.font_size = 64
 sign.pixel_size = 0.012
 sign.modulate = Color("f4dfaa")
 add_child(sign)
