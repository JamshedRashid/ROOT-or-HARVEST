# What Remains — shared world and atmosphere upgrade

Implemented in the existing Godot project on `main`, 18 October 2026. Both Solo Valley and Friends' Valley use the same upgraded base scene. No new Godot project was created.

## What is playable

- The original village grid, inventories, professions, stores, construction, production, personal wallets and village treasury remain in place.
- Houses/workshops/storage structures are measured from their actual mesh bounds, made taller and constrained horizontally to their existing footprints. Existing placement origins and saved grid coordinates are retained. Crops are excluded. Mature wood trees now reach roughly 8–12 world units, with deterministic height variation.
- Woodsheds and storehouses show staged visible stock. Silos have an exterior grain sight-glass. Five states, including empty, derive from the existing pooled inventory's real occupancy/capacity; there is no decorative second inventory. Construction visibility and reloads are covered by tests.
- Players can leave the village and explore western woodland/trails, northern hills and mountain approaches, a walk-through rock cave, a waterfall/stream and viewpoints, southern countryside and decorative surrounding farmland. The eastern harbor opens onto an animated ocean. Walking remains bounded to roughly 250 × 380 world units of land; the ocean/backdrop extend farther visually. No islands were added. Placement and worker job navigation stay in the original village grid.
- The sky has moving clouds, warm dawn/dusk colors, a sun, moon, stars and a subtle galaxy band. Existing day/night gameplay calculations are reused; ambient mist, distance fog, night windows and subtle moon shadows add atmosphere.
- Random sunny/cloudy/rainy/storm intervals are saved with the world. Rain transitions gradually and affects particles, wet ground/roads, puddles, sound and water movement. A small rain growth benefit is capped at 10%; existing proximity/influence rules and resource costs remain unchanged. Storms have scheduled lightning and delayed thunder. A lightweight rainbow can appear after some wet-to-clear transitions.
- Small shooting stars, rarer bright meteors and very rare showers use saved event parameters. Brief effects are scheduled 2.5 seconds ahead so the standard host snapshot can reach clients before the event begins. No new story comet, ending or plot reveal was introduced.
- The ocean and existing river use an animated wave/ripple shader with shoreline foam and changing light/weather. The existing boat model follows a cosmetic ocean leg, rocks, leaves its existing wake, shrinks/fades into distance and returns. Trading state, shipment capacity, timing and once-only settlement are retained. Distant boats cannot be selected through scenery. Clients animate between authoritative boat snapshots without settling trades.
- Twelve lightweight ambient birds have five color/species variants: sparrows, crows, pigeons, kingfishers and gulls. They use tree crowns, rooftops, a river perch and dock posts, with timed flights, rests, quiet intervals and local approach responses. Night/storm activity is reduced. Wing motion is not networked.
- Four scenic benches provide eight sitting places, including paired places for friends. F sits/stands; movement releases a seat. The host checks proximity and exclusive occupancy. Disconnect releases the reservation. Existing camera options and saved mouse-lock/follow preferences remain available.
- Original synthesized wave, rain, wind, waterfall/stream, bird, thunder, harbor, animal, footstep and interaction sounds route through SFX, with spatial sources where appropriate. Music and SFX each have an independent saved volume and enabled toggle. Existing local music remains in charge when available; an original small fallback musical sketch plays otherwise. The hidden host room emits no duplicate ambience.
- Low/Medium/High world quality controls reduce cosmetic birds, rain, puddles/rainbow and shadows without changing terrain, economy or networking.

## Phase coverage and limits

