# Placement, visual stability and gameplay audit

The save-and-continue update was completed and pushed first in `1bb6b13`. This follow-up keeps that save format, account identity, transaction validation and backup system intact. Shared gameplay fixes apply to both Solo Village and Friends’ Valley; the new save/continue menus remain Friends-only.

## Findings and fixes

### First placement and frame spikes

The placement probe separated scene creation CPU time from the first rendered frame. Expansion crops generated all four detailed procedural growth stages synchronously in `_ready`, including many temporary meshes and a final merge. The catalog already holds the PackedScenes; repeated disk loading was not the main CPU cost in this probe. First rendered frames also had occasional large costs, distinct from scene creation.

All 72 existing expansion crop stages are now baked from their original procedural code into compressed ArrayMesh resources. Stages instantiate the cached mesh directly. This is an exact geometry cache, not replacement artwork: the regression compares every stage’s vertices, normals, bounds, surface count and index count against procedural generation. The cache is about 12.4 MiB, loaded through existing scene references. Rebuilding it is supported by `Tests/bake_crop_meshes.gd`; retain the shared `surface_noise.res` source texture. Procedural fallback remains available for authoring.

The shared model helper reuses one captured copy of the original noise texture instead of generating an identical threaded texture for every model. Verified stale catalog UID metadata was removed while retaining the same resource paths. Crop updates now skip unchanged stages and cancel obsolete growth tweens.

Windows OpenGL measurements, Intel UHD Graphics 770 (scene-creation CPU time, milliseconds):

| Crop | Before, first creation | Final, first creation |
| --- | ---: | ---: |
| Clover | 104.2 | 1.3 |
| Meadow | 75.9 | 1.8 |
| Pumpkin patch | 322.4 | 1.4 |
| Banana tree | 30.9 | 1.6 |

These timings measure `SaveManager.create_building`, not an entire network transaction or disk save. First rendered frame costs vary with renderer/driver caches. The final probe’s first frames were approximately 3–34 ms; the original probe had an Artisan Bakery first frame of 319 ms. This is not proof that every hardware/driver cold shader path is eliminated. The reported 10–15 second freeze was not reproduced on this machine.

Combined world load/initialization was approximately 1.49 seconds in the original probe and 1.52 seconds in the final probe; the fix does not move a multi-second warm-up into startup. A separate 120-frame live-village sample at 1280×1000 measured about 97 FPS, median 7.3 ms, 95th percentile 28.5 ms, maximum 43.2 ms. This short local sample is diagnostic, not a universal FPS guarantee.

### Building scale flicker and multiplayer rebuilding

Previously every layout change called the complete save loader on the replica, destroying and recreating all buildings. The atmosphere then reapplied tall proportions on its next half-second poll. That caused a visible short-building interval whenever another object was placed, plus unnecessary worker and mesh reconstruction.

Replicas now reconcile layout keys and preserve unchanged building instances, workers, meshes and transforms. Only added, removed, replaced or rotated objects are recreated. The initial snapshot and legacy/unknown-content fallback still use the migration-aware loader. Building proportions and tree ground alignment are applied synchronously during creation and construction completion. Rotated rectangular structures use their original local footprint for visual sizing.

Unchanged construction snapshots no longer rebuild scaffolding or emit occupancy changes. Replica inventories emit notifications only for changed balances/resources instead of repeatedly refreshing the hidden Solo interface for every unchanged item. In the small fixture this reduced incremental snapshot application from approximately 60–66 ms to 3–5 ms.

### Walkable ground cover

Content explicitly marks meadow, clover, lettuce, strawberry beds, garlic beds and clay fields as walkable ground cover. Both player controllers and worker navigation use the shared walkability rule. Construction sites remain solid. Placement occupancy, purchase costs, harvest behavior and ownership are unchanged; walking through vegetation does not permit overlapping construction. Trees, bushes with solid crops, walls and buildings retain their existing blocking rules.

### Visual correctness

A rendered review exposed striped self-shadowing on thin crop beds. A shadow-off comparison isolated it to lighting. A normal probe measured the shared bevelled beam’s top normals pointing inward/down (average Y approximately −0.93). Correcting triangle winding makes top normals point up and bottom normals down. The crop cache was rebuilt after this correction. The same fix improves shared building surfaces without changing their silhouette, coordinates, colors or art style. Shadows remain enabled. A regression asserts outward normals.

