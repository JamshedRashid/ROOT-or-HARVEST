extends Resource
class_name EnvironmentProfile
## Neutral requirements until explicitly balanced; units are not speed bonuses.
@export var required_water := 0.0:
 set(value):
  required_water=value
  emit_changed()
@export var water_effect := "water":
 set(value):
  water_effect=value
  emit_changed()
@export_enum("ignore", "pause", "efficiency") var shortage_behavior := "ignore":
 set(value):
  shortage_behavior=value
  emit_changed()
@export var shortage_efficiency := 1.0:
 set(value):
  shortage_efficiency=value
  emit_changed()
@export var shade_sensitivity := 0.0:
 set(value):
  shade_sensitivity=value
  emit_changed()
@export var wind_sensitivity := 0.0:
 set(value):
  wind_sensitivity=value
  emit_changed()
@export var pollution_sensitivity := 0.0:
 set(value):
  pollution_sensitivity=value
  emit_changed()
@export var extra_sensitivities: Dictionary = {}:
 set(value):
  extra_sensitivities=value
  emit_changed()
@export var minimum_efficiency := 0.05:
 set(value):
  minimum_efficiency=value
  emit_changed()
@export var maximum_efficiency := 1.0:
 set(value):
  maximum_efficiency=value
  emit_changed()
@export var legacy_water_boost := false:
 set(value):
  legacy_water_boost=value
  emit_changed()
@export var legacy_shade := false:
 set(value):
  legacy_shade=value
  emit_changed()
