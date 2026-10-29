# Friends' Valley animal co-op update — 2026-10-30

Source version: **2026.10.30.4**. This update implements the supplied 19-section requirements and the additional supplier preview, cycle-reset, and reopening-save checks. No native dependencies or new external assets were added.

## Behavior

- Cow, goat and chicken reserve **1 feed + 1 water** together for each cycle. Sheep and turkey reserve **2 + 2**. Existing timers and products remain unchanged, including wool and turkey meat. Completed products are collected directly; collecting resets the requirements and the per-supplier cycle ledger. Nothing starts again without fresh inputs.
- Any profession can contribute held `animal_feed` or `well_water` to another player's animals. Existing profession watering tools also work. Host range, item ownership, construction, cycle capacity and request-ID checks remain authoritative. Duplicate and competing requests cannot spend beyond the remaining requirement. Harvest permissions remain unchanged.
- A feed mill connects to the nearest three operational, road-connected farms, with deterministic grid-coordinate tie breaking. Default range is adjacency or one empty grid cell, measured between footprints. A mill gives each connected farm at most one feed per cycle, **withdrawing real finished feed** from its existing output buffer or completed personal production orders. Corn recipes, production time, and manual collection of leftover feed remain available. Empty mills deliver nothing.
- A drinking well connects to up to three farms within three grid cells of their footprint edges. Existing wells have no generated-water inventory: their existing manual and worker paths already draw directly from the source. Automation uses that same source behavior. Two wells or mills can each contribute one unit; manual inputs fill the same remaining requirement.
- `BuildingData.animal_supply_radius` configures coverage (`-1` selects the defaults). Edge distance 1 is adjacency; 2 allows one empty cell. `animal_supply_limit` is configurable from 0 to 3. Connections are derived from the live layout; per-cycle grants are saved on the recipient, preventing repeated delivery after reload or reconstruction at the same cell.
- While placing a mill or well, colored links and labels identify the exact farms selected by the host's allocation function. Orange links indicate an invalid placement. Connections show service eligibility; an empty feed mill still needs processed feed before it can deliver.
- Floating feed/water artwork shows **remaining** quantities, then production percentage/time and a ready-product icon. Shared changes publish promptly through the existing reliable world snapshot channel.
- Animal recipe menus are removed. Existing saved manual orders retain their original menu until their ingredients/products are collected or cancelled, preserving older paid progress. Other businesses retain recipe menus.
- Friends' Valley uses articulated sheep, turkey and chicken models, bounded movement, head dips, pecking/grazing and feed-arrival reactions. Chicken boxes are replaced with a fenced walking area. Sheep egg-like props become hay bales. Existing cow/goat models and animations are reused, with bounded paths and feeding reactions. The original Solo animal models and presentation paths remain available separately. Animation is local presentation; clients cannot run production.
- Benches retain two fixed seat positions, now with explicit per-seat facing, exact seated transforms, protected host yaw, and fallback to the other free seat. Movement/F still stands up; occupied seats cannot overlap.
- Trade Depot mouse clicks test visible boat/person triangles or individual dock planks. Water, shore and plank gaps do not activate the depot. F retains its existing proximity interaction.
- Friends' Valley terrain tiles receive enclosed side/bottom geometry using the same collision mesh. The cave's back is closed with visual, physics and authoritative walking bounds. Solo retains its previous terrain shell.
- The existing TAB, released-cursor store selection, click-position crop preview, repeated placement and cancellation paths were retained and regression tested.

## Changed source files

No existing scene files or textures were replaced.

| Area | Files |
| --- | --- |
| Animal cycles and automation | `Scripts/Multiplayer/valley_livestock.gd` (new), `Scripts/Buildings/building.gd`, `cow.gd`, `production_building.gd`, `Scripts/Data/building_data.gd` |
| Co-op care and fixed-product routing | `Scripts/Multiplayer/valley_tools.gd`, `valley_manual_production.gd`, `Client/valley_interaction_guide.gd`, `valley_game_interface.gd` |
| Saved and replicated cycle state | `Scripts/Persistence/save_manager.gd`, `Scripts/Multiplayer/Client/valley_replica.gd`, `valley_client_ui.gd` |
| Resource indicators and preview | `Scripts/UI/livestock_water_marker.gd`, `Scripts/Multiplayer/Client/valley_supply_preview.gd` (new) |
| Models and animation | `Scripts/Visuals/friends_pen_animal.gd` (new), `Scripts/Buildings/village_expansion_visual.gd`, `Scripts/World/world_visuals.gd` |
| Seating and compatibility version | `Scripts/Multiplayer/valley_network.gd`, `Client/valley_controller.gd` |
| Depot and terrain | `Scripts/Economy/trade_boat.gd`, `Scripts/World/world_terrain.gd` |
| New integration tests | `Tests/friends_livestock_cycles_integration.gd`, `Tests/friends_bench_depot_integration.gd` |

