# Tree farms and universal proximity

## Audit and preserved behavior
The previous crop influence code repeatedly scanned grid occupancy and source footprints. Ponds used the strongest nearest-source speed bonus rather than passive-water units. Crop placement duplicated timer arithmetic, while natural-tree timers bypassed environmental calculation. Manhattan distance to the nearest occupied footprint cell was correct and is retained. Placement, removal, storage, worker transport and approved recipes remain intact.

Existing crops explicitly reference `Content/Environment/legacy_crop_environment.tres`. This preserves their approved 2×/1.5× nearest-water bonuses and moving-sun shade behavior. New profiles do not inherit these bonuses. Visual shadows are independent of gameplay calculations.

## Tree farms
Tree Farm costs 500 coins, produces one Wood in 20 seconds; Oak Tree Farm costs 1,000, produces one Oak Wood in 60 seconds; Red Oak Tree Farm costs 1,000, produces one Red Oak Wood in 90 seconds. All use existing crop growth, farmer harvesting, automatic regrowth, placement and item-category storage routing. Timber goes to the Woodshed. Natural groves retain their original woodcutter behavior and regrowth times. Four original growth-stage scenes per farm use shared cached meshes.

## Configuration
Attach a ProximityProfile to BuildingData to emit effects. `effect_rings` maps an effect name to an array: index zero is tile ring one. Pond emits `water: [2.0, 1.0]`; a future river could emit `[5.0, 4.0, 3.0, 2.0, 1.0]`. No existing decorative river is changed. Sources use minimum Manhattan distance between occupied footprints, count once, exclude the receiving structure itself and activate when construction completes.

Water and pollution sum across distinct sources. Shade and wind blocking take the strongest source, preventing endlessly stacking overlapping penalties. Custom effect channels are supported. Drinking water is a separate channel emitted by clean-water sources; pond water never replaces a Well for drinking-water recipes.

Attach an EnvironmentProfile to receivers. Configure required_water, water_effect, shortage_behavior (ignore, pause, efficiency), shortage_efficiency, shade/wind/pollution sensitivities, minimum/maximum efficiency and extra_sensitivities. Positive extra sensitivities penalize efficiency; negative ones permit bounded bonuses. Standard channels use their dedicated fields and are not applied twice through extras. Remaining water is max(0, required minus passive minus delivered). Existing worker bucket delivery consumes only the remaining clean-water requirement. No passive water is automatically converted into a speed bonus for new profiles.

Scalar property setters emit Resource.changed automatically. Replacing an effect/sensitivity dictionary also emits it. After editing an array or dictionary in place, call emit_changed() on its resource. Profile resources hold configuration; save files retain building identities, inventory, supplied water and progress, and recompute proximity on load.

## Height and timers
Height classes very low, low, medium, tall and very tall default to zero through four rings. AUTO preserves existing shade defaults. Explicit height defaults use initial shade strength 0.1/0.25/0.5/0.5 for low through very tall and linear falloff; wind uses 0.5 initial strength. Shade radius, shade strength, wind radius and wind strength independently override defaults. Explicit emitter rings remain configurable. These are proposed defaults, not Town Star classifications. Existing receivers have zero new wind sensitivity, so defaults do not silently change production.

The central evaluator samples effects first, applies each configured penalty once, then clamps efficiency. Final time is base time divided by efficiency. Pause is a separate state. Finite positive bounds prevent zero division, negative durations and instant production. Progress uses effective elapsed time; workers and visual movement retain their normal elapsed time. Approved base durations remain unchanged.

## Updates and player information
Grid occupancy signals and resource-change signals update indexed local coverage and invalidate affected queries. Placement, demolition, movement, construction completion and profile changes recalculate nearby receivers. Cached footprint queries prevent whole-map scans every frame. Legacy moving-sun shade updates on half-second changes and only visits affected legacy receivers. Invalid sources are pruned during refresh/load. The inspector shows passive water, shade, wind blocking, pollution, efficiency, adjusted production time and remaining required water. Legacy bonuses are identified explicitly.

## Changed scripts
New: Scripts/World/proximity_system.gd; Scripts/Data/environment_profile.gd; Scripts/Data/proximity_profile.gd; Scripts/Crops/tree_farm_visual.gd.

Integration: Scripts/Crops/crop_influence.gd and crop.gd; Scripts/Data/building_data.gd; Scripts/World/grid_manager.gd and day_night_cycle.gd; Scripts/Buildings/building.gd, wood_tree.gd, production_building.gd, cow.gd, fishing_pond.gd, livestock_water.gd and Placement/building_placement.gd; Scripts/Persistence/save_manager.gd; Scripts/UI/cell_inspector.gd, crop_placement_effects.gd and building_effects.gd. Farmer AI is unchanged.

## Verification and approval decisions
The integration suite covers pond rings and overlaps, multi-tile source deduplication, height and shade falloff, source removal, live profile edits, water shortages, simultaneous effects, all three farm timers and farmer delivery/regrowth, unchanged crops, save/load and a village with over 100 farms. Existing regression suites cover construction, movement, clean water, storage, recipes and UI.

Approval is still needed for final per-crop/tree water requirements, environmental sensitivities, shortage policies, efficiency limits, height/wind balance, future pollution and river values. New tree-farm receiver profiles are neutral until those decisions: their optimal durations are exactly 20/60/90 seconds. Oak Wood and Red Oak Wood currently use provisional sale prices of 10 coins each.
