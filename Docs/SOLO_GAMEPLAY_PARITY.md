# Solo gameplay parity — 2026.10.20.1

This update applies the shared Friends' Valley presentation and character controls to Solo at the user's request. It preserves Solo's existing village inventory, storage limits, NPC professions, production, purchases, trading, placement/removal and save ownership. Multiplayer-only team voice, lobby/connection history and separate peer wallets remain Friends' Valley features.

## Fixed and reused

- The white/grey management view came from exponential fog acting over the orthographic camera's hundreds-of-metres offset. Atmospheric density now accounts for that offset. Close perspective views retain their normal fog; rain, ocean, sunrise/sunset and day/night are retained.
- Solo walking now calls the existing multiplayer motion rules: normalized diagonal movement, acceleration, Ctrl sprint, Space jump with held-key edge protection and landing, Shift sneak/crouch and ledge checks. Crouching lowers the avatar and camera; releasing it restores standing pose.
- Camera settings now work in both modes: follow character and lock mouse for camera look. C/F5 retains third-person, first-person and management/isometric views. Escape releases captured mouse; clicking the world resumes it. Menus, placement/removal and focus loss release mouse input appropriately.
- First-person right-arm dimensions/position reuse the Friends' Valley proportions. The camera stays vertically steady while walking; jump/terrain height and smooth crouch height remain visible. Third-person collision checks keep the camera in front of obstructions.
- Solo uses the existing Press Start 2P font and pixel panel/button styles. Existing shop graphics/cards, market and project mechanics remain in place. Compact labels were adjusted to fit the font.
- Nine bottom-centred slots, 1–9/wheel selection, an E inventory grid, stack counts and drag rearrangement display the existing village resources. Selected available resources appear in hand. There is no second resource pool or inventory transaction: rearranging slots cannot add, consume or move stock. Layout/selection are saved inside the existing Solo player save data and restored on load.
- Store, inventory, market, projects and Settings close conflicting panels. Deferred slot refreshes stop when their owning scene leaves the tree. Iconless custom items are handled without trying to read a null texture.

## Controls

Click **Walk village** to enter character mode. Solo continues to start in its management view.

| Action | Control |
| --- | --- |
| Move | WASD / arrows |
| Sprint | Ctrl |
| Jump | Space |
| Sneak/crouch | Shift |
| Village inventory | E |
| Select slot | 1–9 / mouse wheel / click |
| Interact / request an existing NPC worker | F |
| Camera perspective | C / F5 |
| Orbit | Right-drag, or enable mouse-look lock in Settings |
| Release mouse | Escape |
| Building placement | Existing Enter/Cancel controls |

Solo interactions continue to request the existing NPC worker where appropriate; this update does not replace Solo's management economy with multiplayer professions.

## Validation

- Godot 4.7.2 editor import completed with exit 0.
- New `Tests/solo_controls_parity_integration.gd` passed in headless and rendered OpenGL runs: jump height/landing/retrigger, crouch release, sprint speed/FOV, camera toggles, cursor release, fog compensation, nine slots, resource ownership, hand display, layout save/restore, menu exclusivity, repeated navigation and narrow-screen bounds.
- Rendered management, walking and inventory views were captured and inspected. The initial capture exposed overlapping store/inventory panels; the close order was corrected and a regression assertion added.
- Full regression run: 77/80 passed. The custom-item test revealed a missing-icon error and the six-role test exposed a compact project-label overflow; both were fixed and reruns passed. Tea/dairy printed zero failed assertions but returned a nonzero process status once; its isolated rerun exited 0. Every test has a passing run, but the intermittent batch exit is not considered resolved.
- Final affected reruns passed: content extension, six-role, tea/dairy, Solo parity and Settings. Existing Solo player, walk-camera, management camera, economy, saves, construction, crops, storage and Friends' Valley gameplay/camera/voice tests passed in the full run.
- Real Mac/mobile gameplay and cross-device multiplayer were not available for this change. The prior platform limitations still apply; see FRIENDS_VALLEY_VOICE_PLATFORMS.md. No claim of universal crash-free operation is made.

## Changed files

- `Scripts/Characters/town_player.gd`: shared motion, camera settings/input and selected-resource hand visual.
- `Scripts/World/world_atmosphere.gd`: camera-distance-aware orthographic fog.
- `Scripts/UI/village_ui.gd`, `village_layout.gd`, new `solo_presentation.gd`: existing retro theme, dynamic menu styling and HUD spacing.
- New `Scripts/UI/solo_inventory_view.gd`: views/reorders existing stock; reuses the existing drag-slot component.
- `Scripts/UI/in_game_settings.gd`: shared camera switches, Solo control help and menu/cursor handling.
- `Scripts/Economy/solo_services.gd`: wrapped project status and compact pixel-font labels.
- `Scripts/Multiplayer/valley_network.gd`: manual build version 2026.10.20.1; wire protocol and saves unchanged. Install the same build on all multiplayer devices.
- `Tests/solo_controls_parity_integration.gd`: focused new regression; UID files generated by Godot.

Manual Windows/macOS ZIPs are generated in `builds/`. No automatic updater was added and no user villages or identity files were reset.
