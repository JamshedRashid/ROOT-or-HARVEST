# Continuous Harvest world — 10 October 2026

Installed in the existing Godot project at `/Users/jamshedrashid/Desktop/lets do it this time/project-harvest`.

## Landscape and playable boundary

The 32×32 buildable clearing now sits within continuous grassland, with surrounding low-poly trees, shrubs, gentle mounds, small village huts and decorative field strips. Narrow perimeter paths and the river mark the town boundary. The former bare board edge against an empty background is removed.

Scenery is decorative: it has no building occupancy, resource jobs, shade influences or placement collision. Building placement remains confined to 1,024 town cells. Existing buildings and their world/grid coordinates are preserved.

Grassland and river extend far beyond the view. Camera limits prevent reaching their distant ends. This is a finite scenic world that creates an endless impression within supported camera controls, not unlimited buildable land. Trees, reeds and ripples use batched meshes to avoid thousands of independent scene nodes.

The orthographic isometric camera, full orbit, quarter-turn stops, pan and zoom remain. Maximum zoom now also has a scenery-safe ceiling. Desktop and phone fit-to-town views continue to work. Neither the chosen 32×32 expansion nor the camera values are claimed as a verified exact Town Star specification; see `map-camera-report.md` for research limits.

## Trader journey

The wooden pole boat loads at the dock, sails slowly into a covered timber-and-thatch river passage, stays explicitly hidden for five seconds, then returns empty. The passage naturally conceals its turnaround even when a wide camera view includes the endpoint. This preserves the short trip without fast distant transit or several-minute waits.

Current cycle: **2 seconds loading → 14.5 seconds departure → 5 seconds hidden → 14.5 seconds return**, 36 seconds total (five seconds longer than the earlier 31-second cycle). Movement uses the original constant speed of 3.75 world units per second. Payment occurs once at 21.5 seconds, after the hidden phase. Capacity remains 10 with quantities of 1–10.

The existing trade states are retained. New motion-profile checkpoints save short-route progress. Earlier long routes migrate once and cap their distance to the covered passage while retaining cargo, inventory and payment state. The scenery is deterministic and regenerated rather than saved as thousands of records. Verification uses isolated saves.


## Verification

The final boat update passed three relevant integration suites with zero failures: delivery, boat/shop and continuous-world. Earlier map/camera and inspector suites passed when the scenery expansion was installed.

The current checks verify scenic coverage at all four viewport corners across desktop, phone and ultrawide resolutions, 24 orbit angles and pan bounds at maximum zoom; constrained placement; batched scenery; physical concealment under the river passage; five-second explicit invisibility; hidden-stage reload; empty return; exact 36-second simulated timing during camera changes; and repeated reloads without duplicate payments or lost inventory. Physical-device testing and a formal device-performance benchmark were not performed.

Current approach and concealed-endpoint renders were inspected. Existing Godot shutdown resource-cleanup warnings remain in some test runs. The final changed files were backed up under work/backup-before-boat-short-cycle.

Current previews: boat-short-overview.png, boat-short-passage.png and boat-short-covered.png. Earlier continuous-world screenshots predate the river passage.

## Boat speed update

The final trip is fixed at 36 seconds, including five seconds explicitly hidden, with original steady movement speed and a covered river passage concealing the turn. This supersedes earlier accelerated, eight-minute and camera-dependent travel timings. See boat-speed-report.md for timing, save migration, verification and limits.
