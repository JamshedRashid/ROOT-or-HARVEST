# Wooden home menu

Version 2026.11.01.14. Shared entry menu for Solo Village and Friends Valley.

The approved concept is implemented using a background plate, transparent stone HARVEST logo, and reusable wooden button texture. The labels and interactions are live Godot controls; no menu text is baked into the background. Generated with the built-in imagegen tool from the approved user reference.

Asset prompts: remove all UI and logo from the approved concept to produce the clean moonlit dock background; extract only the mossy stone HARVEST logo and hanging lanterns on transparency; recreate one empty warm timber plank button on transparency with no labels or icons. Preserve the reference composition, round moon and soft clouds.

Assets: Assets/Menu/moonlit-dock.png, harvest-stone-logo.png, wooden-menu-button.png. Existing PressStart2P font and game icons reused. Source alpha artwork is unchanged; atlas/texture regions exclude generation padding.

Actions: New Town, Continue Your Town, Friends’ Valley, Settings. Existing save existence check, disabled Continue, new-town confirmation, and mode destinations remain. No extra nonfunctional corner buttons added.

Windows OpenGL test: Tests/main_menu_integration.gd, zero failures. Fresh/saved state, confirmation cancellation preserves save bytes, settings, keyboard focus, lobby navigation, and 1920x1080/1024x768/900x600/390x844/844x390 layout checks. Render: Docs/wooden-main-menu.png. Phone dimensions are simulated, not device tests.

Background is a static illustration; clouds and water in the actual game continue using their existing systems.
