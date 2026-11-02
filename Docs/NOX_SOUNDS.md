# Selected NOX soundscape — 2026.11.02.9

Shared Solo/Friends client-local audio, with no sound RPC traffic or save changes.

- Calm rain blends into strong rain as storms intensify. Forest leaf rain blends in during light/fading rain.
- Nature Essentials sea loop stays localized near the ocean, with a quieter daytime level and fuller nighttime level. Iceland recordings excluded.
- Night loop is quiet in village and 4% louder in surrounding forest, using smooth linear-gain transitions.
- After-rain sunset meadow ambience is quieter in village, stronger in forest. Forest bird loops use sparse 18-second windows out of 230 seconds after rain, never at night or during storms.
- Calm wind, forest wind, stream, waterfall, cave drips and nearby fire crackle have distance/location fades. Multiple campfires use the nearest gain instead of stacking loudly.
- Footsteps use 2–4 source variations per action and surface; no consecutive duplicate, mild pitch/volume variation, distance-based cadence, separate running/jump/landing clips with walk fallback. No steps while seated, stationary or airborne; teleports do not spam steps.
- Current terrain maps grass/dirt/mud, dock wood, outer forest leaves, shore sand, high mountains rock. Gravel, water, snow, tile and metal samples are loaded for future explicit surface tagging; those surfaces are not invented on the current terrain.
- 179 selected OGG conversions from original WAVs; original source mappings in Assets/Audio/NOX/SOURCE_FILES.json. README states CC0; retained under Docs/Licenses/NOX_SOUND.
- Original music, thunder, animals, harbor and interaction sounds remain where this selection supplies no equivalent. JDS UI sounds are not part of this ambient selection.

Tests: rendered Godot integration checks for gains, weather/location windows, surface mapping, no duplicate steps, seated silence, unchanged wallet; real loopback host and guest both load local layers. No physical Mac/phone testing or claim of subjective audio audition. Fine volume balancing may follow player feedback.

Manual: Walk village/forest/dock/shore/mountains; run/jump/sit. Compare light and storm rain, forest fading rain, night village vs forest, and sunset after rain. Approach/leave fires and waterfall. Adjust existing SFX slider/mute and confirm ambience responds. Save/reopen and join a friend with matching build.
