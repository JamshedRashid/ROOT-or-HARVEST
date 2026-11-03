extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(1000,800)
 var world: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 world.get_node("SaveManager").authoritative=false
 root.add_child(world)
 await create_timer(0.4).timeout
 var ui: VillageUI=world.get_node("UI")
 ui.category="Flock"
 ui.open_menu("shop")
 await create_timer(0.2).timeout
 for node: Node in ui.grid.find_children("*","VBoxContainer",true,false):
  if node.get_script()!=null and node.get_script().resource_path.ends_with("yard_flock_shop.gd") and node.operation=="pigeon":
   var panel:=node.get_parent().get_parent()
   var ancestor: Node=panel.get_parent()
   while ancestor!=null and not ancestor is ScrollContainer:ancestor=ancestor.get_parent()
   if ancestor is ScrollContainer:ancestor.ensure_control_visible(panel)
   break
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://Docs/store-flock-compact.png")
 quit()
