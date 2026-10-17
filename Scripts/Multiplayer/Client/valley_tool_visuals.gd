extends RefCounted

static var cache: Dictionary = {}
static func icon(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var wood := Color("a77c48")
	var metal := Color("c4d8cd")
	if id in ["tool:axe", "tool:hammer", "tool:hoe", "tool:sickle", "tool:rod"]:
		for i in range(3, 14): image.fill_rect(Rect2i(i, 15-i, 2, 2), wood)
		image.fill_rect(Rect2i(8, 1, 6, 4 if id == "tool:axe" else 2), metal)
		if id == "tool:sickle": image.fill_rect(Rect2i(13, 3, 2, 5), metal)
		if id == "tool:rod": image.fill_rect(Rect2i(13, 3, 1, 10), Color("eee7cf"))
	else:
		image.fill_rect(Rect2i(4, 6, 8, 8), metal)
		image.fill_rect(Rect2i(5, 2, 6, 1), metal)
		image.fill_rect(Rect2i(4, 3, 1, 4), metal)
		image.fill_rect(Rect2i(11, 3, 1, 4), metal)
		image.fill_rect(Rect2i(5, 7, 6, 2), Color("5da8be"))
		if id == "tool:watering": image.fill_rect(Rect2i(12, 7, 4, 2), metal)
	cache[id] = ImageTexture.create_from_image(image)
	return cache[id]

static func hoe() -> Node3D:
	var root := Node3D.new()
	FarmVisuals.box(root, Vector3(0, -0.05, 0), Vector3(0.065, 0.8, 0.065), Color("9a7244"))
	FarmVisuals.box(root, Vector3(0.12, 0.32, 0), Vector3(0.3, 0.06, 0.15), Color("b4c8c2"))
	return root
