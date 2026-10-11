# Harvest project check — implemented content and remaining plan

The concrete crop and production expansion is implemented in the existing Desktop Godot project. The catalog now has **33 placeable entries and 35 tradable goods**. Existing controls, farmer/woodcutter/dairy delivery, goats, trees, roads, map and boat behavior are preserved.

## Verified status

| Plan area | Status and actual behavior |
| --- | --- |
| Ten core crops | Implemented: paddy, jute, wheat, mustard, sugarcane, potatoes, corn, lentils, tomatoes, cucumbers. All use growing stages, pond/shade effects, farmer cutting, carried cargo and home delivery. Clicking a ripe crop requests the farmer. |
| Paddy → rice | Implemented at Rice Mill. |
| Jute → fiber → rope/sacks | Implemented selectable recipes. Jute sacks represent bags. Rope is consumed by selected new workshop construction costs. Jute Workshop itself needs only money and wood, so the chain can bootstrap. |
| Wheat → flour → bread | Preserved, including older saved batches. |
| Mustard → oil + oil cake | Implemented as a single atomic batch with two outputs. Cake has an optional feed recipe. |
| Sugarcane → gur | Implemented; gur also supplies egg buns. |
| Corn → animal feed | Implemented, with optional corn + oil cake recipe. |
| Tomato → sauce/ketchup | Implemented sauce and ketchup. Cane sugar comes from Gur Workshop, vinegar from Fermentation Workshop, and salt from paid river-boat orders. |
| Cucumber → pickles/achar | Both implemented. Achar consumes delivered cucumbers, mustard oil from Oil Mill, and spices ordered by river boat. |
| Feed → cows → milk → butter | New purchased cows reserve one feed per milk batch. The dairy keeper still collects and carries milk home. Dairy Workshop makes butter from delivered milk. |
| Feed → chicken coop → eggs | Implemented timed coop batches; eggs enter the shared inventory like other workshop output. No new poultry courier profession was invented. |
| Higher bakery products | Implemented butter bread and egg buns, with supplied ingredients from the concrete chains. |
| Reusable recipes | Resource-driven inputs, multiple outputs, duration, recipe selection, starvation status, pause/resume and queued next recipe. Changing recipes does not change ingredients or progress of an active batch. |
| Incoming supplies | Salt and spices are ordered through the market's Imported supplies filter. Payment is saved at dispatch; cargo arrives once at the dock after the unchanged 36s trip. Buy and sell trips share one boat. |
| Shop / previews / market | All new entries appear in categories, with actual rendered model previews, item illustrations, descriptions, construction costs and trade cards. Market descriptions name supply sources. |
| Save compatibility | Save version 6; partial batches, queued recipes, byproducts, feed reservations and cargo persist. Pre-expansion save gets a .production-backup. Old cow feeding and old single-output factory batches migrate. |
| Roads and transactions | New workshops/coop need orthogonal road adjacency. Crop fields remain exempt. Rope/wood/money purchases use existing confirm/cancel/refund flow. Production waits during pending placement. |
| Worker tasks / navigation | Existing role assignment, task claims, routes, job selection and delivery remain implemented. More advanced demand/supply routing and storage logistics remain partial. |
| Hybrid named/generic workers | Future: current generic role homes remain; named first workers and their story need design. |
| Equipment, skills, upgrades, training, discoveries | Future; no invented progression rules added. |
| Progressive unlocks / village self-sufficiency | Production dependencies now exist; unlock gates, demand and ending rules remain future. |
| Story | Tentative dream Bangladesh / grandfather / mysterious child / optional stay preserved as a design direction, not an implemented plot. |
| Extra crops | Carrot, coriander, pumpkin, eggplant, chili, onion and banana remain under consideration. |

## Recipes

Shared inventory receives crops only after worker delivery. Processing starts automatically when enabled, supplied and road-connected. Select a workshop to pause/resume or choose the next recipe.

| Building | Inputs → outputs | Time |
| --- | --- | --- |
| Rice Mill | 2 paddy → 1 rice | 20s |
| Jute Workshop | 2 jute → 2 fiber | 20s |
| Jute Workshop | 2 fiber → 1 rope | 15s |
| Jute Workshop | 2 fiber → 1 jute sacks | 20s |
| Wheat Mill | 2 wheat → 1 flour | 20s |
| Bakery | 2 flour → 1 bread | 30s |
| Oil Mill | 2 mustard → 1 mustard oil + 1 oil cake | 25s |
| Gur Workshop | 2 sugarcane → 1 gur | 25s |
| Gur Workshop | 2 sugarcane → 1 cane sugar | 30s |
| Fermentation Workshop | 1 cane sugar → 1 vinegar | 45s |
| Feed Mill | 2 corn → 2 feed | 20s |
| Feed Mill | 1 corn + 1 oil cake → 2 feed | 20s |
| Tomato Workshop | 2 tomatoes → 1 sauce | 20s |
| Tomato Workshop | 2 tomatoes + 1 sugar + 1 vinegar + 1 salt → 1 ketchup | 35s |
| Pickle Workshop | 2 cucumbers → 1 pickles | 20s |
| Pickle Workshop | 2 cucumbers + 1 mustard oil + 1 spices → 1 cucumber achar | 35s |
| New cow shed | 1 feed → 1 milk waiting at pickup; dairy keeper delivers | 45s |
| Dairy Workshop | 2 delivered milk → 1 butter | 25s |
| Chicken Coop | 1 feed → 2 eggs | 40s |
| Bakery | 2 flour + 1 butter → 1 butter bread | 35s |
| Bakery | 2 flour + 2 eggs + 1 gur → 1 egg buns | 40s |

