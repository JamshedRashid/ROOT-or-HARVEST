extends Control
class_name HarvestMenuPresentation

const DISPLAY_FONT = preload("res://Assests/Fonts/LilitaOne-Regular.ttf")
var content: BoxContainer
var scroll: ScrollContainer
var brand: VBoxContainer
var actions: VBoxContainer
var emblem: TextureRect
var title: Label
var subtitle: Label
var new_game_button: Button
var continue_button: Button
var friends_button: Button
var settings_button: Button
var background: TextureRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := Theme.new()
	var body_font := SystemFont.new()
	body_font.font_names = PackedStringArray(["Avenir Next", "Arial"])
	base.default_font = body_font
	base.default_font_size = 17
	theme = base
	background = TextureRect.new()
	background.texture = load("res://Assets/Menu/harvest-river-village.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load("res://Assets/Shaders/menu_atmosphere.gdshader")
	veil.material = material
	add_child(veil)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	content = BoxContainer.new()
	content.vertical = true
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 32)
	scroll.add_child(content)
	brand = VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_theme_constant_override("separation", 8)
	content.add_child(brand)
	emblem = TextureRect.new()
	emblem.texture = load("res://Assets/Icons/harvest_emblem.svg")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(80, 80)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(emblem)
	title = label("HARVEST", 76, Color("fff2ce"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", DISPLAY_FONT)
	title.add_theme_color_override("font_shadow_color", Color(0.02, 0.12, 0.10, 0.4))
	title.add_theme_constant_override("shadow_offset_y", 4)
	brand.add_child(title)
	subtitle = label("A village by the river", 17, Color("edca88"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_child(subtitle)
	actions = VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	new_game_button = button("New Town", true)
	continue_button = button("Continue Your Town", false)
	friends_button = button("Friends’ Valley", false)
	settings_button = button("Settings", false)
	for action: Button in [new_game_button, continue_button, friends_button, settings_button]:
		actions.add_child(action)
	resized.connect(layout)
	layout()
	content.modulate.a = 0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)

func set_has_save(value: bool) -> void:
	continue_button.visible = true
	continue_button.disabled = not value
	if value: continue_button.grab_focus()
	else: new_game_button.grab_focus()

func layout() -> void:
	if scroll == null: return
	var landscape := size.y < 520 and size.x >= 650
	var compact := size.x < 700 or landscape
	var margin := 24.0 if compact else maxf(48, size.x * 0.05)
	var width := size.x - margin * 2 if landscape else minf(380, size.x - margin * 2)
	content.vertical = not landscape
	content.add_theme_constant_override("separation", 36 if landscape else 30)
	brand.custom_minimum_size.x = width * 0.45 if landscape else 0
	actions.custom_minimum_size.x = width * 0.45 if landscape else 0
	var ideal_height := 260.0 if landscape else 500.0
	scroll.position = Vector2(margin, maxf(24, (size.y - ideal_height) / 2))
	scroll.size = Vector2(width, size.y - scroll.position.y - 24)
	var veil_material := get_child(1).material as ShaderMaterial
	veil_material.set_shader_parameter("compact", compact)
	content.custom_minimum_size.x = width
	content.size.x = width
	scroll.custom_minimum_size = Vector2.ZERO
	emblem.custom_minimum_size.y = 64 if landscape else 80
	title.add_theme_font_size_override("font_size", 48 if landscape else (58 if compact else 76))
	for action: Button in [new_game_button, continue_button, friends_button, settings_button]:
		action.custom_minimum_size.y = 52 if landscape else 56

func label(text: String, font_size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = text
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func button(text: String, primary: bool) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 48
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_button(result, primary)
	return result

func style_button(result: Button, primary: bool) -> void:
	var color := Color("e9bb62") if primary else Color(0.85, 0.94, 0.87, 0.10)
	var ink := Color("204e3e") if primary else Color("fff2ce")
	result.add_theme_color_override("font_color", ink)
	result.add_theme_color_override("font_hover_color", ink)
	result.add_theme_color_override("font_pressed_color", ink)
	result.add_theme_color_override("font_focus_color", ink)
	result.add_theme_font_size_override("font_size", 18)
	result.add_theme_color_override("font_disabled_color", Color("92a49a"))
	result.add_theme_stylebox_override("disabled", box(Color(0.05, 0.16, 0.14, 0.7), Color(0.55, 0.65, 0.58, 0.25), 12, 12))
	result.add_theme_stylebox_override("normal", box(color, Color(0.8, 0.9, 0.76, 0.2), 12, 12))
	result.add_theme_stylebox_override("hover", box(color.lightened(0.14), Color("eed298"), 12, 12))
	result.add_theme_stylebox_override("pressed", box(color.darkened(0.1), Color("d3ac65"), 12, 12))
	result.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), Color("fff2ce"), 12, 12, 2))

func box(color: Color, border: Color, radius: int, padding: int, border_width: int = 1) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.border_color = border
	result.set_border_width_all(border_width)
	result.set_corner_radius_all(radius)
	result.content_margin_left = padding
	result.content_margin_right = padding
	result.content_margin_top = padding
	result.content_margin_bottom = padding
	return result
