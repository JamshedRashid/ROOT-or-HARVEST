extends RefCounted
class_name GameSettings

static var path := "user://settings.cfg"

static func read(section: String, key: String, fallback: Variant) -> Variant:
	var config := ConfigFile.new()
	config.load(path)
	return config.get_value(section, key, fallback)

static func write(section: String, key: String, value: Variant) -> bool:
	var config := ConfigFile.new()
	config.load(path)
	config.set_value(section, key, value)
	return config.save(path) == OK

static func audio() -> void:
	for entry in [["Master", "master_volume", 100.0], ["Music", "music_volume", 80.0], ["SFX", "sfx_volume", 80.0]]:
		var index := AudioServer.get_bus_index(entry[0])
		if index < 0: continue
		var value: float = clampf(float(read("audio", entry[1], entry[2])), 0.0, 100.0)
		AudioServer.set_bus_mute(index, value <= 0)
		if value > 0: AudioServer.set_bus_volume_db(index, linear_to_db(value / 100.0))