Potatoes and lentils can be harvested and traded directly. Workshops use the existing shared stock; separate factory transport, storage capacity, fuel, wages, power and offline production are future design work. Numerical costs/timers are initial balance values.

Existing saved cows and the free starter cow retain traditional grazing to preserve playable towns and old progress. Newly purchased cows require feed. Goats retain their original behavior. Removing an unfinished new cow returns reserved feed; completed milk consumes the feed.

The unchanged trader reserves cargo, pays once, carries at most ten items and uses its existing **36-second cycle** with the slower visible travel and covered turnaround.

## Incoming supplies and condiment increment

Open Market and choose **Imported supplies**. Select 1–10 salt or spices and press Order. Salt costs $10 each; spices cost $20 each. The same boat serves selling and ordering, so only one trip runs at a time. It sails out empty and returns visibly loaded. Supplies do not become available until it reaches the dock.

To make ketchup, choose Cane Sugar at Gur Workshop, make vinegar at the new Fermentation Workshop, order salt, and choose Tomato Ketchup at Tomato Workshop. To make achar, produce mustard oil, order spices, and choose Mustard-Oil Achar at Pickle Workshop. Original gur/sauce/pickles remain the default recipes for existing workshops.

New sale prices: sugar $28, vinegar $40, salt $4, spices $8, ketchup $130 and achar $105. Reselling imports returns less than their purchase cost. Prices and recipe timers are initial game balance values.

The fermentation building costs $350 + 12 wood + 1 rope, has a 2×2 footprint, and requires an adjacent road. It has an actual rendered model preview, native barrel props and an item illustration. No new crop, story, upgrade or unlock gate was invented for this increment.

Save version remains 6: incoming orders add optional boat fields, and older trip records restore as sales. Payment, order cargo and inventory are saved together. Failed order writes refund payment; failed dock deliveries retract goods and retain the paid order for retry. Sale-payout writes also roll back for safe retry. Existing paused/active batches and their input/output snapshots remain intact.

## Verification

