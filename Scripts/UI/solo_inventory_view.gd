extends Node
## Views and reorders the existing Solo village stock; never owns resources.
const Retro = preload("res://Scripts/Multiplayer/Client/valley_retro.gd")
const Slot = preload("res://Scripts/Multiplayer/Client/valley_inventory_slot.gd")
var player: TownPlayer
var ui: VillageUI
var order: Array = []
var selected := 0
var bar: HBoxContainer
var quick: HBoxContainer
var panel: PanelContainer
var slots_grid: GridContainer
var caption: Label
var pending := false
var signature := ""

func _ready() -> void:
 ui = player.ui
 bar = HBoxContainer.new()
 bar.add_theme_constant_override("separation", 4)
 ui.root_control.add_child(bar)
 caption = ui.label("", 12)
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 ui.root_control.add_child(caption)
 quick = HBoxContainer.new()
 ui.root_control.add_child(quick)
 for entry: Array in [["build", "Store", func(): ui.open_menu("shop")], ["market", "Sell produce", func(): ui.open_menu("market")], ["home", "Inventory · E", open], ["remove", "Remove objects", ui.toggle_removal]]:
  var button: Button = ui.button("", entry[2])
  button.icon = Retro.pixel_icon(load("res://Assets/Icons/%s.svg" % entry[0]))
  button.custom_minimum_size = Vector2(44, 44)
  button.tooltip_text = entry[1]
  quick.add_child(button)
 panel = PanelContainer.new()
 panel.add_theme_stylebox_override("panel", Retro.box(Color("202e26")))
 ui.overlay.add_child(panel)
 var body := VBoxContainer.new()
 panel.add_child(body)
 body.add_child(ui.label("VILLAGE INVENTORY", 14))
 var help := ui.label("Existing village stock · drag slots to arrange · 1–9 selects", 12)
 help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 body.add_child(help)
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 body.add_child(scroll)
 slots_grid = GridContainer.new()
 slots_grid.add_theme_constant_override("h_separation", 6)
 slots_grid.add_theme_constant_override("v_separation", 6)
 scroll.add_child(slots_grid)
 body.add_child(ui.button("Back to village", close))
 panel.hide()
 ui.inventory.resource_changed.connect(func(_id: String, _count: int): refresh())
 get_viewport().size_changed.connect(func(): layout(); refresh())
 refresh()
 layout()

func bindings() -> Array:
 var available: Array = []
 for id: String in ui.inventory.resources:
  for offset in range(0, maxi(0, ui.inventory.get_resource_amount(id)), 64): available.append({"id": id, "offset": offset})
 var result: Array = []
 for entry: Variant in order:
  var found := available.find(entry)
  if found >= 0: result.append(available.pop_at(found))
  else: result.append({})
 for entry: Dictionary in available:
  var empty := result.find({})
  if empty >= 0: result[empty] = entry
  else: result.append(entry)
 while result.size() < 36: result.append({})
 order = result.duplicate(true)
 return result

func selected_item() -> String:
 if selected < 0 or selected >= order.size(): return ""
 var entry: Dictionary = order[selected] if order[selected] is Dictionary else {}
 var id: String = entry.get("id", "")
 return id if ui.inventory.get_resource_amount(id) > int(entry.get("offset", 0)) else ""

func refresh() -> void:
 if pending: return
 pending = true
 render.call_deferred()

func render() -> void:
 pending = false
 if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(bar) or not bar.is_inside_tree(): return
 bindings()
 for container: Node in [bar, slots_grid]:
  for child: Node in container.get_children():
   container.remove_child(child)
   child.queue_free()
 for index in range(9): bar.add_child(slot_button(index, true))
 if panel.visible:
  for index in range(order.size()): slots_grid.add_child(slot_button(index, false))
 var item: ItemData = ui.catalog.item_for(selected_item())
 caption.text = item.display_name if item != null else "Empty hand"
 player.update_equipment()
 layout()

