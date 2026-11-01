# Darker night and torch ground lighting

Both modes share the changes. Night ambient energy is 0.12 (previously 0.42), nighttime key-light energy 0.035 (previously 0.18), and additional moonlight 0.025 (previously 0.06). Daytime values and clock/crop/save rules are preserved. Both daily lighting and weather refresh use the same reduced key-light baseline.

Torch decoration light range is now 7 units rather than 2.8; its elevated flame previously left almost no range to illuminate ground. Warm omnidirectional lighting now produces a soft circular pool, attenuation 0.7 and energy about 3.2 with subtle flicker. Oven, forge and campfire ranges/brightness remain unchanged. Existing placed torches receive the change when loaded. No multiplayer animation traffic added.

Actual OpenGL test compares ground brightness three units away with torch hidden/visible: approximately 0.095 versus 0.265. Dark night, light range and visible ground illumination assertions passed. Day/night integration and fire decoration integration passed with zero failures, including crop progression and Solo/Friends placement/save/load. Windows/macOS packages rebuilt; no physical Mac/phone testing.
