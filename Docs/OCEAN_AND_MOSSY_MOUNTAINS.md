# Sky-aware stylized ocean and mossy rock mountains

SeaWaterMaterial.zip is encrypted. Its four variant filenames were visible, but no shader/material content could be extracted. This update adapts the game's existing native water shader, inspired by the requested turquoise look; it does not claim to import the locked package.

Three low-amplitude crossing wave components, corrected analytic normals, fine ripple normals and subtle swell shading add natural movement. Warm twilight tint, restrained sun/moon glints, dark night blue and grey rain tones use the same day_fraction as the sky. Ocean, river, waterfall and wet-weather puddles retain their existing materials/geometry with clock uniforms updated. Peak storm displacement is bounded at 0.165 units above the original water surface, below the raised dock. No boat route, cargo/timing, collision, placement or economy changes.

Mountain geometry, 35 percent height increase, native collision and cached player floor queries are unchanged. New world-space material gives stone-grey/brown faces, subtle strata, patchy olive-green moss on lower upward-facing slopes, and limited snow on the highest gentler faces. Original all-white material is overridden locally; source FBX assets stay intact.

Validation: actual OpenGL mountain village/side/high renders and original summit physics checks passed. Ocean day/sunset/night/rain renders passed clock uniform, visible animation, night-darkening and storm-height safety checks. Long dock click/movement/tiers and world-network regressions passed with zero failures. Windows startup and desktop package integrity checked; no Mac/phone hardware testing performed.

Manual: reopen either mode, inspect rock/moss at lower elevations and snow at upper peaks; walk a saved exploration route; watch water from dock at dawn, noon, dusk and night, then in rain; confirm no waves cross deck, boat clicks remain precise and sale timing is unchanged. All devices must use version 2026.11.01.6.
