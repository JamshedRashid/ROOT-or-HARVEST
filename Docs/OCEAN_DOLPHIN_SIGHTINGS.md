# Occasional offshore dolphin sightings

Both modes use the supplied blocky rigged Dolphin.fbx, albedo texture and native Swim animation. Pixel filtering and flat/unlit texture rendering retain its authored shaded style, with brightness reduced at night. Only Swim is used; Hurt/Death/Flop are not played. A short procedural surfacing/leap arc includes pitch and six small pale splash particles. One dolphin exists at a time and has no collision, click target, inventory product or fishing interaction.

Frequency follows the clarified request: 8-12 seconds per 120-second schedule window with a 10-35 second deterministic offset, giving roughly 95-145 seconds between starts (within 90-150), visible about 8 percent of the time. Some visits include a small leap. Heavy thunderstorm rain hides the sighting. Positions stay offshore, south of the dock/boat sailing corridor.

Schedule and animation seek use existing atmosphere elapsed time and seed, already saved and synchronized by the host. No new RPC or save fields. Headless hidden authority worlds do not instantiate the visual model. Standard co-op snapshot correction keeps nearby observers on the same event.

Validation: dolphin_sightings_integration passed one-hour visibility fraction, 30 window interval checks, deterministic schedule, imported rigged animation, safe offshore coordinates, save-state position restoration and hide/splash cleanup. Actual OpenGL screenshot inspected and the FBX animated up-axis corrected. friends_atmosphere_entry_integration and world_network_integration passed with zero failures. Desktop package/startup checks performed; no physical Mac or phone performance testing.

Manual: stand at the dock and look offshore to its south; watch for approximately two minutes. The dolphin surfaces/swims and sometimes leaps, then submerges. Confirm another player sees the same visit, no interaction menu opens from clicking it, and boat departures/cargo remain unchanged. Save/reopen during a visit and verify no new resource or wallet state is created.

Original README and LICENSE are retained. The model license permits use/modification inside games and prohibits standalone asset redistribution; it is not labeled CC0.
