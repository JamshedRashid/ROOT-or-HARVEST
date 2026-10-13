extends Resource
class_name TutorialDialogueData

@export var speaker_name := "Rahim"
@export var portrait: Texture2D
@export var messages: Array[PackedStringArray] = []
@export var actions: PackedStringArray = []

func action_for_step(step: int) -> String:
	if step >= 0 and step < actions.size(): return actions[step]
	# Older/editor-resaved dialogue resources may omit their action labels.
	var defaults := PackedStringArray(["Meet our farmer", "Look at the wheat", "Open crop storage", "Place Builder Hut", "Place Woodcutter Hut", "Go to Market", "Let's grow our town!"])
	return defaults[step] if step >= 0 and step < defaults.size() else "Continue"
