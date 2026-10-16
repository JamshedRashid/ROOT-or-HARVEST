# Solo · Walk Village camera views

Open Your Town and select the existing **Walk village** button at the top left.
You control the same blue-shirt visitor, with no profession. NPC workers retain their jobs, inventories and production routines.

- Walk Village starts in third person.
- Press **C**, or use the camera button, to cycle **Third person → First person → Isometric**.
- Use WASD/arrows to walk. Right-drag to look around in first/third person; touch dragging is supported.
- Press **E** or **F** to inspect/interact nearby. Crop interactions still ask the NPC farmer to harvest; the visitor does not take over the job.
- **Manage village** hides the visitor and restores the exact camera position, angle and zoom from before walking.

No new scene, character asset, profession, Inspector setting or manual node wiring is required.

Updated scripts: `Scripts/Characters/town_player.gd` and `Scripts/World/camera_pivot.gd`.
The added camera controls are scoped to solo walking. Friends’ Valley retains its separate camera handling.

Validation: `Tests/solo_walk_camera_integration.gd` passed all 16 checks, including NPC harvesting/delivery during walking and exact planning-view restoration. The existing solo-player, map/camera and desktop-controls suites also passed. `Tests/solo_walk_camera_preview.gd` rendered all three views and the restored management camera for visual inspection.