| Requested phase | Implemented approach / remaining boundary |
|---|---|
| 0 Inspection | Existing main scene, Solo/replica flow, controllers, mesh helpers, grid, pooled storage, boat, day/night, settings, save schema, networking, tests and Git inspected before editing. |
| 1 Scale | Mesh-bound-based height adjustment and constrained width, unchanged footprints/origins, taller variable wood trees and matching previews. This is a compatible visual scale pass, not a rebuild of every handcrafted building mesh. |
| 2 Storage | Real pooled stock drives staged logs/crates and silo gauge. Contents are shown as occupancy stages rather than rendering every distinct product. Sacks/baskets and bespoke interiors for every storage variant remain art polish. |
| 3 Geography | Finite walkable land, actual collision meshes and paths, cave, waterfall/stream, countryside and harbor/ocean. The cave is a simple open-ended rock tunnel, not a large underground cave network. |
| 4 Sky/time | Shared procedural sky and existing day/night rules; clients predict from the latest host time and receive corrections. |
| 5 Celestial events | Host-owned saved event schedules with lightweight small/bright/shower effects and modest bright-event sky illumination. |
| 6 Water | Shader displacement, ripples, shoreline foam and light/weather response. No expensive planar reflections or fluid simulation. Foam does not solve arbitrary rock intersections. |
| 7 Boat | Existing economy and timers retained; cosmetic ocean travel, rocking, wake, shrink/fade and client interpolation. No extra economic wait was added merely to lengthen the animation. |
| 8 Weather | Saved stochastic intervals/transitions, wet appearance, puddles, rain, lightning/thunder, modest crop benefit and occasional rainbow. Weather effects are aesthetic rather than a new crop-damage simulation. |
| 9 Wildlife | Capped procedural species variants, perches, timed flights, local fleeing and positional calls. The shared clock/seed coordinates normal patterns; approach responses are cosmetic/local, not individually replicated wildlife AI. |
| 10 Seating | Eight authoritative scenic sitting places, poses and release behavior. Existing café/Tea Stall furniture is preserved; individual legacy chairs/tables have not all been converted into seat interactables. No separate cinematic seated camera. |
| 11 Audio | Functional original synthesized ambience and spatial attenuation/crossfades. These are lightweight synthesized approximations, not professionally recorded natural sound libraries. Roof-specific rain muffling and exhaustive new sounds for every production action remain unfinished polish. |
| 12 Settings | Existing sliders retained; independent Music/SFX saved enabled controls added in the shared settings menu. |
| 13 Details | Wind/sway, mist/fog, windows, night lighting, wetness and varied terrain. Falling-leaf particles and bespoke detail treatment at every location remain optional polish. |
| 14 Performance | Finite chunks, instanced vegetation/fields, distance visibility, bounded birds/particles and quality controls. Windows measurements below do not establish MacBook Air M2 performance or eliminate all frame spikes. |
| 15 Integration | Shared scene/modules; host-owned environment/time/events/storage/boat/seat state; local audio preferences. Solo saves gain an additive `atmosphere` field. |
| 16 Validation | Headless suites, real local ENet sessions, rendered Windows captures and frame sampling. Physical Windows–Mac sessions remain unverified. |
| 17 GitHub | Existing repository and `main` retained, no force push. Commit hash and verified push result are supplied in the completion message. |

This is a substantial functional upgrade. It does not claim visual parity with the reference films/games or completion of the remaining bespoke art/audio polish above.

## Save and multiplayer safety

No existing player save file was edited or deleted out of band. Tests used their own fixture save paths and generated rooms. Old saves without `atmosphere` still load. Building footprints and saved village layouts were not migrated or enlarged; visual wrappers keep the existing layout and ground the models. Exploration positions can restore outside the farming grid.

The host alone chooses weather/celestial events and owns transactions. Clients advance cosmetic time/boat visuals from snapshots; they do not grant money, finish trades, grow authoritative crops or choose conflicting weather. Seat reservations live with connected player records and are released on movement/stand/disconnect. New starting-balance behavior remains configurable at 70,000 and one-time only.

Environment data piggybacks on the existing world snapshot; particles, wing flaps, sway and sound playback are not continuously networked. All peers should pull the same `main` version before connecting because the networking script now includes the seat RPC.

## Tests actually performed

- Project import and GDScript/resource validation with Godot 4.7.2 on Windows.
- Full integration sweep: 62 suites, initially 60 passed. The continuous-world test exposed selection of the distant boat; the implementation now rejects it. The legacy wage-only economy fixture assumed zero starting cash, so it now explicitly requests zero rather than contradicting the configurable 70,000 default. Both suites passed after those changes. All 62 suites have passing results across the sweep and targeted reruns; this is not a claim that the original sweep was failure-free.
- Coverage includes production/delivery, crops/water/shade, building transforms/placement/roads, storage and construction, Solo walking/cameras, menus/input, shops, full-plan progression, save isolation, economic conservation, once-only payments and networking.
- `world_upgrade_integration.gd`: physical terrain ray hit, actual movement outside the grid, ocean/outer boundary checks, real storage changes and construction visibility, compatible scaling/crop exclusion, weather/events through disk save/reload, early announcement of short effects, Solo sit/stand and independent audio mute buses.
- `world_network_integration.gd`: actual ENet host/guest weather/time/event data, replica transition state, no independent client gameplay clock, exclusive seats, side-by-side sitting, movement/disconnect release and shared stock filling/emptying the client display.
- Existing rapid-input stress: 2,160 selections plus a 50-selection burst, four professions/three views, all backpack buttons, rearrangement, world replacement, full collect/place/harvest/sell/deposit/save/rejoin flow and stray input after disconnect passed.
- Dedicated-server groups with 2, 3, 4, 5 and 6 clients passed, including full-room rejection and clean disconnect.
- Rendered Windows checks exercised daytime/sunrise ocean, forest, northern approach, night, storm and filled storage. Visual inspection found and corrected terrain face visibility, excessive sky fog, a wet-road material-access error and coastal visual issues. Final captures completed without script/shader errors. The real Friends' Valley render confirmed camera environment override and a silent hidden server.
- A later variable-name collision introduced during visual polish was fixed and the affected world, network, camera and rendered checks rerun successfully before publishing.
- Negative save-failure tests intentionally emit write-failure errors while verifying rollback. Existing catalog UID-to-path fallback warnings remain; resources load by their valid paths.

