extends RefCounted
class_name VillageLayout

# Focused implementation; the scene node retains the public API and state.
var ctx: VillageUI

func _init(context: VillageUI) -> void:
	ctx = context

func resize() -> void:
	var safe := MobileRuntime.safe_rect()
	var size := safe.size
	var compact := size.x < 650
	ctx.brand_note.hide()
	ctx.workers.hide()
	ctx.brand_title.add_theme_font_size_override("font_size", 17)
	ctx.money.add_theme_font_size_override("font_size", 17)
	ctx.hud_row.add_theme_constant_override("separation", 8 if compact else 18)
	ctx.top.position = safe.position + Vector2(16, 16)
	ctx.top.size = Vector2(235, 58)
	var footer_height := 110 if compact and ctx.hint.visible else 82 if ctx.hint.visible else 48
	ctx.footer.position = safe.position + Vector2(16, size.y - footer_height - 16)
	ctx.footer.size = Vector2(minf(size.x - 32, 560), footer_height)
	var clear_style := StyleBoxFlat.new()
	clear_style.bg_color = Color.TRANSPARENT
	ctx.footer.add_theme_stylebox_override("panel", clear_style)
	var width := minf(960, size.x - 32)
	var height := maxf(180, minf(800, size.y - 48))
	ctx.sheet.position = safe.position + Vector2((size.x - width) / 2.0, (size.y - height) / 2.0)
	ctx.sheet.size = Vector2(width, height)
	ctx.grid.columns = (4 if width>=850 else 3 if width>=650 else 2 if width>=440 else 1) if ctx.mode=="shop" else 2 if width>=620 else 1
	if MobileRuntime.enabled():
		for action: Button in [ctx.shop_button, ctx.market_button, ctx.remove_button]:
			action.custom_minimum_size.y = 48
		if ctx.mode == "shop":
			ctx.grid.columns = 2 if width >= 560 else 1
	ctx.shop_button.text = "Build" if compact else "Build farm"
	ctx.market_button.text = "Market" if compact else "Sell produce"
	for action: Button in [ctx.shop_button, ctx.market_button, ctx.remove_button]:
		action.add_theme_font_size_override("font_size", 15 if compact else 17)
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var box: StyleBox = action.get_theme_stylebox(state).duplicate()
			box.content_margin_left = 8 if compact else 16
			box.content_margin_right = 8 if compact else 16
			action.add_theme_stylebox_override(state, box)
	ctx.tabs_buttons[0].text = "Build" if compact else "Structures & workers"
	ctx.tabs_buttons[1].text = "Market" if compact else "Produce market"
	ctx.sheet_title.add_theme_font_size_override("font_size", 23 if compact else 28)
	ctx.content.add_theme_constant_override("separation", 8 if compact else 12)


	if ctx.solo_retro:
		ctx.brand_title.add_theme_font_size_override("font_size", 12)
		ctx.money.add_theme_font_size_override("font_size", 12)
		ctx.sheet_title.add_theme_font_size_override("font_size", 12)
		for action: Button in [ctx.shop_button, ctx.market_button, ctx.remove_button]: action.add_theme_font_size_override("font_size", 12)
