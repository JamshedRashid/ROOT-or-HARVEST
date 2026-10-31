extends RefCounted
## Provided cloud presets, shared read-only between rooms on this runtime.
static var cache: Dictionary = {}

static func texture_for(index: int, quality: int) -> NoiseTexture2D:
	var number := posmod(index,7)+1
	var key := "%s:%s" % [number,quality > 0]
	if not cache.has(key):
		var texture: NoiseTexture2D = load("res://Assets/Sky/CloudPresets/clouds_%02d.tres" % number)
		if quality == 0:
			texture = texture.duplicate(true)
			texture.width = 256
			texture.height = 256
			texture.noise.frequency *= 2.0
			texture.noise.fractal_octaves = mini(texture.noise.fractal_octaves,3)
		cache[key] = texture
	return cache[key]

static func configure(material: ShaderMaterial, round_number: int, quality: int) -> void:
	var key := "%s:%s" % [posmod(round_number,7),quality > 0]
	if str(material.get_meta("cloud_preset_key","")) == key: return
	material.set_shader_parameter("cloud_tex_01",texture_for(round_number,quality))
	material.set_shader_parameter("cloud_tex_02",texture_for(round_number+3,quality))
	material.set_meta("cloud_preset_key",key)
