# Friends' Valley gameplay interface update

Implemented in the existing Godot project on branch `codex/friends-valley-gameplay`.

## Changes by stage

1. **Navigation:** one Friends' Valley menu controller owns the overlay and menu body. Closing restores focus/mouse mode; snapshots cannot reopen the legacy HUD. Replica Solo CanvasLayers stay hidden. Repeated navigation is covered by regression tests.
2. **Retro UI:** bundled OFL-licensed Press Start 2P font, square pixel-style controls, reused pixel-filtered icons, compact wallet/treasury indicators, transient feedback and small menu buttons. Friends' Valley settings also receive the same font. Solo retains its existing presentation.
3. **Store:** uses `VillageMenu.card`, existing previews, `ContentCardDetails`, categories and prices. Resource costs are icon/quantity rows. Farmer equipment/storage, wood facilities and dairy facilities use the same profession classification on client and host. Card selection only starts the existing carry preview; the host validates and charges on placement.
4. **Movement:** physics-tick host simulation, normalized input, acceleration/braking, swept character-radius grid collision and axis sliding; gravity/jump, Ctrl sprint, Shift sneak and boundary/ledge guards. Clients predict locally and reconcile unacknowledged input against host snapshots. The existing village has flat terrain; movement on separately authored uneven terrain is not validated by these tests.
5. **Camera:** first-person mouse capture/look, adjustable pitch, smoothly changing crouch height and sprint FOV, restrained bob, full-length right arm, equipped-item view and optional offhand. Third-person camera collision ray and interpolated character following remain available alongside isometric view. Arm instances are rebuilt when the local character changes.
6. **Hotbar:** nine slots, selection highlight, icons and quantities, 1–9/wheel selection and visible held equipment/resources.
7. **Backpack:** E toggles the grid. Resource stacks display up to 64 units per slot. Dragging reorders saved stack references; it cannot manufacture or transfer resource counts. The bottom row is the hotbar. All quantities still come from the existing personal inventory. The host rejects duplicated/unowned references and saves layout changes with rollback on failure.
8. **Tools/animation:** existing axe, sickle, hammer, pail and fishing rig are reused; the missing hoe silhouette and small tool icons are built in the existing blocky style. Role equipment is host-validated. Walking, sprint, airborne/sneak poses and interaction swings are applied to the existing rig. Harvesting/woodcutting/fishing/placement retain their original validated action paths. Water equipment fills at existing wells; personal water can supply animals or water owned fields for 60 seconds of additional growth. Animal feed uses the existing `feed_stock` mechanic. Water care and resource consumption are saved together and replay-protected. G changes the equipped hand; it does not create a second copy of an item.
9. **Menus:** Store, Backpack, Wallet, Village bank, Missions, Profession, Settings and Multiplayer lobby have separate entry points. IP/room/participant details are only in the lobby. Creator allocations and selected-facility recipe controls remain available. The original six-profession sandbox retains its existing service/trading board; the four-profession personal Wi-Fi mode uses the new stores.
10. **Multiplayer:** host-owned positions, vertical motion, rotation, sprint/sneak, interaction state and equipment are replicated. Player snapshots are compressed to avoid oversized unreliable packets. Inventory/equipment edits validate the sender's account. Existing build/bank request sequence checks remain in place.
11. **Validation:** automated and rendered checks are listed below. No physical Mac was connected; a local ENet guest named after a platform is not a physical platform test.

## Starting balances

- New player accounts: **70,000** by default.
- New shared village treasury: **70,000** by default.
- The host lobby exposes both amounts before creating a village. Dedicated servers also expose `starting_player_balance` and `starting_village_balance` on `ValleyNetwork`.
- A room stores its starting-balance configuration. Account existence plus an initialization marker prevents repeat grants. A treasury initialization marker is saved with the room.
- Reconnects, profession changes and server restarts never reset balances. Existing saves retain their earned/spent balances; this update does not reset or top up legacy accounts/treasuries.
- Solo starting money and economic calculations are unchanged.

## Automated results (Windows, Godot 4.7.2)

| Check | Result |
|---|---|
| Godot headless editor import/script validation | Passed |
| `friends_menus_integration.gd` | 0 failures; three repeated cycles through eight menus, no leftover overlay/legacy HUD, exactly nine hotbar slots |
| `friends_gameplay_integration.gd` | 0 failures; three ENet peers, default balances, deposit replay protection, wallet ownership, equipment permissions/replication, jump/landing/sprint/sneak/diagonal speed/boundary, water care, purchase replay protection and saved inventories/balances/layouts |
| `valley_lan_integration.gd` | 0 failures; joining, movement, profession rules, harvesting, bank ownership, purchases/preview, save rollback and reconnect |
| `valley_solo_test_integration.gd` | 0 failures; existing six-profession sandbox and persistence |
| `solo_walk_camera_integration.gd` | 0 failures |
| `opening_guide_integration.gd` | 0 failures; intentional save failures produce expected error messages while rollback assertions pass |
| Dedicated server with 2, 3, 4, 5, 6 clients + full-room rejection | All groups passed; clean-disconnect check passed |
| Rendered desktop and 390px viewport captures | Inspected HUD, Solo-style cards, backpack and first-person arm; final capture run had no runtime errors |

