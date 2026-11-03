# Forest fireflies and store previews — 2026.11.03.3

Both Solo and Friends’ Valley share these updates.

- Fireflies now occupy 3–5 widely separated forest patches. The first patch retains 2–5 bugs, the second has 10–15, and remaining patches have 5–15. The first two sites favour deep forest; patches are at least 35 metres apart. At most 75 inexpensive sprites exist.
- Mixed flight heights range from low grass-level drifting to about five metres above local terrain. Larger groups spread across a broad area, with slow movement and staggered fades.
- Nearby patches fade by distance; daytime and heavy rain still hide them. Patch locations depend on the shared seed/clock rather than following the player.
- Large store preview boxes shrink from 160 to 112 pixels. Pixel art uses nearest filtering. The adult pigeon store image now uses a complete walking frame rather than the cropped pecking pose; atlas filtering is clipped to its frame.

Validation: rendered Windows firefly/crow integration and profession/store layout tests passed with zero failures. Checks cover patch counts/populations, two deep-forest patches, spacing, mixed heights, slow drift, daytime/rain fading, and desktop/narrow layouts. A rendered store screenshot verifies the complete pigeon image. macOS was exported, not hardware tested.

Manual checks: visit forest at night, including remote areas; find small and larger groups at different heights, then verify they disappear during heavy rain/daylight. Open Store > Flock and confirm the rooster, Rocky chicken and pigeon pictures fit their cards. Use the same version on all multiplayer devices.
