extends Control
class_name HarvestMenuPresentation

const DISPLAY_FONT = preload("res://Assests/Fonts/LilitaOne-Regular.ttf")
var content: VBoxContainer
var scroll: ScrollContainer
var title: Label
var subtitle: Label
var eyebrow: Label
var footer: Label
var town_note: Label
var new_game_button: Button
var continue_button: Button
var friends_button: Button
var settings_button: Button
var background: TextureRect
var has_save := false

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
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	eyebrow = label("A VILLAGE BY THE RIVER", 13, Color("edca88"))
	content.add_child(eyebrow)
	title = label("HARVEST", 76, Color("fff2ce"))
	title.add_theme_font_override("font", DISPLAY_FONT)
	title.add_theme_color_override("font_shadow_color", Color(0.02, 0.12, 0.10, 0.4))
	title.add_theme_constant_override("shadow_offset_y", 4)
	content.add_child(title)
	subtitle = label("Grow a little. Build a village.", 24, Color("fff4dd"))
	content.add_child(subtitle)
	var description := label("From the first wheat field to a bustling riverbank.
Your village begins with you.", 16, Color("cce1d5"))
	content.add_child(description)
	var space := Control.new()
	space.custom_minimum_size.y = 0
	content.add_child(space)
	var town := PanelContainer.new()
	town.add_theme_stylebox_override("panel", box(Color("f4ead4"), Color("e9ce98"), 20, 20))
	content.add_child(town)
	var town_body := VBoxContainer.new()
	town_body.add_theme_constant_override("separation", 10)
	town.add_child(town_body)
	var town_heading := HBoxContainer.new()
	town_body.add_child(town_heading)
	add_icon(town_heading, "home", 32)
	var town_title := label("Your Town", 27, Color("204e3e"))
	town_title.add_theme_font_override("font", DISPLAY_FONT)
	town_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	town_heading.add_child(town_title)
	town_note = label("Your own farm, at your own pace.", 15, Color("526859"))
	town_body.add_child(town_note)
	continue_button = button("Continue your town", true)
	town_body.add_child(continue_button)
	new_game_button = button("Start a new town", true)
	town_body.add_child(new_game_button)
	var valley := PanelContainer.new()
	valley.add_theme_stylebox_override("panel", box(Color(0.06, 0.23, 0.20, 0.9), Color(0.68, 0.83, 0.70, 0.4), 20, 20))
	content.add_child(valley)
	var valley_body := VBoxContainer.new()
	valley_body.add_theme_constant_override("separation", 8)
	valley.add_child(valley_body)
	var valley_heading := HBoxContainer.new()
	valley_body.add_child(valley_heading)
	add_icon(valley_heading, "market", 32)
	var valley_title := label("Friends’ Valley", 25, Color("fff2ce"))
	valley_title.add_theme_font_override("font", DISPLAY_FONT)
	valley_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	valley_heading.add_child(valley_title)
	valley_body.add_child(label("Six professions. One shared village.", 15, Color("cce1d5")))
	friends_button = button("Explore Friends’ Valley  →", false)
	valley_body.add_child(friends_button)
	settings_button = button("Settings", false)
	settings_button.icon = load("res://Assets/Icons/settings.svg")
	settings_button.add_theme_constant_override("icon_max_width", 22)
	settings_button.expand_icon = true
	settings_button.custom_minimum_size.y = 42
	content.add_child(settings_button)
	footer = label("ROOTS IN THE SOIL. LIFE ON THE RIVER.", 12, Color("d3dfcf"))
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer)
	resized.connect(layout)
	layout()
	content.modulate.a = 0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)

func set_has_save(value: bool) -> void:
	has_save = value
	continue_button.visible = value
	town_note.text = "Your fields are waiting. Pick up where you left off." if value else "Your own farm, at your own pace."
	new_game_button.text = "Start a new town" if not value else "New town…"
	style_button(new_game_button, not value)
	if value: continue_button.grab_focus()
	else: new_game_button.grab_focus()

func layout() -> void:
	if scroll == null: return
	var compact := size.x < 700
	var margin := 24.0 if compact else maxf(48, size.x * 0.05)
	var width := minf(420, size.x - margin * 2)
	scroll.position = Vector2(margin, 30 if compact else maxf(28, (size.y - 750) / 2))
	scroll.size = Vector2(width, maxf(160, size.y - scroll.position.y - 58))
	var veil_material := get_child(1).material as ShaderMaterial
	veil_material.set_shader_parameter("compact", compact)
	content.custom_minimum_size.x = width
	content.size.x = width
	scroll.custom_minimum_size = Vector2.ZERO
	title.add_theme_font_size_override("font_size", 58 if compact else 76)
	subtitle.add_theme_font_size_override("font_size", 20 if compact else 24)
	footer.position = Vector2(margin, size.y - 32)
	footer.size.x = size.x - margin * 2
	footer.add_theme_font_size_override("font_size", 10 if compact else 12)

func label(text: String, font_size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = text
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func add_icon(row: HBoxContainer, id: String, width: float) -> void:
	var icon := TextureRect.new()
	icon.texture = load("res://Assets/Icons/%s.svg" % id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(width, width)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.add_theme_constant_override("separation", 10)

func button(text: String, primary: bool) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 48
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_button(result, primary)
	return result

func style_button(result: Button, primary: bool) -> void:
	var color := Color("e9bb62") if primary else Color(0.85, 0.94, 0.87, 0.10)
	var ink := Color("204e3e") if primary or result == new_game_button else Color("fff2ce")
	result.add_theme_color_override("font_color", ink)
	result.add_theme_color_override("font_hover_color", ink)
	result.add_theme_color_override("font_pressed_color", ink)
	result.add_theme_color_override("font_focus_color", ink)
	result.add_theme_font_size_override("font_size", 16)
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
