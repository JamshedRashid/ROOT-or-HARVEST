extends RefCounted

const FONT = preload("res://Assets/Fonts/FriendsValley/PressStart2P-Regular.ttf")
static var icons: Dictionary = {}

static func box(color: Color, selected: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_border_width_all(3)
	style.border_color = Color("f1dc91") if selected else Color("777b69")
	style.set_content_margin_all(10)
	return style

static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = FONT
	result.default_font_size = 12
	for type: String in ["Button", "OptionButton", "LineEdit", "SpinBox", "Label", "CheckButton", "TooltipLabel"]:
		result.set_font("font", type, FONT)
		result.set_font_size("font_size", type, 12)
		result.set_color("font_color", type, Color("f7efda"))
	for type: String in ["Button", "OptionButton", "LineEdit"]:
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			result.set_stylebox(state, type, box(Color("384637") if state != "pressed" else Color("202d24"), state in ["hover", "focus"]))
	result.set_stylebox("panel", "TooltipPanel", box(Color("17221d")))
	return result

static func decorate(node: Node, preserve_cards: bool = false) -> void:
	if node is Control:
		node.add_theme_font_override("font", FONT)
		if node is Label or node is BaseButton or node is LineEdit or node is SpinBox:
			node.add_theme_font_size_override("font_size", 12)
		if not preserve_cards:
			if node is PanelContainer: node.add_theme_stylebox_override("panel", box(Color("202e26")))
			if node is Label or node is BaseButton: node.add_theme_color_override("font_color", Color("f7efda"))
			if node is Button:
				for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
					node.add_theme_stylebox_override(state, box(Color("384637") if state != "pressed" else Color("18251e"), state == "hover"))
	for child: Node in node.get_children(): decorate(child, preserve_cards)

static func pixel_icon(texture: Texture2D) -> Texture2D:
	if texture == null: return null
	var key := texture.get_instance_id()
	if not icons.has(key):
		var pixels := texture.get_image()
		if pixels == null or pixels.is_empty(): return texture
		pixels.resize(24, 24, Image.INTERPOLATE_NEAREST)
		icons[key] = ImageTexture.create_from_image(pixels)
	return icons[key]