## Performance evidence

The final 1280 × 800 Compatibility-renderer sample on this Windows machine, after rendered captures, measured 120 frames: median **7.174 ms**, p95 **27.873 ms**, maximum **34.926 ms**, approximately **1,196 total draw calls** and **8,175 objects** in that particular view. These are a short local sample, not a platform guarantee, GPU benchmark or proof of spike-free play. Further profiling on the actual MacBook Air M2 is required; low quality is available for reducing cosmetic cost.

The playable terrain is finite; collisions use chunk meshes while vegetation and decorative fields use MultiMesh. Wildlife is capped at 12 (fewer on Low), and rain at 160/450/700 particles. No per-resource-item storage meshes, full fluid solver, continuously networked wing animation or expensive real-time water reflection pass was introduced.

## Changed files

New shared code:

- `Scripts/World/world_atmosphere.gd` — saved authority state, sky/weather/events, visual orchestration and seat lookup.
- `Scripts/World/world_terrain.gd` — finite terrain/collision, regional scenery, cave/paths, perches and benches.
- `Scripts/World/world_visuals.gd` — compatible bounds-based scale and real staged storage.
- `Scripts/World/world_audio.gd` — environmental playback, spatial sources and crossfades.
- `Assets/Shaders/valley_sky.gdshader`, `valley_water.gdshader`, `valley_foliage.gdshader`.
- `Assets/Audio/World/` — original small synthesized WAV assets and provenance/license note.
- `Tests/world_upgrade_integration.gd`, `Tests/world_network_integration.gd`.
- Required Godot `.uid` and audio `.import` sidecars, this report and selected visual captures.

Existing files modified:

- `Scenes/Game/main.tscn`.
- `Scripts/World/day_night_cycle.gd` and `Scripts/Visuals/farm_visuals.gd`.
- `Scripts/Buildings/Placement/building_placement.gd`, `building_preview.gd`; `Scripts/Buildings/storage_building.gd`, `wood_tree.gd`.
- `Scripts/Characters/town_player.gd`, `Scripts/Crops/crop.gd`, `Scripts/Economy/trade_boat.gd`.
- `Scripts/Persistence/save_manager.gd`, `Scripts/UI/game_settings.gd`, `in_game_settings.gd`.
- `Scripts/Multiplayer/valley_motion.gd`, `valley_network.gd`; `Client/valley_client_ui.gd`, `valley_controller.gd`, `valley_interaction_guide.gd`, `valley_replica.gd`.
- `Tests/friends_gameplay_integration.gd` (shoreline boundary replaces the former closed-board assumption), `Tests/valley_economy_integration.gd` (explicit legacy fixture balance).

## Final Windows/Mac checks

1. Pull `main` on both machines, open this existing `project.godot` with Godot 4.7.2 and let imports finish. Start Solo and continue an existing village; verify layout, funds, crops, storage and placement before exploring outside the grid.
2. Walk west into the woodland, north along the path through the cave/viewpoints, south into the countryside and east to the harbor. Check terrain/seat clearance, camera clipping and frame pacing in Low/Medium/High. Verify first/third/isometric views and the saved free-camera/mouse-lock settings.
3. Host Friends' Valley on one computer. On the other use the host's current LAN IPv4 and exact room code, on the same Wi-Fi. Keep the host running and allow the default UDP 24777 on the private-network firewall. Do not use `127.0.0.1` on the guest.
4. Sit side by side, attempt the same occupied place, stand/move, then disconnect/rejoin. Verify both peers see correct player poses and free seats.
5. Change actual shared storage, buy/place an item, gather/sell, deposit and run a boat sale. Verify independent wallets, one charge/payment and consistent boat/storage state on both clients. Restart the hosted room and check balances/resources/structures/environment restore without another starting grant.
6. Compare sky/time on both clients; observe natural weather and short events during a longer session. Rain is deliberately rare (approximately one wet interval per 5–10 in-game days on average), not guaranteed during a short test.
7. Audition ocean/river approach attenuation, rain/thunder timing, birds/animals and footsteps. Toggle Music and SFX independently and restart to confirm preferences persist. Assess synthesized sound quality on actual speakers/headphones.

![Friends' Valley ocean](Previews/world-friends-ocean.png)

![Woodland trail](Previews/world-forest.png)

![Night ocean](Previews/world-night.png)
