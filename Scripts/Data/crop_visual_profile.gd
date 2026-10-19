extends Resource
class_name CropVisualProfile

@export_enum("field", "tea", "lemon", "ginger", "bamboo") var plant_kind := "field"
@export var brine_field := false
@export var soil_color := Color("73543a")
@export var stem_color := Color("628343")
@export var mature_stem_color := Color("ccaa58")
@export var leaf_color := Color("74934d")
@export var fruit_color := Color("ebc66c")
@export var fruit_size := Vector3(0.2, 0.3, 0.16)
@export var height_per_stage := 0.3
@export var tall_stalk := false
@export var show_fruit := true
# Optional model-only assets replace procedural stages without changing crop rules.
@export var stage_scenes: Array[PackedScene] = []

# Local model origin correction; does not alter placement, collisions or saved coordinates.
@export var stage_offset := Vector3.ZERO

# Ground-origin scenes align to the actual ground, including older saved root heights.
@export var ground_rooted := false
