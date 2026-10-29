# Move and Rotate fix — 2026.10.30.4

- Legacy animal orders no longer block rotation or relocation. Their ingredients, progress and products remain attached to the farm.
- Rotation rejects newly occupied player space, while allowing a player already touching the unchanged footprint. Existing legacy road exemptions remain respected.
- Move now waits for the host result before closing its preview. Rejection keeps the preview and displays the reason so the player can retry.
- The host validates the original pickup while the player is beside the building, then issues a short-lived, connection-bound move intent. The player can walk to a farther destination and place there. Destination range, profession, building token/orientation, collisions, roads, funds, duplicate requests and saving remain validated. The intent expires after two minutes and disappears on disconnect; it cannot authorize another building.

Regression: the actual client preview was used to pick up an animal farm containing an old paid order, walk away, fail placement due to insufficient funds, retry and place successfully. Rotation with those orders and a player already within the unchanged footprint also passes. Existing rotation/repeated-placement and multi-touch tests pass. Saved inputs and ownership are preserved.

Use rebuilt version **2026.10.30.4** on every multiplayer peer. Source changes do not update older exported executables. Windows/macOS exports are separate artifacts; producing a Mac export does not constitute testing it on Mac hardware.
