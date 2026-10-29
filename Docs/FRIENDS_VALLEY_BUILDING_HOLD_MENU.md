# Building hold menu — 2026.10.30.4

Hold the left mouse button on a building, or touch and hold it, for **two seconds**. A bottom-center panel offers **Rotate**, **Remove**, and **Move**. A normal quick tap still performs the existing interaction. Dragging cancels the hold; on phones, dragging continues camera look, including while another finger moves the player.

- **Rotate** uses the existing host-validated quarter turn and profession/range rules.
- **Remove** opens the existing confirmation; old animal orders are refunded/settled by the previous fix.
- **Move** starts a destination preview. Click/tap a valid new location or use Enter / the existing mobile Place control. Cancel with right-click, Escape, or mobile Cancel. The original remains in place until the host accepts. The existing relocation fee (10% of build cost, minimum $10) is shown when choosing Move and charged once to the personal wallet. Occupancy, roads, proximity, profession, building token, connection nonce and request ID are validated. Save failure restores the building, coins and ownership.

Moves retain the actual building instance and production state. Supplier identities persist across relocation and reopening: moving one well/mill cannot grant an extra unit during the current cycle, and a new supplier at its former location has a distinct identity. Older cell-based supplier ledgers are migrated without repeat delivery.

The top bar now contains only **Store, Backpack, Village Bank, Profession, Settings, and Multiplayer Lobby**. Trade Depot, Missions, Rotate and Remove shortcuts are absent. Trading remains at the boat. Toolbar buttons are 52×48 with larger icons, adapting to narrow screens; voice controls are larger and move below the toolbar on phone-width viewports. The hotbar also adapts when the viewport changes size.

Existing Q/R keyboard shortcuts remain available. Other profession, wallet, inventory, bank and Solo systems are retained.

## Verified

- New building-hold integration: **PASS**, including Windows OpenGL rendering and simulated touch input.
- Existing multi-touch integration: **PASS** (simultaneous movement, camera look, jump, hotbar and voice controls).
- Existing mouse/crop-placement integration: **PASS**, Windows rendered.
- Existing animal cycles/legacy removal integration: **PASS**.
- Existing economy and Solo parity integrations: **PASS**.
- New checks include the two-second threshold, mouse/touch release suppression, emulated-mouse deduplication, drag cancellation, hidden shortcuts, larger targets at a 360-pixel viewport, move cancellation, duplicate requests, personal fees, progress/ownership persistence, invalid destinations, failed-save rollback, and moving/replacing suppliers.

No physical phone or Mac was tested. Simulated touch tests run on Windows; a device acceptance check is still needed. Existing queued non-animal workshop orders must be completed or cancelled before moving that workshop; saved animal orders move with their farm. Exports must be rebuilt from this source version, and every multiplayer peer needs the same version.

![Building actions](building-hold-menu.png)

![Phone-width toolbar](building-toolbar-phone-preview.png)

## Manual check

1. Restart with the rebuilt version. Confirm six larger top-bar buttons and no trade/missions/rotate/remove shortcuts.
2. Tap a building normally; then hold for two seconds and try each action. Drag before two seconds and verify the menu stays closed.
3. On a phone, keep moving with one finger while dragging to look with another; hold still on a building to open its menu.
4. Move an in-progress animal farm to valid road-connected land. Verify one fee, one building, unchanged production progress and owner; save/reopen and check again. Try occupied land and Cancel.
5. Move a supplying mill/well during an animal cycle; verify no repeat grant. Build a second supplier at the old location and verify it can contribute separately.
6. Visit the boat and complete a normal trade. Recheck crop placement, TAB capture/release and Solo controls.