func slot_button(index: int, hot: bool) -> Button:
 var slot := Slot.new()
 slot.set_meta("solo_slot", true)
 slot.interface = self
 slot.slot_index = index
 var side := 32 if get_viewport().get_visible_rect().size.x < 620 else 48
 slot.custom_minimum_size = Vector2(side, side)
 slot.focus_mode = Control.FOCUS_NONE
 var entry: Dictionary = order[index]
 var id: String = entry.get("id", "")
 var item: ItemData = ui.catalog.item_for(id)
 slot.tooltip_text = item.display_name if item != null else "Empty slot"
 if item != null:
  var image := TextureRect.new()
  image.texture = Retro.pixel_icon(item.icon)
  image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  image.offset_left = 5; image.offset_top = 5; image.offset_right = -5; image.offset_bottom = -5
  image.mouse_filter = Control.MOUSE_FILTER_IGNORE
  slot.add_child(image)
  var count := ui.label(str(mini(64, ui.inventory.get_resource_amount(id) - int(entry.get("offset", 0)))), 10)
  count.add_theme_color_override("font_shadow_color", Color.BLACK)
  count.add_theme_constant_override("shadow_offset_x", 1)
  count.add_theme_constant_override("shadow_offset_y", 1)
  count.position = Vector2(4, side - 14)
  count.mouse_filter = Control.MOUSE_FILTER_IGNORE
  slot.add_child(count)
 if hot:
  var number := ui.label(str(index + 1), 8)
  number.position = Vector2(3, 3)
  number.mouse_filter = Control.MOUSE_FILTER_IGNORE
  slot.add_child(number)
 for state: String in ["normal", "hover", "pressed", "focus"]:
  slot.add_theme_stylebox_override(state, Retro.box(Color("384637"), index == selected))
 slot.pressed.connect(func(): select_slot(index))
 return slot

func select_slot(index: int) -> void:
 selected = clampi(index, 0, order.size() - 1)
 refresh()

func swap_slots(source: int, target: int) -> void:
 bindings()
 if source < 0 or target < 0 or source >= order.size() or target >= order.size(): return
 var old: Variant = order[source]
 order[source] = order[target]
 order[target] = old
 refresh()

func open() -> void:
 if panel.visible and ui.overlay.visible: close(); return
 ui.trade_screen.close()
 ui.sheet.hide()
 player.get_parent().get_node("SoloServices").panel.hide()
 ui.overlay.show()
 panel.show()
 player.pad = Vector2.ZERO
 player.apply_mouse_mode()
 refresh()

func close() -> void:
 panel.hide()
 ui.overlay.hide()
 player.apply_mouse_mode()

func layout() -> void:
 if not is_inside_tree() or not is_instance_valid(panel): return
 var safe := MobileRuntime.safe_rect()
 var size := safe.size
 var side := 32 if size.x < 620 else 48
 bar.size = Vector2(side * 9 + 32, side)
 bar.position = safe.position + Vector2((size.x - (side * 9 + 32)) / 2, size.y - side - 12)
 caption.position = Vector2(bar.position.x, bar.position.y - 22)
 caption.size = Vector2(side * 9 + 32, 18)
 quick.position = safe.position + Vector2(maxf(8, size.x - 208), 12)
 slots_grid.columns = 5 if size.x < 620 else 9
 panel.size = Vector2(minf(560, size.x - 24), minf(470, size.y - 32))
 panel.position = safe.position + (size - panel.size) / 2

func restore_layout(data: Dictionary) -> void:
 var saved: Variant = data.get("quick_slots", [])
 order = []
 if saved is Array:
  for entry: Variant in saved.slice(0, 512):
   if entry is Dictionary and entry.get("id", "") is String and entry.get("offset", 0) is int: order.append(entry.duplicate())
 selected = clampi(int(data.get("selected_slot", 0)), 0, 8)
 refresh()

func _process(_delta: float) -> void:
 var active: bool = player.walk_mode and not ui.overlay.visible and not player.get_parent().get_node("SoloServices").panel.visible and not (is_instance_valid(ui.gameplay_settings) and ui.gameplay_settings.opened())
 bar.visible = active
 caption.visible = active
 quick.visible = active
 if player.walk_mode: ui.footer.visible = ui.placement.placement_mode_active or ui.placement.removal_mode
 else: ui.footer.visible = true


func _unhandled_input(event: InputEvent) -> void:
 if not player.walk_mode: return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode == KEY_E and panel.visible and ui.overlay.visible:
   close(); get_viewport().set_input_as_handled(); return
 if not player.camera_controls_free(): return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_9:
  select_slot(int(event.keycode - KEY_1)); get_viewport().set_input_as_handled()
 if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
  select_slot(posmod(selected + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1), 9))
  get_viewport().set_input_as_handled()
