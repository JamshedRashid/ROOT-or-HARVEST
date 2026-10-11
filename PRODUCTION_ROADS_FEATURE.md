# Flour, bread, road rules and tree placement — 10 October 2026

Installed in /Users/jamshedrashid/Desktop/lets do it this time/project-harvest. No applicable AGENTS.md was found in the project, workspace or their parent directories. Source changes are backed up under work/backup-before-production-roads; the later tree placement correction has a separate work/backup-before-tree-placement snapshot.

## Production and economy

| Building | Purchase cost | Footprint | Recipe | Batch time | Output sale price |
| --- | --- | --- | --- | --- | --- |
| Wheat Mill | $350 + 12 wood | 2×2 | 2 wheat → 1 flour | 20 seconds | $30 per flour |
| Village Bakery | $450 + 16 wood | 2×2 | 2 flour → 1 bread | 30 seconds | $80 per bread |

Wheat remains $10 each. These are initial Harvest balance choices, not claimed Town Star recipes or prices. One bread ultimately uses four delivered wheat. Mud roads remain $5 + 1 wood.

The Production shop category contains distinct original mill and bakery models and thumbnails. Flour and bread have inventory entries and market cards and use the existing capacity-ten boat trader. The boat retains its original steady movement and 36-second round trip with a five-second hidden phase.

After placement is confirmed, a factory automatically reserves its recipe inputs from inventory once, processes one batch, and credits its output once on completion. Wheat must first reach inventory through the existing farmer harvest/home-delivery flow. Factories do not create or duplicate wheat at the field. Insufficient ingredients cause a readable waiting state. Multiple factories compete for the same available stock rather than consuming it twice.

The selected-building inspector shows the recipe, actual batch progress, remaining time, road status and Pause/Resume button. Pausing retains both progress and reserved inputs. Removing a factory cancels only its current unfinished batch and returns those inputs, plus the usual half building money/wood refund. Finished goods are not refunded a second time. Tentative factories never consume inputs; existing factories wait while a placement session is pending so recipe transactions can be saved consistently.

Ingredient reservation and batch completion save the inventory and batch state together. A failed reservation save returns its ingredients; a failed completion save keeps the batch for retry and retracts the unsaved output. Normal partial-batch saves and reloads were verified without repeated consumption or repeated outputs.

## Roads and placement sessions

All actual buildings need at least one orthogonally adjacent road tile along their complete footprint perimeter: farmer, woodcutter and dairy homes; cow and goat sheds; the storehouse; mill; and bakery. Diagonal roads and roads inside a footprint do not qualify. Only local adjacency is required; the road need not connect to a global road network.

Crops, all three tree types, ponds and roads are exempt. They can be placed on valid clear cells without an adjacent road. Occupied footprints, farm boundaries and necessary non-walkable entrance/pickup restrictions still apply. Roads are walkable and may cover an empty doorway/pickup tile, including beneath a standing worker.

Shop cards state the road requirement and footprint. Placement previews are green or red using the same validation as the eventual click and give specific reasons for blocked tiles. Add more opens the shop during an existing placement session, allowing a road and its buildings to be placed together. Confirm rechecks every pending building before activating the complete session. Cancel removes the entire session and fully refunds its money and wood.

The last supporting road of a non-exempt building cannot be removed, including support for a pending building. A confirmed building needs a confirmed replacement road before its old supporting road can be removed: a tentative replacement does not count, since cancellation would otherwise leave the building stranded. Removing a non-supporting road retains the ordinary half refund.

## Existing towns and saved progress

New towns receive four free starter road tiles beside the initial homes and cow pickup; the initial money and wood supply remain unchanged.

Older saves without road-rule metadata are backed up as .road-rules-backup before migration. Required buildings that already lack roads receive a persistent per-building legacy exemption. They retain their coordinates, worker/cargo or milk state, and continue working. This exemption is shown in the inspector and is not granted to new purchases. Older buildings that already have a supporting road follow the normal support-removal rule.

The save format is now version 5, with road-rule metadata, per-building legacy exemptions and production batch snapshots. Recipe snapshots retain the reserved inputs, output, quantity, duration, elapsed progress and enabled state. Old inventory receives zero flour/bread entries. Existing map dimensions, worker deliveries, crops, livestock and boat states remain supported.

## Tree placement correction

The reported one-side tree issue was reproduced across building footprints and camera angles. Tree footprints were correctly one tile and road-exempt. The unintended blocking came from visible-mesh picking: a roof overlapping a clear-ground pixel took priority and clamped the click into the existing building footprint, while the placement preview had shown the clear tile.

Placement-mode clicks now target the same ground plane and tile as the preview. Roof overlap no longer diverts a purchase into building selection. Ground targeting does not depend on a short physics ray or on road colliders. Normal selection and removal still pick visible building meshes.

Actual home entrances and the cow/goat milk pickup tile remain protected against trees or other obstacles. The preview names the reserved entrance or pickup instead of silently failing. An additional unnecessary restriction was corrected: a walkable road no longer gets rejected merely because it crosses an entrance or a worker stands on the tile.

## Verification

All nine integration suites passed with zero failures after the final tree-placement correction:

- production/roads: exact recipes, batch quantities, insufficient ingredients, competing mills, partial and completed saves, Pause/Resume, bread sale, reserved-input refunds, all building requirements and exemptions, four footprint sides, diagonal rejection, shared road/building sessions, support removal, failed confirmation, legacy migration and road-aware placement after four camera rotations.
- tree placement: 936 clear perimeter placements and 120 reserved entrance/pickup cases across three tree types, eight building types and eight camera angles. The test includes 84 roof-overlap cases that failed before the fix and now pass, plus exact refunds, walkable road placement beneath a standing worker and saved-layout checks.
- delivery, boat/shop, inspector, map/camera, desktop controls, selection and continuous world: the existing gameplay and 36-second boat cycle remain verified.

Desktop and 390×844 phone production shop and inspector renders were inspected. Model thumbnails are rendered from the actual Godot models rather than placeholder diagrams. Test and preview saves are isolated; the player's save was not overwritten during verification. Existing Godot shutdown resource-cleanup warnings remain in some test runs.

## Limits

Factories process automatically from the shared inventory and credit outputs directly at the workshop. No new factory couriers, fuel, wages, power or offline-time simulation were introduced. Batch progress advances while the game runs and resumes from saved progress when reopened. Initial prices and timings may need balancing after playtesting. Exact Town Star parity is not claimed; the user's stated road rules control this implementation. Physical phone/trackpad playtesting and performance benchmarking were not performed.

Restart an already-running game to load the new scenes/catalog.

Current previews: production-shop-desktop.png, production-shop-phone.png, production-mill-desktop.png, production-mill-phone.png and production-market-desktop.png.
