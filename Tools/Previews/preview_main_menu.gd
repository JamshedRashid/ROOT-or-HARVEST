extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	GameSettings.path = "user://harvest-main-menu-preview.cfg"
	GameSettings.write("display", "fullscreen", false)
	root.size = Vector2i(1280, 800)
	var menu: Control = load("res://Scenes/UI/MainMenu.tscn").instantiate()
	menu.save_path = "user://harvest-main-menu-preview-town.json"
	root.add_child(menu)
	await shot("main-menu-desktop")
	menu.continue_button.disabled = false
	menu.presentation.set_has_save(true)
	await shot("main-menu-continue-desktop")
	menu.presentation.set_has_save(false)
	root.size = Vector2i(390, 844)
	await shot("main-menu-phone")
	root.size = Vector2i(844, 390)
	await shot("main-menu-landscape-phone")
	menu.queue_free()
	await process_frame
	quit()

func shot(name: String) -> void:
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/%s.png" % name)
