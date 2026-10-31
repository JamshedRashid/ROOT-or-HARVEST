# Selected KayKit windmill and well — 2026.10.31.3

Replaced the shared Windmill (`mill`) and Drinking Well (`drinking_well`) visuals with the two blue KayKit models selected from the preview collection. This applies to Solo and Friends Valley through the existing BuildingData visual_scene hook. Only the selected models, their mesh buffers, shared texture and included license are copied into live Assets/Models/KayKitVillage; the 35-model preview project remains separate.

The windmill fan is a separate mesh with an authored hub pivot. A cosmetic child script rotates it locally at 0.65 rad/s, including while idle and in Friends manual recipe mode. The tower does not rotate. No animation RPC, save field or economy logic is added. The model is uniformly scaled to 4.5 and the well to 3.6, fitting existing 2x2 and 1x1 grid footprints. An opt-in model metadata flag prevents generic world height stretching while retaining existing terrain grounding. Other models retain their old scaling behavior.

Store/crafting/catalog pictures now use 512x512 transparent Godot renders of the selected models. Existing mill recipes/timers/outputs, prices, construction materials, well water source flag, manual collection, automatic livestock supply, placement IDs, rotation and saves are preserved. The well retains the legacy procedural fallback if visual_scene is absent.

Changed live files: Content/Buildings/mill_data.tres, drinking_well_data.tres; Scripts/Buildings/drinking_well.gd, kaykit_windmill_visual.gd; Scripts/World/world_visuals.gd; Scenes/Visuals/KayKitWindmill.tscn and KayKitWell.tscn; Assets/Models/KayKitVillage (selected glTF/bin/texture/license); Assets/Previews/mill.png and drinking_well.png; Scripts/Multiplayer/valley_network.gd (version). Added focused test and reproducible store-render tool.

## Verification

- kaykit_mill_well_integration: Solo and Friends host/client model presence; independent blade motion with fixed tower and hub; building rotation; unchanged footprint/recipe count/well source flag; matching catalog icon paths; authored proportions; Solo save/reload: passed, zero failures.
- windmill_integration: three original recipes, exact resources and outputs, timers, physical supply and save/reload: passed, zero failures.
- livestock_water_integration: existing Solo livestock well supply, physical bucket delivery, consumed water and save/reload: passed, zero failures.
- friends_livestock_cycles_integration: overlapping feed/water suppliers, manual co-op input, cycle limits, refunds/removal and persistence: passed, zero failures.
- Render tool produced matching transparent mill/well pictures with Windows Godot 4.7.2 Compatibility renderer.

Manual check: restart the editor/game; load existing Solo or Friends village; verify old windmills/wells change appearance without re-purchasing, blades spin, store pictures match, a placed well supplies water and existing mill recipes still work. Mac exports are packaged but no Mac/iPhone/Android hardware runtime testing is claimed.
