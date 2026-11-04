extends Control
class_name HarvestMenuPresentation

const DISPLAY_FONT = preload("res://Assets/Fonts/FriendsValley/PressStart2P-Regular.ttf")
var content: BoxContainer
var scroll: ScrollContainer
var brand: VBoxContainer
var actions: VBoxContainer
var emblem: TextureRect
var new_game_button: Button
var continue_button: Button
var friends_button: Button
var settings_button: Button
var background: TextureRect

func trimmed(path: String) -> AtlasTexture:
 var texture: Texture2D = load(path)
 var atlas := AtlasTexture.new()
 atlas.atlas = texture
 atlas.region = Rect2(17,139,2138,466) if path.ends_with("wooden-menu-button.png") else Rect2(17,37,2132,678)
 return atlas

func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 background = TextureRect.new()
 background.texture = load("res://Assets/Menu/moonlit-dock.png")
 background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 background.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(background)
 scroll = ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
 scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
 add_child(scroll)
 content = BoxContainer.new()
 content.vertical = true
 content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(content)
 brand = VBoxContainer.new()
 content.add_child(brand)
 emblem = TextureRect.new()
 emblem.texture = trimmed("res://Assets/Menu/harvest-stone-logo.png")
 emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
 brand.add_child(emblem)
 actions = VBoxContainer.new()
 actions.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 content.add_child(actions)
 new_game_button = button("New Town", "home")
 continue_button = button("Continue Your Town", "tutorial_hand")
 friends_button = button("Friends’ Valley", "harvest_emblem")
 settings_button = button("Settings", "settings")
 for action: Button in [new_game_button,continue_button,friends_button,settings_button]: actions.add_child(action)
 resized.connect(layout)
 layout()

func set_has_save(value: bool) -> void:
 continue_button.visible = true
 continue_button.disabled = not value
 continue_button.tooltip_text = "Continue your saved solo town" if value else "Start a New Town to create your first save"
 if value: continue_button.grab_focus()
 else: new_game_button.grab_focus()

func layout() -> void:
 if scroll == null: return
 var safe := MobileRuntime.safe_rect()
 var available := safe.size
 var portrait := available.x < available.y * 0.9
 var short := available.y < 520
 var width := minf(1000,available.x-32) if portrait else minf(1000,available.x*0.59)
 width = maxf(280,minf(width,available.x-24))
 scroll.position = safe.position + Vector2((available.x-width)/2,24 if short else available.y*0.15)
 scroll.size = Vector2(width,safe.end.y-scroll.position.y-24)
 content.custom_minimum_size.x = width
 content.size.x = width
 content.add_theme_constant_override("separation", 8 if short else 4)
 emblem.custom_minimum_size.y = minf(width*0.32,105 if short else available.y*0.28)
 var button_width := minf(width-16,clampf(available.x*0.28,300,480))
 actions.custom_minimum_size.x = button_width
 actions.add_theme_constant_override("separation",4 if short else 6)
 for action: Button in [new_game_button,continue_button,friends_button,settings_button]:
  action.custom_minimum_size = Vector2(button_width,44 if short else clampf(available.y*0.064,48,68))
  action.add_theme_font_size_override("font_size",10 if button_width<340 else 12 if button_width<430 else 14)

func button(caption: String, icon_name: String) -> Button:
 var result := Button.new()
 result.text = caption
 result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 result.add_theme_font_override("font",DISPLAY_FONT)
 result.icon = preload("res://Scripts/Multiplayer/Client/valley_retro.gd").pixel_icon(load("res://Assets/Icons/"+icon_name+".svg"))
 result.expand_icon = true
 result.add_theme_constant_override("icon_max_width",24)
 result.add_theme_constant_override("h_separation",14)
 result.add_theme_color_override("font_color",Color("fff3d9"))
 result.add_theme_color_override("font_hover_color",Color.WHITE)
 result.add_theme_color_override("font_pressed_color",Color("ffe0a0"))
 result.add_theme_color_override("font_disabled_color",Color("a69884"))
 result.add_theme_color_override("font_shadow_color",Color("241209"))
 result.add_theme_constant_override("shadow_offset_x",2)
 result.add_theme_constant_override("shadow_offset_y",2)
 var wood: Texture2D = load("res://Assets/Menu/wooden-menu-button.png")
 for state: String in ["normal","hover","pressed","disabled"]:
  var style := StyleBoxTexture.new()
  style.texture = wood
  style.region_rect = Rect2(17,139,2138,466)
  style.set_texture_margin_all(2)
  style.content_margin_left = 26
  style.content_margin_right = 26
  style.content_margin_top = 8
  style.content_margin_bottom = 8
  style.modulate_color = Color(1.15,1.1,1.0) if state == "hover" else Color(0.75,0.7,0.65) if state == "pressed" else Color(0.55,0.55,0.55) if state == "disabled" else Color.WHITE
  result.add_theme_stylebox_override(state,style)
 var focus := StyleBoxFlat.new()
 focus.bg_color = Color.TRANSPARENT
 focus.border_color = Color("ffe0a0")
 focus.set_border_width_all(2)
 focus.set_corner_radius_all(3)
 result.add_theme_stylebox_override("focus",focus)
 return result
