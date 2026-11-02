extends "res://Tests/delivery_integration.gd"
func run() -> void:
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://wind-pump-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
 root.add_child(main)
 await process_frame
 var data: BuildingData=main.get_node("SaveManager").get_building_data("wind_pump")
 var visual: Node3D=data.visual_scene.instantiate()
 main.add_child(visual)
 check(visual.rotor!=null,"Wind pump uses the pictured model with separate blades")
 var before: Basis=visual.rotor.basis
 await create_timer(0.1).timeout
 check(not before.is_equal_approx(visual.rotor.basis),"Actual wind-pump blades rotate")
 check(data.recipes.size()==1 and data.recipes[0].outputs.has("irrigation_water") and data.proximity_profile!=null,"Existing irrigation recipe and coverage retained")
 print("WIND PUMP MODEL FAILURES: ",failures)
 quit(1 if failures else 0)
