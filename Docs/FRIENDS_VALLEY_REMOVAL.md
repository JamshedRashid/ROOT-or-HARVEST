# Interactive removal in Friends' Valley

Each player, including the host, can remove only their own placed crops, buildings, trees and roads using the existing **Remove** icon in the gameplay toolbar or **R**.

1. Enable removal mode with the icon or R.
2. Point at the exact item using the cursor or the mouse-look crosshair. Its footprint receives a red outline. The prompt names the item and explains blockers such as distance, supporting roads or ongoing work.
3. Click or press F to review a compact confirmation panel.
4. Choose **CONFIRM REMOVAL** or **CANCEL · KEEP ITEM**. Returning from confirmation leaves removal mode available for another selection.
5. Press R, right-click or Escape during gameplay to leave removal mode. Opening a placement preview also leaves removal mode, and reconnecting starts in normal interaction mode.

Removal mode intercepts ordinary harvest/use actions so a removal click cannot also harvest, interact with storage or use a seat. Empty space does not automatically select a nearby store. UI uses the existing pixel font, theme, remove icon and interaction-outline meshes. No new graphics are introduced.

## Permissions, refunds and safety

- Every player can enter removal mode. The server compares the target’s saved `owners` entry with the requesting player’s persistent identity. Hosts have no override. Missing ownership is treated as shared/protected; it is never inferred from profession or assigned to the host. Both personal purchases and older shared-economy placements record their placing player. Existing ownership records and save files remain intact.
- The host checks distance, current building availability, protected supporting roads, busy workers and construction jobs again when confirmation arrives.
- A transient host instance token in each replicated building record identifies the selected object. If that item was removed and replaced while a confirmation was open, confirmation is rejected rather than removing the replacement. Tokens are not written into world saves.
- Existing completed-item refunds (half the original money/material costs) continue to go to the shared village bank and storage. Construction cancellation follows the existing refund rules. Personal wallet calculations are unchanged.
- Removal and refund are saved once together. Save failure restores the previous world and balances. Replayed request IDs cannot issue duplicate refunds. Obsolete ownership entries are removed only after successful item removal, and are included in rollback.
- Solo removal code and behavior are unchanged; Friends' Valley reuses its established removal checks and refund implementation.

## Changed files

- `Scripts/Multiplayer/Client/valley_removal_ui.gd`: toolbar control, R mode, exact target descriptions, confirmation/cancellation and controls.
- `Scripts/Multiplayer/Client/valley_game_interface.gd`: removal component and input routing.
- `Scripts/Multiplayer/Client/valley_interaction_guide.gd`: removal highlight and exact-target selection.
- `Scripts/Multiplayer/Client/valley_client_ui.gd`: compact centered removal confirmation layout.
- `Scripts/Multiplayer/valley_network.gd`: transient target tokens in snapshots and optional token in the existing demolition RPC.
- `Scripts/Multiplayer/Requests/valley_job_requests.gd`: host revalidation, stale target checks, single-save atomic removal and rollback.
- `Tests/friends_removal_ui_integration.gd`: real mouse input, crop/building/road removal, cancellation, refund replay prevention, stale selection rejection, blocked supporting road, save failure, guest ownership, host/guest cross-owner rejection, shared-item protection, reconnecting, and Continue persistence.

The rendered Windows test also captures `Docs/Previews/friends-removal-confirm.png`. The save-failure test intentionally emits a save error and verifies restoration; it is not a gameplay failure. Existing OpenGL shutdown texture cleanup warnings may appear in multi-world renderer tests.

## Windows / Mac check

Physical cross-device testing remains unverified because a Mac client is unavailable. Update both devices to the same revision, host a village on one and join from the other. With each player, press R and test Cancel followed by Confirm on a crop, building and unused road they placed. Verify that the other player sees the confirmed removals and updated treasury. Check that supporting roads and shared starter facilities are protected. Each player must be refused when targeting the other player’s item, including when the host targets a guest’s item. Close normally, Continue the host and rejoin the guest; removed items must stay removed and refunds must not repeat.

Ownership validation: the expanded removal test passes headlessly and with Windows Direct3D 12. It includes an actual guest purchase/placement, saved ownership, reconnecting with the same identity, removal by the guest, duplicate request rejection, host removal denial, shared-item protection, rollback after a failed save, and host ownership after Continue. The save-failure fixture intentionally emits a write error and verifies restoration. Physical Mac LAN testing remains unverified.

Final verification: all 77 integration/stress suites passed across the full run and targeted reruns. The removal fixture now waits for both the replicated removal and its matching bank balance, the legacy action-board test uses the unified confirmation label, and the distance stress fixture pauses outgoing movement while injecting a server position. Godot editor import/script validation passed. Windows Direct3D 12 verified both owner-only interactive removal/reconnect/Continue and tree grounding across save/reopen/replication. Physical Mac LAN testing remains unverified.
