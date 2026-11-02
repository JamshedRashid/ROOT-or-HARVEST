# Prop seats and held tools — 2026.11.02.7

- One native oar held higher at approximately 45 degrees; smooth rowing remains cosmetic.
- Both axe skins carry forward in third person; first-person blade faces downward independently.
- Axe switches are visible in All and Tools for Woodcutters, and in Solo Store.
- Stool and scarecrow player collision and selection outlines follow model bounds, rather than the whole reserved grid cell. Grid placement reservation remains one cell for save compatibility.
- Scenic bench collision follows the wooden seat. Two fixed seats remain authoritative.
- Farm stools have one host-validated F seat shared by all professions. Movement/F stands; occupied stools reject another player; removal releases occupants. Stool transforms are resolved from saved grid positions on each world, including save/load.

Validation: Godot OpenGL local host/client tests for rowing/styles, axe purchase/switch/save, fitted prop collision/stool occupancy/removal, bench facing/dock clicks, store layouts. No Mac/phone hardware testing.

Manual checks: In either village place a stool and scarecrow; walk closely beside each, try walking through each. Press F beside stool, then F/WASD to stand. With two clients try the same stool. Switch both axes in All/Tools and inspect first/third-person chopping. Watch one raised oar during a boat trip. Save/reopen and repeat stool seating.

2026.11.02.8: Stools retain the player’s pre-sit facing, snapped to the nearest 90-degree direction. The host keeps that facing while seated. Solo uses the same quarter-turn behavior. Bench anchors remain fixed. All four directions pass the real local host/client stool test.
