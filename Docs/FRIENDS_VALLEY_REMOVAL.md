# Interactive removal in Friends' Valley

The village host can remove placed crops, buildings, trees and roads using the existing **Remove** icon in the gameplay toolbar or **R**.

1. Enable removal mode with the icon or R.
2. Point at the exact item using the cursor or the mouse-look crosshair. Its footprint receives a red outline. The prompt names the item and explains blockers such as distance, supporting roads or ongoing work.
3. Click or press F to review a compact confirmation panel.
4. Choose **CONFIRM REMOVAL** or **CANCEL · KEEP ITEM**. Returning from confirmation leaves removal mode available for another selection.
5. Press R, right-click or Escape during gameplay to leave removal mode. Opening a placement preview also leaves removal mode, and reconnecting starts in normal interaction mode.

Removal mode intercepts ordinary harvest/use actions so a removal click cannot also harvest, interact with storage or use a seat. Empty space does not automatically select a nearby store. UI uses the existing pixel font, theme, remove icon and interaction-outline meshes. No new graphics are introduced.

## Permissions, refunds and safety

- Existing **host-only** removal permission is retained. The button is disabled for guests; host authorization is also enforced on every server request.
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
- `Tests/friends_removal_ui_integration.gd`: real mouse input, crop/building/road removal, cancellation, refund replay prevention, stale selection rejection, blocked supporting road, save failure, guest rejection and Continue persistence.

The rendered Windows test also captures `Docs/Previews/friends-removal-confirm.png`. The save-failure test intentionally emits a save error and verifies restoration; it is not a gameplay failure. Existing OpenGL shutdown texture cleanup warnings may appear in multi-world renderer tests.

## Windows / Mac check

Physical cross-device testing remains unverified because a Mac client is unavailable. Update both devices to the same revision, host a village on one and join from the other. On the host, press R and test Cancel followed by Confirm on a crop, building and an unused road. Verify that the other player sees the confirmed removals and updated treasury. Check that a supporting road is blocked and the guest cannot enable removal. Close normally, Continue the host and rejoin the guest; removed items must stay removed and refunds must not repeat.

Final validation: **75/75 integration and stability scenarios passed across the broad run and corrected rerun**. The menu regression was updated for the new ninth toolbar control and verifies exactly one Remove button. The expanded removal test passes both headlessly and with the Windows OpenGL renderer, including connected-guest replication and keyboard controls. Godot editor/import validation completed without script errors.
