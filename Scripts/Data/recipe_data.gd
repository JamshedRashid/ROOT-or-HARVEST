extends Resource
class_name RecipeData

@export var recipe_id: String = ""
@export var display_name: String = ""
@export var inputs: Dictionary = {}
@export var outputs: Dictionary = {}
@export var duration: float = 20.0

# Each key is one ingredient slot; any listed item may fill that slot.
@export var input_alternatives: Dictionary = {}
