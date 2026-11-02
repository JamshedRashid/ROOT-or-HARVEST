extends "res://Tests/delivery_integration.gd"
const Styles=preload("res://Scripts/Economy/building_styles.gd")
func run() -> void:
 main=load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path="user://wind-pump-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
 root.add_child(main)
 await process_frame
 var options: Dictionary=main.get_node("SoloServices").worker_levels
 options["pump_style"]=1
 var data: BuildingData=main.get_node("SaveManager").get_building_data("wind_pump")
 var visual: Node3D=data.visual_scene.instantiate()
 main.add_child(visual)
 await create_timer(0.1).timeout
 var helper: Node
 for node: Node in visual.find_children("*","Node3D",true,false):
  if node.get_script()!=null and node.get_script().resource_path.ends_with("building_style_visual.gd"):helper=node
 check(helper!=null and helper.kind=="pump" and helper.imported_rotors.size()==1,"Tower is a pump design with its own rotating blades")
 var before: Basis=helper.imported_rotors[0].basis
 await create_timer(0.1).timeout
 check(not before.is_equal_approx(helper.imported_rotors[0].basis),"Actual pump blades rotate")
 main.get_node("Inventory").money=10000
 var balance: int=main.get_node("Inventory").money
 Styles.purchase(main,"pump",0)
 await create_timer(0.1).timeout
 check(helper.original.visible and not helper.variants[1].visible,"Original water pump can be selected")
 Styles.purchase(main,"pump",1)
 var paid: int=main.get_node("Inventory").money
 Styles.purchase(main,"pump",0)
 Styles.purchase(main,"pump",1)
 check(main.get_node("Inventory").money==paid and paid==balance-1000,"Pump design bought once and switched free")
 var legacy: Dictionary={"windmill_style":2,"windmill_quaternius_owned":1}
 Styles.migrate(legacy)
 check(int(legacy.get("pump_quaternius_owned",0))==1 and int(legacy.get("pump_style",0))==1 and int(legacy.windmill_style)==0,"Earlier tower ownership migrates to pump without another purchase")
 check(Styles.variants_for("windmill")==[0,1] and Styles.variants_for("pump")==[0,1],"Windmill and pump each have a separate two-design group")
 check(data.recipes.size()==1 and data.recipes[0].outputs.has("irrigation_water") and data.proximity_profile!=null,"Pump irrigation and coverage retained")
 check(main.get_node("SaveManager").save_game() and main.get_node("SaveManager").load_game(),"Pump selection saves and loads")
 check(int(main.get_node("SoloServices").worker_levels.get("pump_style",0))==1,"Saved pump design survives reload")
 print("WIND PUMP MODEL FAILURES: ",failures)
 quit(1 if failures else 0)