- All **12 integration suites** pass on the condiment release, including all nine original suites and full-plan, recipe-safety and condiments. Final logs are outputs/*-condiments-regression.log.
- All nine original integration suites: **0 failures** — delivery, boat/shop, inspector, map/camera, desktop controls, selection, continuous world, production/roads and tree placement.
- New full-plan suite: **0 failures** — actual purchases of all ten crop fields, farmer harvest/home credit, cargo reload, actual new workshop purchases, every recipe and byproduct, partial batch saves, fed cow/dairy delivery, richer baking, queued recipes and all 35 items through real boat trading.
- New recipe-safety suite: **0 failures** — input starvation, competing workshops, three intentionally failed save writes, atomic oil/cake rollback/retry, removal refunds, new cow feed rollback and version-five cow/mill/bakery migration.
- New condiment suite: **0 failures** — crop/home delivery, sugar and vinegar production, mustard-oil supply, actual workshop purchases, imported-supplies UI and phone bounds, paid orders saved at every boat stage, loading/return cargo visibility, ketchup and achar production/sales, and three deliberately failed writes (order payment, incoming arrival, sale payout). Older boat records without import fields retain their sale behavior.
- Final affected original delivery, production/roads, boat/shop and inspector suites rerun successfully after UI and migration changes.
- Desktop and 390×844 phone screenshots checked: expanded shop and recipe selection fit within the UI.
- Godot import and actual model renders completed. Existing shutdown-only ObjectDB/resource warnings remain; no gameplay script errors in passing runs. Three save-write errors each in recipe-safety and condiment logs are deliberately induced recovery cases.

## Files and backups

Source is in /Users/jamshedrashid/Desktop/lets do it this time/project-harvest.

A pre-expansion source backup is in workspace work/backup-before-full-plan. The last complete release before this increment is also backed up in work/backup-before-condiments. User farm save was not replaced for testing: every integration suite and render uses its own isolated test/preview save.

Key additions: Scripts/recipe_data.gd, expanded Scripts/production_building.gd, catalog crop/item/recipe resources, cow feed/save integration, inspector recipe selector, native crop/workshop visuals, item SVGs and rendered PNG previews.

Audit at start: outputs/full-plan-audit.md. Passing logs: outputs/full_plan-test.log, outputs/recipe_safety-test.log and outputs/*-expanded-test.log. Screenshots: outputs/full-plan-shop-desktop.png, outputs/full-plan-shop-phone.png, outputs/full-plan-recipes-desktop.png, outputs/full-plan-recipes-phone.png and outputs/full-plan-market-desktop.png.

Condiment additions: optional item buy prices, four recipes and six goods, fermentation building, saved boat order/payment/delivery state, Imported supplies filter, responsive trade controls, tests and screenshots. Condiment screenshots are outputs/condiments-imports-desktop.png, outputs/condiments-imports-phone.png, outputs/condiments-ketchup-desktop.png, outputs/condiments-ketchup-phone.png and outputs/condiments-fermentation-desktop.png.

## Solo walking milestone — 10 October 2026
Added Walk village / Manage village toggle, screen-relative WASD/arrows, F/nearby interaction, touch buttons, occupied-cell collision, placement protection while walking and saved position. Ripe crops request a farmer, preserving home delivery. Tested solo movement/save integration, existing desktop controls and full condiments/import/trade regression: zero failures. Desktop/phone visual checks passed. Backup: workspace work/backup-before-solo. Six-role expansion and multiplayer remain in progress; see SOLO_MILESTONES.md.
\n\n## 11 October 2026 — six-role and Friends’ Valley checkpoint\nCurrent catalog: 36 buildings, 38 goods. The complete basic six-role solo loop passed its integration checks. Friends’ Valley now has an authoritative dedicated-server prototype, separate room saves, maximum 2–6 capacity (one human can enter), shared goods/treasury, personal task earnings, profession switching/NPC fallback, validated construction/gathering/trading/recipe requests, personal payments, saved contracts, role mission counts and a cooperative clue quest.\nThe new Test valley alone option uses an isolated local server and six separate test-character accounts. Actual client construction, harvest/delivery and trade calls passed; duplicate requests were rejected; room/accounts resumed after server restart. The 17-suite regression run passed. Latest multiplayer/visual results are documented in FRIENDS_VALLEY_PLAYTEST.md.\nPublic deployment, secure internet release configuration and external device/group validation remain unfinished. Latest user decision: individual earnings fund personal tools, boots and boats; shared funds pay for village buildings, roads, crops, ponds and dock infrastructure. Player-to-player payments and loans are disabled/deferred. Any future debt must have zero interest.\n\nFinal local verification: all room sizes 2–6 passed separate-client tests; sandbox supplies and personal boat purchases passed genuine client/server checks. Phone vault panel fits inside 390×844 after dropdown layout correction. No public server was deployed.\n
## October 11 playtest corrections

Fixed audio bus loading by using the explicit resource path, restoring Music and SFX slider control. Added independent 50-unit crop/dry goods, dairy/perishable and wood storage pools in both modes. Workers reserve full harvest space before leaving home; full stores leave sources ready and pause collection. Production and import orders also reserve capacity, rebuilt from saved jobs/cargo/batches after reload. Old oversized saves retain all goods and pause further collection. Every boat now carries at most 20 of one goods type regardless of dock/hull level. Existing boat equipment boosts sailing speed (20% per level); dock upgrades reduce loading time. Sandbox grants respect free storage. Homes and inventory panels show usage.

All 18 regression suites passed, including new storage/resume/concurrency/save/import tests. Final worker-label storage test passed. Updated phone panel rendering passed bounds and visual inspection.

Final dedicated-server connection tests passed for two, three, four, five and six clients, including full-room rejection and clean disconnects.

## Buildable storage

Build farm → Structures & workers → Storage now lists Crop Storehouse, Dairy Store and Woodshed with distinct native models and thumbnails. Each costs $200 and 8 wood (Friends’ Valley also pays the normal builder labor quote from shared funds). Each confirmed roadside building adds 50 slots to its own category; the existing 50 starter slots remain. Multiple stores pool their finite capacities by category. Crops, dairy/perishables and wood never share capacity. Existing large_building saves are preserved as Crop Storehouse, including their shade effect. Road-disconnected or unconfirmed stores contribute no slots. Reduced capacity never deletes stored goods; collection pauses until there is room. Buildings and capacity restore after reload.

There are now 38 buildable catalog entries and 38 goods. Storage-purchase/reload/capacity checks passed, and all existing game-check suites passed after updating the category expectation. Storage menu was rendered and inspected at desktop and phone sizes.

## Safe removal flow

Your Town removal now uses the same bottom action bar as placement: select one or more buildings, Confirm removal, or Cancel. A map click only stages selection and outlines footprints in orange; clicking again deselects. Enter confirms and Escape cancels. Selection and cancellation change no goods, money, buildings or saved state. Confirmation rechecks active workers, builder projects and dependent roads, returns refunds once, and restores the village if saving fails. Friends’ Valley removal also asks for confirmation with a Cancel option before sending a request to the server.

All 19 regression suites passed, including actual mouse/touch selection, keyboard confirmation, cancellation, refund-once, reload, save-failure rollback and real Friends’ Valley cancellation. Desktop and phone removal layouts were rendered; phone footer fits the screen.
