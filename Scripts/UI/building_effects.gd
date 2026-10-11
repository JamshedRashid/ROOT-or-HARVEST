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
	if data.shade_size != "none":
		return "%s shade · %s tiles · %s%% nearby" % [data.shade_size.capitalize(), data.shade_multipliers().size(), roundi((1 - data.shade_multipliers()[0]) * 100)]
	if data.influence_type == BuildingData.InfluenceType.NONE: return "No area effects"
	var rings: Array[String] = []
	for i: int in range(data.influence_multipliers.size()):
		var amount := data.influence_multipliers[i]
		rings.append("%s%% at %s tile%s" % [roundi((amount - 1) * 100) if data.influence_type == BuildingData.InfluenceType.WATER else roundi((1 - amount) * 100), i + 1, "" if i == 0 else "s"])
	return ("Water boost: " if data.influence_type == BuildingData.InfluenceType.WATER else "Shade: ") + " · ".join(rings)

static func labor(world: Node, role: String) -> String:
	var save: Node = world.get_node("SaveManager")
	return "$%s / completed job" % int(ValleyEconomy.FEES.get(role, 0)) if save.world_kind == "friends_valley" else "$0 / min · No running wage"
