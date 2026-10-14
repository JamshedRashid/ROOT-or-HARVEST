extends RefCounted
class_name BuildingEffects

const GREEN := Color("4d965c")
const YELLOW := Color("d4aa3d")
const RED := Color("c65c48")

static func shade_color(multiplier: float) -> Color:
	return GREEN if multiplier >= 1.0 else YELLOW if multiplier > 0.5 else RED

static func timer(seconds: float) -> String:
	var remaining := maxi(0, ceili(seconds))
	return "%dm %02ds" % [remaining / 60, remaining % 60] if remaining >= 60 else "%ss" % remaining

static func casts(data: BuildingData) -> String:
	if data.drinking_water_source: return "Fresh drinking water · Adjacent livestock; dairy keeper delivers farther away"
	var effects := data.environmental_rings()
	var descriptions: Array[String] = []
	for effect: String in effects:
		var rings: Array[String] = []
		for i in range(effects[effect].size()):
			var value: float = effects[effect][i]
			rings.append("%s at ring %s" % [("%s%%" % roundi(value*100)) if effect in ["shade","wind"] else str(value),i+1])
		descriptions.append(effect.replace("_"," ").capitalize()+": "+" · ".join(rings))
	return "No area effects" if descriptions.is_empty() else "\n".join(descriptions)

static func labor(world: Node, role: String) -> String:
	var save: Node = world.get_node("SaveManager")
	return "$%s / completed job" % int(ValleyEconomy.FEES.get(role, 0)) if save.world_kind == "friends_valley" else "$0 / min · No running wage"
