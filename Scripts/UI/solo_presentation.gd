extends Node
## Apply the existing pixel presentation to controls as they are created.
const Retro = preload("res://Scripts/Multiplayer/Client/valley_retro.gd")
var ui: VillageUI

func _ready() -> void:
 get_tree().node_added.connect(added)
 decorate(ui.root_control)

func added(node: Node) -> void:
 if node is Control and ui.root_control.is_ancestor_of(node): decorate_later.call_deferred(weakref(node))

func decorate_later(reference: WeakRef) -> void:
 var node: Node = reference.get_ref()
 if is_instance_valid(node) and node.is_inside_tree(): decorate(node)

func decorate(node: Node) -> void:
 if node is Control:
  node.add_theme_font_override("font", Retro.FONT)
  if node is Label or node is BaseButton or node is LineEdit or node is SpinBox:
   node.add_theme_font_size_override("font_size", mini(12, node.get_theme_font_size("font_size")))
   node.add_theme_color_override("font_color", Color("f7efda"))
  if node is PanelContainer and node != ui.footer: node.add_theme_stylebox_override("panel", Retro.box(Color("202e26")))
  if node is Button and not node.has_meta("solo_slot"):
   for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
    node.add_theme_stylebox_override(state, Retro.box(Color("384637") if state != "pressed" else Color("18251e"), state in ["hover", "focus"]))
 for child: Node in node.get_children(): decorate(child)