The existing feed/water/product icons, procedural modeling helpers, cow/goat meshes, grid, production recipes, save transaction system, inventories and networking were reused. New models are procedural GDScript geometry, not downloaded or AI-generated bitmap assets.

## Validation performed

Godot **4.7.2**, Windows. Integration tests use real loopback networking and isolated save directories, not two physical computers.

| Test | Result |
| --- | --- |
| New livestock cycles integration, headless and Windows OpenGL compatibility rendering | PASS |
| New bench/depot integration | PASS |
| Existing mouse placement integration, headless and Windows rendered | PASS |
| Existing Solo controls parity integration | PASS |
| Existing Valley economy integration | PASS |
| Existing shared storage integration | PASS; Solo save remains byte-for-byte unchanged |
| Existing profession/removal integration | PASS |

The livestock test covers all five requirements/products, rejection of excess inputs, progress preservation through disk reload, direct collection/reset, no unpaid next cycle, deterministic three-farm allocation, overlapping suppliers, actual corn processing, manual remainder collection, save-failure rollback, cross-owner/cross-profession delivery, duplicate RPCs, simultaneous last-slot competition, and remote replication. Rendered checks also exercise the placement preview and produce model screenshots. The deliberate failed-save test prints `Could not write farm save`; its rollback assertion passes.

The bench/depot test checks all eight seats from four approach directions, exact host positions/facing, direct plank/person hits, rejection of water and plank gaps, and the cave rear walking boundary.

## Windows-host / macOS-client acceptance checklist

1. Export/install the same **2026.10.30.4** source on both devices. Back up an existing village, host it on Windows, and join from macOS. Check personal wallets, bank, professions and inventories before changing anything.
2. Place a mill next to four nearby farms. Confirm the preview connects exactly three in a stable order, with a one-cell gap allowed and farther farms excluded. Supply two corn through its existing recipe, wait for processing, and verify that automatic deliveries reduce real finished feed. Manually collect the remainder; total feed must equal production.
3. Place wells with overlapping three-cell coverage. Confirm each services at most three farms, each contributes one water per cycle, and two wells can complete sheep/turkey water. Confirm manual well collection still works.
4. Have a Farmer or Woodcutter and a Dairy Farmer deliver feed/water to the same sheep/turkey farm. Mix one automatic and one manual unit. Both players should see the remaining counters change. Simultaneously click the final slot: only one item should be charged. Extra clicks and empty inventories must not spend anything.
5. Verify cow/goat/chicken start at 1+1 and sheep/turkey at 2+2, preserve their original production timers, and produce the intended products. Collect, verify fresh requirements, and confirm no second cycle begins without new inputs.
6. Save partway through a cycle and after a partial automated contribution. Close and reopen the host, reconnect the Mac, and check the same progress, stock and supplier grants without a second charge or duplicate grant. Repeat with an older village containing paid manual animal orders; finish or cancel those orders first.
7. Watch hungry, fed and ready animals from several angles for walking, turning, eating, pecking and idle motion. Check enclosure boundaries, shelter clearance, animal separation, hay props and floating indicators while rotating buildings/cameras.
8. Approach each bench from front/back/sides, press F, and verify outward facing and seat height. Sit two players together, attempt another seat request, then stand using F or movement. Confirm both devices agree.
9. Click visible boat, boatman and dock boards; verify Trade Depot opens. Click water, shore, land and board gaps nearby; it must stay closed. Complete a normal trade.
10. Inspect mountains from low, elevated and rotated cameras. Walk along hills and cave rear/walls; check no open terrain backs, entry through the rear wall or camera penetration.
11. On each client, test TAB capture/release, Store → crop preview → valid left-click placement, repeated placement, invalid placement, Done/Cancel, right-click/Escape, backpack clicks and camera changes. Confirm only the placing player's wallet is charged.
12. Open Solo Village and check its original animals, saves, tools, stores and controls.

## Limits

- No macOS hardware run, mixed-device LAN session, signed macOS export, or new distributable build was performed. Windows rendered tests used OpenGL compatibility; Metal/Vulkan require device validation.
- Existing paid animal orders remain accessible during migration. Confirmed animal-building removal now settles them automatically, returning waiting/cancelled inputs and completed products to their owners. New animal orders cannot be created.
- Visual QA includes generated Windows screenshots and automated collision checks; extended player testing of every mountain/camera angle and every dense farm layout remains manual.
- This is a source update. Existing packaged game binaries must be rebuilt to include it; all peers must use the matching version.
