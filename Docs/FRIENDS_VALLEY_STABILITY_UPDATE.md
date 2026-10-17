# Friends' Valley interaction and stability update

## Changes

- Added a first-person crosshair and an outline around the aimed-at object. Third-person uses the mouse pointer. Prompts explain distance, ownership, profession restrictions, readiness and care actions. F / left click acts on that target through the existing host RPCs.
- Placement previews now share the host's validation helper and explain missing personal money/materials, occupied land, distance, roads, protected access, villagers and Builder Hut requirements.
- Added practical starter objectives for Farmer, Woodcutter, Builder and Dairy Farmer in Missions, with a compact next-task HUD hint. Progress uses saved collection/placement counters and transactional sale, care and deposit counters. No new reward currency or repeated starting grants were introduced.
- Coalesced rapid equipment changes and hotbar redraws. Detached hand items before deferred deletion and ignored stale/disconnected input and invalid actor instances.
- Existing Solo scenes, graphics, store assets and economic calculations were not edited.

## Changed files

- `Scripts/Multiplayer/Client/valley_interaction_guide.gd` (new): targeting, outline, crosshair and placement guidance.
- `Scripts/Multiplayer/Client/valley_starter_missions.gd` (new): profession starter objectives.
- `Scripts/Multiplayer/Client/valley_client_ui.gd`: guide integration, session guards and placement checks.
- `Scripts/Multiplayer/Client/valley_controller.gd`: safe held-item disposal and disconnected/invalid-actor guards.
- `Scripts/Multiplayer/Client/valley_game_interface.gd`: deferred hotbar/equipment updates, starter objectives and prompts.
- `Scripts/Multiplayer/valley_personal_rules.gd`: shared placement validation and saved sale/deposit counters.
- `Scripts/Multiplayer/valley_tools.gd`: saved successful animal-care counter.
- `Tests/friends_stability_stress.gd` (new): input, targeting, placement and save/rejoin regression coverage.
- `Tests/valley_lan_integration.gd`: bounded asynchronous snapshot wait before the existing movement assertion.
- Generated Godot UID sidecars for new scripts.

## Validation

Godot 4.7.2 Windows tests passed:

- Project import/script validation.
- Gameplay, lobby input, menu navigation, inventory clicks and wood-to-tool switching integration tests.
- New stability stress: 2,160 rapid slot selections across four professions and three camera modes, an additional 50-selection burst with final host equipment verification, all 36 backpack buttons, stack splitting/conservation and repeated rearrangement.
- Targeted tree harvesting, regrowing/distant target prompts, repeated replica replacement, placement blockers including roads and Builder Hut, and input after disconnect.
- Actual collect wood -> place field -> harvest -> sell -> bank deposit -> save -> host restart, with balances, resources and objective progress restored.
- Local ENet LAN integration, including purchases, banking and placement.
- Dedicated server suite with 2, 3, 4, 5 and 6 clients, full-room rejection and clean disconnect.
- Solo walking/camera regression and full-plan integration suite.
- Rendered first-person visual capture inspected for the retro HUD, crosshair and target outline.

An early LAN run under concurrent test load missed a snapshot timing assertion; its isolated rerun passed. The test now waits up to two additional seconds for the same movement threshold, and passed again. One new distance fixture initially remained within reach of a tree's full footprint; the fixture was corrected and the complete stress test passed. These checks cover the exercised cases, not every possible future crash.

## Final Windows / Mac LAN playtest

Physical Windows-to-Mac gameplay is unverified; all automated clients above ran locally on Windows.

1. On both computers, use GitHub Desktop to select `main` and Pull origin. Open this repository's `project.godot` with Godot 4.7.2 and run it.
2. Connect both to the same Wi-Fi/LAN. On Windows choose Friends' Valley > Host on Wi-Fi and keep that game running.
3. Open Multiplayer lobby on Windows. On Mac enter the Windows LAN IPv4 address (for example `192.168.0.127` only if still shown by the host), the exact room code, and a different player name. Click Join village. Do not enter `127.0.0.1` or a virtual-adapter address. Allow Godot through the Windows private-network firewall; the default game port is UDP 24777.
4. Choose Woodcutter on one computer and Farmer on the other. Verify each sees the other's movement, turning, sprint, jump, sneak and equipment changes in all camera views.
5. Aim at a mature tree and collect wood. Repeatedly switch slots 2/1 and use the mouse wheel. Click occupied and empty backpack slots, rearrange stacks and repeatedly open/close every menu.
6. Give the Farmer personal wood using the existing village donation/allocation flow (the creator allocates village stock). Select a wheat field from Store, move within reach of clear land and place it. Verify one deduction, one placed field, matching state on both devices and accurate red-preview blocker prompts elsewhere.
7. Harvest, sell, deposit money and check separate wallets/shared treasury. Try invalid purchases and another player's property. Leave/rejoin the Mac, then restart/reopen the same hosted room; verify saved balances, inventory, structures and missions. New-room starting balances default to 70,000 each and must not be granted again on reload.
8. Run Solo Village separately and check its store, placement and movement.

If a failure occurs, record the exact sequence and Godot debugger stack/output from both host and guest, including which computer hosted.

## Camera settings follow-up

Friends' Valley Settings > Camera now includes two saved local preferences:

- **Camera follows character**: on retains the existing view-aligned facing. Off keeps character facing independent of camera orbit; movement still faces the direction of travel and is sent to the host normally.
- **Lock mouse for camera look**: on lets third-person mouse movement rotate the camera without holding a mouse button. Off uses right-drag. First person keeps its mouse-look; isometric mode keeps a free cursor. Menus release the cursor and resuming reapplies the selected mode. Locked third-person targeting uses the crosshair, and its placement preview uses the same screen-relative aim convention as first person.

To look around freely without holding a button, turn Camera follows character OFF and Lock mouse for camera look ON. Press Esc for Settings and a free cursor. Both choices persist on that computer, independently of the server and other players. Solo's existing camera behavior is unchanged.

Validation: the camera integration test passed headless for settings persistence, independent facing received by the real local ENet host, right-drag and all three perspectives. Native cursor capture and no-button mouse motion passed separately in a rendered Windows window (headless platforms cannot capture a cursor). Gameplay, menu navigation, full stability stress and Solo walking/camera regression tests passed again. Physical Mac behavior remains unverified.

## Steady walking camera

Removed the walking sine-wave offset from the camera aim in Friends' Valley. Hand animation retains its small walking bob; actual jump/terrain height, smooth sneak height and sprint FOV are preserved. A regression checks 180 walking-animation frames in each of the three camera views for constant vertical camera position, then verifies actual height changes and sneak transitions. Camera/control tests passed headless and in a rendered Windows window; gameplay and unchanged Solo camera regressions also passed. Physical Mac testing remains unverified.
