extends RefCounted
# Product artwork, recipe colors and measurements match Solo's Craft panel.

static func text(ui: VillageUI,value: String,size: int = 18,color: Color = VillageUI.INK) -> Label:
 var label := ui.label(value,size,color)
 label.add_theme_font_override("font",ui.root_control.theme.default_font)
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 return label

static func picture(ui: VillageUI,id: String,size: Vector2) -> TextureRect:
 var image := TextureRect.new()
 var item := ui.catalog.item_for(id)
 image.texture = item.icon if item != null else null
 image.set_meta("product_id",id)
 image.custom_minimum_size = size
 image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 image.tooltip_text = item.display_name if item != null else id.replace("_"," ")
 return image

static func panel(ui: VillageUI,parent: Node,color: Color = Color("edf4e9")) -> VBoxContainer:
 var card := PanelContainer.new()
 card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 card.add_theme_stylebox_override("panel",ui.style(color,22,Color("548da3")))
 parent.add_child(card)
 var body := VBoxContainer.new()
 body.add_theme_constant_override("separation",10)
 card.add_child(body)
 return body

static func button(ui: VillageUI,title: String,callback: Callable) -> Button:
 var result := ui.button(title,callback,true)
 result.add_theme_font_override("font",ui.root_control.theme.default_font)
 for state: String in ["normal","hover","pressed"]:
  result.add_theme_stylebox_override(state,ui.style(Color("498fe4") if state == "normal" else Color("3578c7"),14))
  result.add_theme_color_override("font_"+("color" if state == "normal" else state+"_color"),Color.WHITE)
 return result

static func ingredient(ui: VillageUI,parent: Node,id: String,quantity: int,alternatives: Array = []) -> void:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation",8)
 parent.add_child(row)
 row.add_child(picture(ui,id,Vector2(30,30)))
 var names: Array[String] = []
 for option: String in (alternatives if not alternatives.is_empty() else [id]):
  var item := ui.catalog.item_for(option)
  names.append(item.display_name if item != null else option.replace("_"," "))
 row.add_child(text(ui,"%s %s" % [quantity," or ".join(names)],16))

static func recipe(ui: VillageUI,parent: Node,data: Dictionary,callback: Callable,disabled: bool,chosen: bool) -> PanelContainer:
 var body := panel(ui,parent)
 var card: PanelContainer = body.get_parent()
 card.set_meta("recipe_id",str(data.id))
 card.custom_minimum_size.y = 430
 var product_id: String = data.outputs.keys()[0]
 var product := ui.catalog.item_for(product_id)
 var title := text(ui,product.display_name if product != null else product_id.replace("_"," "),24,Color("b56d42"))
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 body.add_child(title)
 body.add_child(picture(ui,product_id,Vector2(0,120)))
 var timer := text(ui,BuildingEffects.timer(float(data.duration)),21,Color("2695b3"))
 timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 body.add_child(timer)
 var ingredients := panel(ui,body,Color("c9eef0"))
 for id: String in data.inputs: ingredient(ui,ingredients,id,int(data.inputs[id]),data.get("alternatives",{}).get(id,[]))
 var outputs: Array[String] = []
 for id: String in data.outputs:
  var item := ui.catalog.item_for(id)
  outputs.append("%s %s" % [data.outputs[id],item.display_name if item != null else id.replace("_"," ")])
 body.add_child(text(ui,"Produces "+", ".join(outputs),14))
 var spacer := Control.new()
 spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(spacer)
 var make := button(ui,"Selected" if chosen else "Make",callback)
 make.disabled = disabled
 make.set_meta("recipe_action",str(data.id))
 body.add_child(make)
 return card
