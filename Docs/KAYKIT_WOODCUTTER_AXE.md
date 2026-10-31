# Selected KayKit woodcutter axe — 2026.10.31.5

The pictured single-bladed axe matches `axe_1handed` in the supplied KayKit Adventurers 2.0 FREE archive. The selected glTF, mesh buffer, shared barbarian texture and original license are copied to Assets/Models/KayKitAdventurers. The two-handed double-bladed model and character assets are not imported.

VoxelFarmer now instantiates Scenes/Visuals/KayKitWoodcutterAxe.tscn inside the existing axe hand pivot, replacing the two procedural box meshes. The new scene uniformly scales the model to 0.55, flips it around Y to face outward, and offsets the grip to match the old tool envelope. All role/state visibility, chopping poses, log carrying, offhand reparenting and first-person duplication stay on existing code. Solo worker and Friends player avatars share this implementation. Tool ID, inventory/loadout data, damage/gathering rules, wallet and save schema are unchanged.

Focused integration test passed: Solo/shared worker selected model; changing chopping pose moves the axe while preserving the local grip; wood cargo hides axe; co-op equipped model; first-person copy; offhand support; other peer sees replacement. Actual Windows Compatibility render is Docs/woodcutter-kaykit-axe.png. Reproduce with Tools/Previews/preview_woodcutter_axe.gd. No physical Mac/mobile testing claim.

Restart the game/editor debug run to refresh existing spawned avatars. Existing woodcutter tools use the new visual automatically; no re-purchase is needed.