The generated sky now uses the filter intended for a sky that changes every frame, rather than the automatic incremental high-quality filter selected by custom uniforms. This follows [Godot’s Sky process-mode documentation](https://docs.godotengine.org/en/stable/classes/class_sky.html). Generated sky references are detached during scene teardown. Day/night timing, weather synchronization, camera choices and village design are preserved.

![Rendered check with shadows enabled](Previews/placement-stability.png)

## Validation

The full integration suite covers placement/removal, harvest/regrowth, roads and construction, recipes and production, navigation/cameras, inventory clicks and drag/drop, shops, wallet/bank calculations, transactions, saves, room isolation, host restart/reconnect, multiplayer synchronization and stability stress. New targeted checks cover unchanged replica instance identity/scale, low-cover movement with retained occupancy, synchronous completion scaling, all cached crop geometry, and outward mesh normals.

An initial run found a stale-reference error in the shared test click helper: it waited while a hotbar slot was legitimately replaced, then tried to read the old control. The helper now settles scrolling only for lobby text fields and captures button screen coordinates before waiting. Real rendered inventory/hotbar, lobby input and placement tests pass after the correction. Repeated runs also exposed two older tests that deleted only a fixed fixture’s primary file: the new backup loader correctly restored their previous fixture, so the tests tried to place duplicate objects. Those economy/isolation tests now use unique room IDs and clean up only their own new files, including backup generations.

Automated sessions are explicitly tagged and hidden from the normal Continue list. Test UIs use temporary join histories and remove only their own history files on exit. Existing saves, including untagged historical fixtures, are retained. The separate-process test runner marks its server as a test session.

Final verification: all 67 integration checks passed across the complete run and corrected-fixture reruns (the complete run was 66/67 before the economy fixture correction). Godot editor import/script validation passed. Separate ENet process groups with 2, 3, 4, 5 and 6 clients, full-room rejection and clean disconnects passed; a further 2-client run verified the new isolated-test-server flag. Rendered lobby input, inventory clicks, placement and save/continue tests passed. Negative save-failure tests deliberately emit write-error logs. No physical Mac was available. OpenGL multi-world save/reopen testing still produces a few texture cleanup warnings at renderer shutdown despite successful assertions; their engine/driver cause is unresolved. Single-world rendered placement validation does not produce those warnings. This audit does not claim that all possible future clicks, GPUs or village sizes are crash-free.

Key changed files:

- `Scripts/Multiplayer/Client/valley_client_ui.gd`, `valley_replica.gd`: incremental layout synchronization.
- `Scripts/Persistence/save_manager.gd`: immediate proportions and optional inventory notification deltas; default Solo load notifications remain intact.
- `Scripts/Buildings/building.gd`, `Scripts/World/world_visuals.gd`, placement script: construction/transform stability and grounding.
- `Scripts/Characters/farm_work.gd`, `Scripts/Data/building_data.gd`, six crop data files: explicit walkable ground cover.
- `Scripts/Crops/crop.gd`, `village_crop_visual.gd`, 72 expansion stage scenes, `Assets/Generated/Crops/`: cached original art and stable growth transitions.
- `Scripts/Visuals/village_model_tools.gd`, `Scripts/World/world_atmosphere.gd`: correct normals, shared texture and dynamic sky handling.
- New profile, mesh-cache, mesh-normal and placement-stability scripts under `Tests/`.

## Final Windows/Mac check

1. Pull the same commit on both computers and let Godot finish importing. Start a new named Friends village on Windows; join from Mac using the host’s LAN IPv4 and room code on the same Wi-Fi (UDP 24777).
2. Place each crop/building type for the first time and again. Check for pauses while selecting, clicking, confirming and receiving the host update. Pay particular attention to clover, meadow, pumpkin, banana and Artisan Bakery.
3. Keep a tall structure in view while the other player adds/removes crops and roads. It should retain its height continuously, without resetting worker animation or other unrelated buildings.
4. Walk over clover, meadow, lettuce, strawberry, garlic and clay tiles. Confirm trees/buildings remain solid and another object cannot occupy a planted tile.
5. Test movement and camera turns, inventory selection/drag/drop, harvesting, buying, selling/boat return, banking, rotation/relocation and production. Check thin beds at several sun angles for shadow striping.
6. Close and continue the hosted village, then rejoin from saved history. Verify buildings, crop/production progress, inventory, profession, wallet and bank without duplicate items or grants. Repeat placement in Solo and verify its existing save still loads normally.

Record the exact object, mode, graphics renderer and hardware if a cold first-use freeze remains. Retain saves and identity files; do not reset them to test.

## Tree-farm grounding and remaining GPU readback (2026-10-19)

An existing village had tree-farm building roots saved at Y=0, while all three visual profiles used a fixed -1.7 local offset intended for a root at half the preview height. This buried their lower geometry. Tree-farm profiles now explicitly mark their stages as ground-rooted. The normal world-visual finalization aligns each stage origin to FarmWork's actual ground height after placement/load, including replicas, instead of assuming a particular saved building root height. Growth sizes, world/grid coordinates, saved progress and art assets are preserved. Other crop profiles keep their existing offsets.

`Tests/tree_farm_ground_integration.gd` verifies pine, oak and red-oak models at root heights 0, 1.7 and -0.5, all four growth-stage origins, save/reopen and the multiplayer replica. It passes headless and with Windows Direct3D 12. The fix applies to both modes through their existing shared tree profiles; it does not rewrite player saves.

The renderer test also exercised another synchronous readback path: PrimitiveMesh.get_mesh_arrays delegates to surface_get_arrays in [Godot's implementation](https://github.com/godotengine/godot/blob/master/scene/resources/3d/primitive_meshes.cpp). Procedural crop cylinder/sphere pieces now generate and cache their CPU vertex/normal/UV/index arrays directly from their existing shape dimensions and segment counts. No intermediate piece is uploaded or read back. Final material surfaces and the established complete-model cache are retained.

Final verification: all 77 integration/stress suites passed across the full run and targeted reruns. The removal fixture now waits for both the replicated removal and its matching bank balance, the legacy action-board test uses the unified confirmation label, and the distance stress fixture pauses outgoing movement while injecting a server position. Godot editor import/script validation passed. Windows Direct3D 12 verified both owner-only interactive removal/reconnect/Continue and tree grounding across save/reopen/replication. Physical Mac LAN testing remains unverified.
