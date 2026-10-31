extends RefCounted
## Provided cloud presets, shared read-only between rooms on this runtime.
static var cache: Dictionary = {}

static func texture_for(index: int, quality: int) -> NoiseTexture2D:
	var number := 1 if posmod(index,2) == 0 else 2
	var key := "%s:%s" % [number,quality > 0]
	if not cache.has(key):
		var texture: NoiseTexture2D = load("res://Assets/Sky/CloudPresets/clouds_%02d.tres" % number).duplicate(true)
		# Smooth broad cloud masses; cellular/ridged presets create a web overhead.
		texture.noise.frequency = 0.012
		texture.noise.fractal_octaves = 4
		if quality == 0:
			texture = texture.duplicate(true)
			texture.width = 256
			texture.height = 256
			texture.noise.frequency *= 2.0
			texture.noise.fractal_octaves = mini(texture.noise.fractal_octaves,3)
		cache[key] = texture
	return cache[key]

static func configure(material: ShaderMaterial, round_number: int, quality: int) -> void:
	var key := "natural:%s" % [quality > 0]
	if str(material.get_meta("cloud_preset_key","")) == key: return
	material.set_shader_parameter("cloud_tex_01",texture_for(0,quality))
	material.set_shader_parameter("cloud_tex_02",texture_for(1,quality))
	material.set_meta("cloud_preset_key",key)