Existing fee tests explicitly choose zero player earnings / 5,000 treasury as fixtures; the new gameplay integration separately tests the production defaults of 70,000. The group runner now waits for all intended clients to join before sending an overflow client, preventing a slow-loading UI peer from losing its slot to the overflow probe.

The existing catalogue still emits invalid-UID warnings and falls back to its valid resource paths. A missing optional worker portrait is guarded without changing the Solo card layout. These warnings are not evidence of broken item loading.

## Re-run

From the project directory, use the installed Godot executable:

```powershell
& 'D:\godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --editor --import --quit
& 'D:\godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://Tests/friends_menus_integration.gd
& 'D:\godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://Tests/friends_gameplay_integration.gd
python Tests/run_valley_network_tests.py --godot 'D:\godot\Godot_v4.7.2-stable_win64_console.exe'
```

The new UI/gameplay tests use ports 24837/24838, and the older LAN fixture uses 24840, leaving the normal game port 24777 untouched. The dedicated test runner defaults to 24790 and accepts `--port`.

## Final Windows/Mac gameplay test (not yet performed)

1. Fetch and check out the same `codex/friends-valley-gameplay` revision on both devices. Open the existing `project.godot` in Godot 4.7.x and allow imports to complete. Start Solo once and confirm your saved town and store still load.
2. Connect both computers to the same non-guest Wi-Fi. On Windows, enter Friends' Valley, set the new-room balances if desired and select **Host on Wi-Fi**. Keep the host game open. In **Multiplayer lobby**, note its local IPv4 address and room code.
3. On Mac, enter the host IPv4 and room code and select **Join valley**. Allow Godot through the host firewall on the private network for UDP **24777**. If running another host, close that host first or choose a different development test port.
4. Choose Farmer on one client and Woodcutter on the other; then repeat with Builder and Dairy Farmer. Confirm each sees the matching store cards and the host denies an incorrect profession's purchase. Six-role sandbox boat/trading behavior is available through its existing workflow.
5. Walk/turn together, sprint with Ctrl, jump with Space and sneak with Shift. Switch views with F5/C. Check visible movement, rotations, tools, crouch/jump states and interaction swings on the other device. Check subjective mouse feel and jitter under real Wi-Fi latency; automated local peers cannot certify those qualities.
6. Select slots with 1–9/wheel. Open E, drag stacks between backpack and hotbar, close/reopen and confirm quantities. Equip tools, harvest resources, fill water equipment at a well and care for a crop/animal. Check that the other player's inventory remains unchanged.
7. Buy a profession item, cancel the preview once, then place it. Check cancellation charges nothing and successful placement charges the correct wallet/materials once. Move around the preview and switch cameras before placing. Confirm both devices see the building.
8. Deposit money and donate resources; confirm only that player loses the amount and the treasury gains it. An ordinary guest must not be able to withdraw or allocate creator funds.
9. Repeatedly open every menu, return to gameplay, and enter/leave first person. Confirm no leftover buttons/panels, no overlapping primary menus and correct mouse capture. Disconnect/rejoin the Mac, then close/restart the host and join the saved room. Verify balances, resources, layout, buildings and progression persist without another 70,000 grant.

Physical Windows/Mac interoperability, iOS export/device behavior, gameplay feel over Wi-Fi and movement on custom uneven terrain remain unverified. No iOS signing/deployment work is included.

## Input and placement follow-up fixes

- Idle lobby updates no longer clear focus each frame; real mouse selection, keyboard typing and Host button clicks are covered by friends_lobby_input_integration.gd.
- Hotbar/menu rebuilds remove children and queue deletion instead of freeing a button while its signal is executing. Drag/drop changes are deferred, and changing equipment alone no longer rebuilds the whole backpack.
- The client preview and host now share personal purchase validation. Missing materials turn the preview red and name the missing resource; cards show required and held quantities. Money does not substitute for required materials.
- friends_inventory_click_integration.gd covers mouse clicks on all nine hotbar slots, occupied/empty backpack slots, the actual drop callback, denied placement without wood, and successful once-only placement with wood. It reports zero failures; gameplay, menu and LAN regressions also passed.
