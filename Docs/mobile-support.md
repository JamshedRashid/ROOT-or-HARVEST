# Mobile support

Version 2026.11.03.9 uses the existing Solo and Friends’ Valley gameplay paths with a shared mobile runtime. Native Android and iOS enable it automatically. Run Godot with `--resolution 844x390 -- --mobile-preview` or enable the advanced project setting `friends_valley/mobile_preview` for desktop preview. Use a touchscreen or injected touch events to exercise multitouch in preview.

Friends’ Valley has an independent left joystick, right-side camera drag and pinch zoom, and contextual actions for tools, harvest, feed, water, collection and seating. Solo retains its map camera pan, zoom and rotation, with touch controls for its existing walk mode. In either mode, touch and drag to aim a placement, then use Rotate, Confirm or Cancel. Friends’ Valley validates rotation and the footprint through the existing host purchase transaction. Existing-building rotation and relocation are separate actions in the hold menu.

Mobile layouts use landscape safe areas, compact store grids and larger interaction targets. Graphics options persist independently of desktop defaults and include 30/60 FPS, render scale, existing quality settings, camera sensitivity and joystick size. Lower quality limits shadows and rain particles. The existing save manager saves on app pause where it has authority. Solo and hosted villages keep using the existing user storage.

## Android

Install matching Godot 4.7.2 export templates, OpenJDK 17 and the Android SDK packages from the official guide. Configure the Java and Android SDK paths in Godot Editor Settings. Use the existing Android preset and Export With Debug enabled, or create builds/android and run `godot --headless --path . --export-debug Android builds/android/FriendsValley-debug.apk`. Enable USB debugging, connect and authorize your device, then run `adb install -r builds/android/FriendsValley-debug.apk`. Use a separate release signing configuration for distribution. The Windows export attempt was blocked by missing Android templates, Java and SDK tools.

[Godot Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)

## iPhone

On the M2 Mac, install Xcode and matching Godot export templates, and select the Xcode developer tools. Open the existing iOS preset, enter your Apple Team ID and confirm the existing bundle identifier belongs to your team. Export the Xcode project, open it in Xcode, select your team in Signing & Capabilities, connect the iPhone, select it as the run destination, enable Developer Mode if prompted and run. An iOS export and device build remain pending. The iOS preset excludes the Opus add-on while its native iOS library is unavailable. To enable voice, build the library with Tools/Build/build_ios_opus.sh on macOS, verify the add-on library mapping and remove the preset exclusion.

[Godot iOS export guide](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html)

## Verification

Windows Godot tests passed for simulated Solo touch placement and reload, Friends’ Valley multitouch, desktop mouse placement, rotated footprint replication and wallet validation, barn purchases, seating, livestock and Friends’ Valley save/continue. The animal automation suite has two assertions about empty chicken coop requirements that fail identically on the previous version. Rendered preview started at 844×390.

On each physical phone, test landscape safe areas and keyboard entry, then start and continue Solo. Test pan, pinch, rotation, tool selection, crop harvest, shop and inventory scrolling, and placement confirmation and cancellation. Background the app, resume, and verify persisted progress and released input. Profile performance and battery with a mature village on each preset.

For Friends’ Valley, use the same version on all devices. On Wi-Fi, use the host’s reachable address and room code with UDP port 24777 by default. Allow local network access on iPhone and keep the host in the foreground. Remote joins still depend on a route to the existing host or server. Test all requested Windows, macOS, Android and iPhone pairings, including mobile hosts. Verify each profession, purchases and wallet deductions, concurrent feeding and collection, seating, Trade Depot, reconnects and state after rejoining. Native permissions, layout and all physical cross-platform combinations remain unverified.

## Changed files

- `Scripts/Buildings/Placement/building_placement.gd`
- `Scripts/Characters/town_player.gd`
- `Scripts/Mobile/mobile_runtime.gd`
- `Scripts/Multiplayer/valley_network.gd`
- `Scripts/Multiplayer/valley_personal_rules.gd`
- `Scripts/Multiplayer/Client/valley_building_actions.gd`
- `Scripts/Multiplayer/Client/valley_client_ui.gd`
- `Scripts/Multiplayer/Client/valley_controller.gd`
- `Scripts/Multiplayer/Client/valley_game_interface.gd`
- `Scripts/Multiplayer/Client/valley_interaction_guide.gd`
- `Scripts/Multiplayer/Client/valley_store.gd`
- `Scripts/Multiplayer/Client/valley_touch_controls.gd`
- `Scripts/Multiplayer/Requests/valley_job_requests.gd`
- `Scripts/Persistence/save_manager.gd`
- `Scripts/UI/in_game_settings.gd`
- `Scripts/UI/main_menu_presentation.gd`
- `Scripts/UI/solo_inventory_view.gd`
- `Scripts/UI/village_hud.gd`
- `Scripts/UI/village_layout.gd`
- `Scripts/UI/village_menu.gd`
- `Scripts/UI/village_ui.gd`
- `Scripts/World/camera_pivot.gd`
- `Scripts/World/world_atmosphere.gd`
- `Scripts/Mobile/mobile_runtime.gd.uid`
- `Tests/solo_mobile_placement_integration.gd`
- `Tests/solo_mobile_placement_integration.gd.uid`
- `Tests/friends_touch_integration.gd`
- `Tests/friends_mouse_placement_integration.gd`
- `project.godot`
- `export_presets.cfg`
- `Docs/mobile-support.md`
