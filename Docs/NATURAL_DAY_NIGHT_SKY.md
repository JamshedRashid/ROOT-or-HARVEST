# Natural day/night sky

Both modes use the existing continuous host clock: dawn at fraction 0, morning 0.12, noon 0.25, afternoon 0.38, sunset 0.5, night 0.75. Rain overlays grey, denser clouds instead of selecting a new sky. Sun and moon travel in opposite directions on the same world-fixed orbit; sun rises on +X/ocean-facing horizon and sets on -X, moon rises on -X and sets on +X. Watching the other horizon requires turning the camera. Existing day length, saves, lighting and crop rules are unchanged.

Two smooth layers derived from supplied simplex/perlin cloud resources replace the rotating cellular/ridged selections that produced web patterns. Layers drift continuously at different speeds. Source resources remain intact; runtime duplicates carry natural cloud settings. Low quality reduces texture resolution and octaves. Warm twilight, soft shaded clouds, readable circular sun/moon and grey rain use the existing shader and weather inputs. The look is tuned from the supplied reference, not a claim to contain all paid presets or photorealistic volumetric clouds.

Validation: nine actual OpenGL renders (dawn, morning, noon, afternoon, sunset, night, moonrise, storm and low quality), cloud-motion pixel comparison, day/night/storm brightness checks passed. Isolated multiplayer atmosphere entry passed with zero failures, including host clock synchronization, sky/ocean camera initialization and meteors. First sandboxed networking attempt could not join; rerun with local networking permitted passed. No macOS/phone device testing performed.

Preview images are in Docs/SkyPreviews. Restart from the Godot editor after pulling; old exports need rebuilding.
