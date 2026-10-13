extends "res://Scripts/Buildings/cafe_visual.gd"
func _ready() -> void:
 super._ready()
 for child in get_children():
  if child is Label3D:
   child.text="ROOTS SWEETS" if child.text=="ROOTS CAFÉ" else "মিষ্টি ঘর"
  if child is MeshInstance3D and child.mesh is ArrayMesh:
   for i in range(child.mesh.get_surface_count()):
    var original := child.mesh.surface_get_material(i) as StandardMaterial3D
    if original == null: continue
    var m := original.duplicate() as StandardMaterial3D
    if m.albedo_color.is_equal_approx(Color("426c5b")): m.albedo_color=Color("a74754")
    if m.albedo_color.is_equal_approx(Color("355f55")): m.albedo_color=Color("734254")
    child.set_surface_override_material(i,m)
 # Decorative handmade sweet jars in the front window.
 for x: float in [0.0,0.55,1.1,1.65]:
  round_piece(Vector3(x,1.3,1.76),0.16,0.32,"efc999")
  round_piece(Vector3(x,1.5,1.76),0.18,0.06,"af6372")
 var emblem := load("res://Scenes/Buildings/candy_canes_product.tscn").instantiate() as Node3D
 emblem.position=Vector3(-1.8,2.1,1.85)
 emblem.scale=Vector3.ONE*0.45
 add_child(emblem)
