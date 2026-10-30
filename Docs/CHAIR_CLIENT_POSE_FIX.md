# Chair client pose fix — 2026.10.30.6

The host already snapped the player to the correct bench anchor, but the owning client replayed pending approach input over that snapshot. Old yaw and crouch inputs could turn the local seated character sideways and override its seated legs/hip height.

Client prediction now preserves the seat's facing while stationary. Crouch/sprint no longer alter a seated pose; real movement or jumping still leaves the seat. The host clears old crouch/airborne flags on sitting and ignores stationary crouch input while seated. The rendered pose also protects its hips, legs and facing against stale crouch/airborne flags. The camera initially turns to the seat's outward direction, while remaining free to look around afterward.

The expanded bench integration reproduced **64 failed client-pose assertions** before the fix, despite correct host seat coordinates. It now checks the actual owning-client avatar's facing, snapped position, hips and legs across all eight seat anchors and four approach directions while replaying deliberately stale yaw/crouch input. Windows rendered validation and camera-facing checks are included.
