# Friends’ Valley shared storage and personal inventories

Approach a Silo, Woodshed, Storehouse or existing category-compatible storage building and press **F** (or click the interaction target). Choose **STORE** or **TAKE**, select an item icon/name and enter an exact quantity. **Store Selected / Take Selected** transfer that quantity. **Store All / Take All** transfer all eligible goods for the building’s category. The menu remains open and refreshes from host snapshots. Disabled rows explain incompatible categories or professions. The existing retro font, theme, icons, menu overlay and mouse-lock restoration are reused.

![Shared storage menu](Previews/friends-shared-storage.png)

## Existing systems reused

Personal goods remain in each persistent economy account’s inventory dictionary until the player chooses to use, sell or transfer them. There is no backpack weight, item-count or slot cap. Existing stacks remain 64 items; the backpack now displays 27 bag slots per page plus its nine-slot hotbar so large holdings do not create thousands of visible controls. Layout generation is linear and validation permits the slot count supported by actual holdings or saved layout history, instead of a fixed 4096-slot limit. Saved numeric offsets are normalized when reading JSON so rearranged items keep their positions after restart.

Shared storage remains the existing village Inventory resource pool, grouped by the existing categories. Multiple storage buildings of a category contribute to that same category pool and capacity; no parallel storage database or duplicate inventory was introduced.

| Storage category | Examples | STORE | TAKE |
| --- | --- | --- | --- |
| crops | Silo | Farmer only | Every profession |
| wood | Woodshed / Lumber Yard | Woodcutter only | Every profession |
| dairy / finished goods | Storehouse / Pantry | Existing appropriate item category | Every profession |

Existing item-specific restrictions, such as feed-only troughs, are retained. Agricultural bamboo fields remain their existing Farmer crop; timber-producing trees remain Woodcutter resources. Harvest profession validation is preserved on the host. Legacy bank donations now also respect crop/wood deposit professions, preventing that path from bypassing the new rules. Existing public profession/economy summaries remain available; ownership does not restrict shared resource withdrawals. Personal wallets, money transfers and shared-bank money permissions/calculations are unchanged.

Deposits respect existing category capacity and reserved space. A Store All batch that does not fit is rejected in full with a clear message; players can choose a smaller exact quantity. Withdrawals have no profession, owner, backpack-capacity or old 100000-item transaction restriction. They cannot exceed current available stock. Built storage may be used to withdraw existing goods even if its road becomes disconnected; new deposits retain existing road/capacity requirements. Both operations require approaching an available building.

## Reliability and persistence

- `valley_storage.gd` validates building type, availability, range, category, profession, quantity, source stock, capacity and integer overflow on the host.
- Both inventories and the existing contribution mission counters change in one synchronous operation, with no await between validation and save. Both sides are included in the same existing atomic village save. Failure restores personal inventory, shared stock, equipment and counters in memory without rebuilding the village.
- Repeated request IDs are rejected. Each request includes the player’s current connection nonce; a request captured before disconnect/rejoin cannot run in the new session. The UI has no automatic transfer retry.
- Simultaneous withdrawals execute serially on the host. If two players request more than the remaining stock, one succeeds and the other receives a rejection; quantities never become negative.
- Successful transfers publish updated shared goods to all connected players and each owner’s private inventory to that owner. The existing saved player identity restores personal progress after reconnect and host restart, without new starting grants.
- Client snapshots no longer include `room.economy`, which contained all saved account inventories. Other account records omit inventory and slot-layout fields; only the addressed player receives theirs. The host’s local save necessarily retains all accounts so it can restore them. Equipped items and existing public profession/economy summaries remain visible as before.
- The existing autosave, save-on-exit and backup system is reused without changing the save format or Solo code.

## Changed files

- `Scripts/Multiplayer/valley_storage.gd`: shared-storage validation and atomic transfers (new).
- `Scripts/Multiplayer/Client/valley_storage_view.gd`: Store/Take interface and live state refresh (new).
- `valley_network.gd`, `valley_economy.gd`: authenticated transaction RPC, owner-only inventory snapshots, host capacity information.
- `Client/valley_interaction_guide.gd`, `Client/valley_game_interface.gd`: approach prompts, storage menu integration, paginated backpack and efficient layout restoration.
- `valley_loadout.gd`: holdings-based layout validation without a backpack cap.
- `valley_personal_rules.gd`, `Client/valley_starter_missions.gd`: preserve deposit profession rules and update existing guidance.
- `Tests/friends_shared_storage_integration.gd`: integration, concurrency, privacy, mouse interaction and persistence coverage (new).

All gameplay source changes are under `Scripts/Multiplayer/`. Solo scenes, assets, inventory, controllers, wallets and save code were not edited for this task.

## Tests

The complete 68-test integration suite passed, including existing economy, banking, purchases, trade/Boatman, inventory clicks, drag/drop, movement, placement, room isolation, save/continue, Solo and stability stress coverage. Targeted tests were repeated after final layout and validation refinements.

The new storage test passes headless and with Windows OpenGL rendering, including actual STORE/TAKE mouse clicks, exact quantities, Store All / Take All, capacity rejection, all three storage categories, contribution counters, harvest/deposit profession denials, owner-independent withdrawals, inventory privacy, simultaneous withdrawals, replay rejection, negative amounts, range checks, save-failure rollback, disconnect/reconnect, old-session rejection, host restart and unchanged money. It also tests over 300000 personal items, more than 4096 legitimate stacks, paginated controls and saved ordering. Solo’s real save is compared byte-for-byte before and after.

Separate-process ENet groups with 2, 3, 4, 5 and 6 clients passed, including full-room rejection and clean disconnects. Godot editor import/script validation is included in final verification. The deliberate failed-save fixture emits an expected write-error log. The previously documented OpenGL texture cleanup warnings can still appear when tearing down multiple rendered worlds; functional assertions pass and no GDScript errors occur in final tests.

Physical Windows/Mac LAN testing remains unverified because no Mac was available.

## Final Windows/Mac check

1. Pull the same commit and finish Godot imports on both machines. Host/continue a Friends village on Windows; join from Mac on the same Wi-Fi using the host’s LAN IPv4 and room code (UDP 24777).
2. Choose Farmer and Woodcutter. Harvest crops and timber; confirm each backpack contains only its owner’s goods. Approach the Silo/Woodshed and press F. STORE exact quantities, then Store All. Confirm the other client sees updated shared stock.
3. Switch one player to Builder or Dairy Farmer. TAKE a selected quantity and Take All from shared storage. Confirm withdrawals work while depositing agricultural crops or wood with the wrong profession is rejected. Repeat with Storehouse goods.
4. Put 20 wheat in the Silo. Have both clients request 15 at nearly the same time. Exactly one request should succeed; total private gains plus remaining shared stock must still be 20.
5. Test repeated opening/closing, mouse quantity entry, empty/full storage, backpack page navigation and rearrangement. Verify that the mouse returns to the configured camera behavior after closing.
6. Disconnect/rejoin from saved history, then close and continue the host. Verify all private and shared quantities, ordering, wallets and treasury. Resources must not duplicate and starting money must not be granted again. Finally open Solo and confirm its existing town is unchanged.
