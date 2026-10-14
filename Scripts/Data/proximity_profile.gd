extends Resource
class_name ProximityProfile
## Element zero is grid ring one. Call emit_changed after editing arrays in place.
@export var effect_rings: Dictionary = {}:
 set(value):
  effect_rings=value
  emit_changed()
