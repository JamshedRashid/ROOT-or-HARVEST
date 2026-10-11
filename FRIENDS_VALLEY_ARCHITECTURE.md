# Friends' Valley architecture checkpoint — 10 October 2026

The user selected an always-online server. This supersedes the design document's early player-hosted suggestion. Maximum human capacity is six.

## Solo readiness
Fourteen isolated Godot integration suites returned zero failures: delivery, boat/shop, inspector, map/camera, desktop controls, selection, continuous world, production/roads, tree placement, full production plan, recipe safety, condiments/imports, solo walking, and six-role economy.
New six-role checks cover fishing/cargo/home delivery, fish smoking/trade, builder material quotes and failed-save refunds, timed dock construction and reload, equipment persistence, twenty-unit boat trips, hull repairs, locked demand quotes, sale rounds and progression.
Solo uses existing saves plus optional fields; no multiplayer data is read into a solo town.

## Proposed implementation, in sequential verified steps
1. A headless Godot dedicated server owns room state and continues NPC simulation independently of connected players.
2. Use Godot ENet client/server transport initially. Test dedicated server plus separate client processes on loopback, then external hosting. Local success is not proof of public internet readiness.
3. Each room gets an independent world instance, room ID, inventory, accounts, player records, progression and save directory. Your Town continues to use its existing local save.
4. Clients send requests; server validates role, distance, inventory, prices, resources, spending permissions and request IDs. Clients never assign money/items or final world state.
5. Room creator selects 2–6 capacity, with six distinct professions. Role switching at rest; NPCs fill unoccupied roles and resume safely after disconnect.
6. Village goods and sales proceeds belong to a shared vault. Characters keep individual earnings accounts and receive quoted labor/service payments from the vault after completed tasks, including building and boat trading (user decision, 11 October). Transactions require explicit quotes/acceptance; no undocumented multiplayer wage percentages.
7. Server saves atomically per room. Reconnection uses a persistent player identity, not a transient peer ID.
8. Validate isolation before networking, then joins/movement, role fallback, contracts/accounts, trading/upgrades, quests and disconnect/restart cases. Test 2, 3 and 6 separate clients.
9. A hosted endpoint, domain, deployment provider, credentials and operating budget are still needed before a real always-online deployment. Prepare and test locally before presenting deployment for approval.

The shared treasury/vault is approved. Optional player payments and loans were subsequently deferred by the user; neither feature is enabled. Gasoline is optional later scope and does not block the six-role game.
\n11 October clarification: personal labor earnings fund character-owned equipment and boats. Shared funds build/upgrade village buildings, roads, crops, ponds and dock infrastructure. Each trip holds up to twenty units of one goods type. Personal boat equipment increases sailing speed, and shared dock upgrades speed loading. Private boat repairs pay the shared bank for timber used. Player-to-player payments and loans are deferred; any future debt must carry zero interest.\n
Storage: three independent fifty-unit pools (crop/dry goods, dairy/perishables, wood). Complete jobs, carried goods, workshop outputs and import orders reserve space. Workers pause at home when no complete harvest fits, and resume after sales or processing free capacity. Legacy over-limit saves keep their goods.

## Buildable storage

Build farm → Structures & workers → Storage now lists Crop Storehouse, Dairy Store and Woodshed with distinct native models and thumbnails. Each costs $200 and 8 wood (Friends’ Valley also pays the normal builder labor quote from shared funds). Each confirmed roadside building adds 50 slots to its own category; the existing 50 starter slots remain. Multiple stores pool their finite capacities by category. Crops, dairy/perishables and wood never share capacity. Existing large_building saves are preserved as Crop Storehouse, including their shade effect. Road-disconnected or unconfirmed stores contribute no slots. Reduced capacity never deletes stored goods; collection pauses until there is room. Buildings and capacity restore after reload.

There are now 38 buildable catalog entries and 38 goods. Storage-purchase/reload/capacity checks passed, and all existing game-check suites passed after updating the category expectation. Storage menu was rendered and inspected at desktop and phone sizes.
