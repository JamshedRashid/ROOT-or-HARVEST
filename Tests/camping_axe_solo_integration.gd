extends "res://Tests/delivery_integration.gd"
func run() -> void:
 root.size = Vector2i(1280,800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://long-dock-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var cosmetics=preload("res://Scripts/Economy/axe_cosmetics.gd")
 var money: int=inventory.money
 check(cosmetics.purchase(main,1).contains("equipped") and inventory.money==money-500,"Solo purchase charges 500 and equips camping axe")
 var holder:=Node3D.new()
 main.add_child(holder)
 var avatar:=VoxelFarmer.new()
 avatar.role="woodcutter"
 holder.add_child(avatar)
 avatar.pose("CHOPPING",0.1,0.2,{})
 check(avatar.axe.has_node("CampingWoodcutterAxe"),"Nested Solo worker avatar uses purchased axe")
 check(cosmetics.purchase(main,0).contains("equipped") and inventory.money==money-500,"Solo original axe remains available for free")
 check(cosmetics.purchase(main,1).contains("equipped") and inventory.money==money-500,"Solo owned camping axe can be re-equipped free")
 check(save.save_game() and save.load_game(),"Solo cosmetic choice saves and reloads")
 avatar.pose("IDLE",0,0,{})
 check(avatar.axe.has_node("CampingWoodcutterAxe") and int(main.get_node("SoloServices").worker_levels.get("camping_axe",0))==1,"Solo axe ownership and selected model survive reload")
 ui.category="Tools"
 ui.open_menu("shop")
 await process_frame
 check(ui.grid.get_child_count()==1,"Solo Tools store contains axe-switching card")
 var options: Dictionary=main.get_node("SoloServices").worker_levels
 var old_options: Dictionary=options.duplicate(true)
 var old_money: int=inventory.money
 options.erase("camping_axe")
 options["axe_variant"]=0
 inventory.money=499
 check(cosmetics.purchase(main,1).contains("costs") and inventory.money==499 and not options.has("camping_axe"),"Insufficient funds cannot grant camping axe")
 inventory.money=5000
 var valid_path: String=save.save_path
 save.save_path="user://axe-missing-folder/save.json"
 check(cosmetics.purchase(main,1).contains("returned") and inventory.money==5000 and not options.has("camping_axe"),"Failed save refunds axe price and ownership")
 save.save_path=valid_path
 options.clear();options.merge(old_options)
 inventory.money=old_money
 holder.queue_free()
 print("CAMPING AXE SOLO RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
