extends SceneTree
func _initialize() -> void:run.call_deferred()
func run() -> void:
 root.size=Vector2i(960,440)
 var background:=ColorRect.new()
 background.color=Color("d9e2cc")
 background.size=Vector2(960,440)
 root.add_child(background)
 var heading:=Label.new()
 heading.text="PIGEON — WALK & PECK"
 heading.position=Vector2(245,24)
 heading.add_theme_font_size_override("font_size",30)
 heading.add_theme_color_override("font_color",Color("27432c"))
 root.add_child(heading)
 var birds: Array[Sprite2D]=[]
 for i in range(2):
  var sprite:=Sprite2D.new()
  sprite.texture=load("res://Assets/Models/Pigeon/pigeon_walking.png" if i==0 else "res://Assets/Models/Pigeon/pigeon_pecking.png")
  sprite.hframes=24 if i==0 else 6
  sprite.position=Vector2(270+i*420,225)
  sprite.scale=Vector2.ONE*7
  sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  root.add_child(sprite)
  birds.append(sprite)
  var caption:=Label.new()
  caption.text="WALKING" if i==0 else "PECKING"
  caption.position=Vector2(210+i*420,335)
  caption.add_theme_font_size_override("font_size",24)
  caption.add_theme_color_override("font_color",Color("27432c"))
  root.add_child(caption)
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Docs/PigeonPreview"))
 for frame in range(24):
  birds[0].frame=frame%6
  birds[1].frame=frame%6
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://Docs/PigeonPreview/frame-%02d.png"%frame)
 quit()
