extends "res://Tests/friends_save_continue_integration.gd"
func check_panel(panel: Control, width: float, label: String) -> void:
 var rect:=panel.get_global_rect()
 check(rect.position.x>=-1 and rect.end.x<=width+1,label+" stays within viewport")
func run() -> void:
 root.size=Vector2i(1280,800)
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var save: Node=ui.local_server.rooms[code].world.get_node("SaveManager")
 check(ValleyPersonalRules.allowed(save.get_building_data("drinking_well"),"builder") and not ValleyPersonalRules.allowed(save.get_building_data("drinking_well"),"dairy"),"Original well belongs to Builder with all other designs")
 check(not ValleyPersonalRules.allowed(save.get_building_data("cow_barn"),"farmer"),"Farmer cannot buy cow barns")
 check(ValleyPersonalRules.allowed(save.get_building_data("cow_barn"),"dairy"),"Dairy Farmer can buy cow barns")
 check(ValleyPersonalRules.allowed(save.get_building_data("farm_scarecrow"),"farmer") and not ValleyPersonalRules.allowed(save.get_building_data("farm_scarecrow"),"builder"),"Scarecrow is Farmer-only")
 check(ValleyPersonalRules.allowed(save.get_building_data("farm_stool"),"dairy") and not ValleyPersonalRules.allowed(save.get_building_data("farm_stool"),"farmer"),"Milking stool is Dairy-only")
 check(ValleyPersonalRules.allowed(save.get_building_data("fire_torch"),"builder") and not ValleyPersonalRules.allowed(save.get_building_data("fire_torch"),"farmer"),"Construction decorations belong to Builder")
 var person: Dictionary=ui.local_server.rooms[code].players[host.multiplayer.get_unique_id()]
 var wallet:=ValleyPersonalRules.account(ui.local_server.rooms[code].world,str(person.identity))
 wallet.role="farmer"
 var before: int=wallet.money
 var denial: String=preload("res://Scripts/Economy/building_styles.gd").purchase(ui.local_server.rooms[code].world,"well",1,person)
 check(denial.contains("profession") and wallet.money==before,"Host rejects another profession's style purchase without charging")
 for role: String in ["builder","farmer","woodcutter","dairy"]:
  host.select_profession.rpc_id(1,role)
  await create_timer(0.15).timeout
  ui.game_interface.open_menu("Store")
  await create_timer(0.2).timeout
  check_panel(ui.actions_panel,1280,role+" catalog")
  var design_count:=0
  for node: Node in ui.actions_body.find_children("*","VBoxContainer",true,false):
   if node.get_script()!=null and node.get_script().resource_path.ends_with("building_design_card.gd"):design_count+=1
  check(design_count==(8 if role=="builder" else 3 if role=="dairy" else 0),"All visibly includes the profession's new design cards")
  var picker: OptionButton=ui.actions_body.find_children("*","OptionButton",true,false)[0]
  var labels: Array[String]=[]
  for i in range(picker.item_count):labels.append(picker.get_item_text(i))
  check(labels.has("Cow barns")== (role=="dairy"),"Barn management only appears for Dairy")
  check(labels.has("Tools")== (role in ["farmer","woodcutter"]),"Tools category matches profession")
  if role=="builder":
   var selected_card: Node
   var original_card: Node
   for node: Node in ui.actions_body.find_children("*","VBoxContainer",true,false):
    if node.get_script()!=null and node.get_script().resource_path.ends_with("building_design_card.gd") and node.kind=="windmill":
     if node.variant==1:selected_card=node
     if node.variant==0:original_card=node
   selected_card.choose()
   await create_timer(0.2).timeout
   check(not selected_card.place_button.disabled,"Buying a design enables its placement action")
   var paid_balance: int=wallet.money
   original_card.choose()
   await create_timer(0.15).timeout
   check(not original_card.place_button.disabled and wallet.money==paid_balance,"Original blue windmill switches back free")
   selected_card.choose()
   await create_timer(0.15).timeout
   check(not selected_card.place_button.disabled and wallet.money==paid_balance,"Owned rustic windmill switches back free")
   selected_card.place()
   check(ui.world.get_node("BuildingPlacement").placement_mode_active,"Design card starts actual building placement")
   ui.cancel_carry()
   ui.game_interface.open_menu("Store")
   await create_timer(0.15).timeout
   picker=ui.actions_body.find_children("*","OptionButton",true,false)[0]
   labels.clear()
   for index in range(picker.item_count):labels.append(picker.get_item_text(index))
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://Docs/store-builder-fixed.png")
  for category: String in ["Building styles","Cow barns","Tools","Flock"]:
   if not labels.has(category):continue
   picker.select(labels.find(category))
   picker.item_selected.emit(labels.find(category))
   await create_timer(0.15).timeout
   check_panel(ui.actions_panel,1280,role+" "+category)
   if category=="Building styles":
    for node: Node in ui.actions_body.find_children("*","VBoxContainer",true,false):
     if node.get_script()!=null and node.get_script().resource_path.ends_with("building_design_card.gd"):
      check(preload("res://Scripts/Economy/building_styles.gd").role_for(node.kind)==role,"Design cards match role")
      if node.get_parent() is VBoxContainer:node.get_parent().show()
      await create_timer(0.05).timeout
      for button: Button in [node.choose_button,node.place_button]:
       for line: String in button.text.split("\n"):
        var text_width: float=button.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
        check(button.get_combined_minimum_size().x<=button.size.x+1,"Wrapped design action fits its card width")
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://Docs/store-"+role+"-styles-fixed.png")
    if role=="builder":
     var scroll: ScrollContainer=ui.actions_panel.find_children("*","ScrollContainer",true,false)[0]
     for target: String in ["windmill","pump"]:
      for node: Node in ui.actions_body.find_children("*","VBoxContainer",true,false):
       if node.get_script()!=null and node.get_script().resource_path.ends_with("building_design_card.gd") and node.kind==target and node.variant==0:
        scroll.ensure_control_visible(node.get_parent().get_parent())
        await create_timer(0.1).timeout
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://Docs/"+target+"-switch-pair.png")
        break
  ui.game_interface.close_menu()
 for dimensions: Vector2i in [Vector2i(1920,1080),Vector2i(900,600),Vector2i(390,844)]:
  root.size=dimensions
  await process_frame
  ui.game_interface.open_menu("Store")
  await create_timer(0.2).timeout
  check_panel(ui.actions_panel,dimensions.x,"Dairy store "+str(dimensions))
  ui.game_interface.close_menu()
 await stop(host)
 root.size=Vector2i(1280,800)
 var solo: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 solo.get_node("SaveManager").save_path="user://store-layout-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
 root.add_child(solo)
 await process_frame
 var solo_ui: VillageUI=solo.get_node("UI")
 for category: String in ["All","Building styles","Cow barns","Tools","Flock"]:
  solo_ui.category=category
  solo_ui.open_menu("shop")
  await create_timer(0.15).timeout
  check_panel(solo_ui.sheet,1280,"Solo "+category)
  if category=="All":
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://Docs/store-solo-fixed.png")
  check(solo_ui.grid.get_combined_minimum_size().x<=solo_ui.sheet.size.x,"Solo grid minimum fits "+category)
 solo.queue_free()
 await process_frame
 print("STORE PROFESSION LAYOUT FAILURES: ",failures)
 quit(1 if failures else 0)
